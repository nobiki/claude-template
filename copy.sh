#!/usr/bin/env bash
# テンプレートを、既存のプロジェクトにコピーする。
#   使い方: ./copy.sh [--force] <コピー先のディレクトリ>
#
# - コピーするのは、git で追跡されているファイルだけ（個人設定や、サンドボックスのダミーは、含まれない）
# - コピー先に同名のファイルがあれば、上書きせず、スキップして一覧に表示する（--force で上書き）
# - テンプレート固有のもの（README.md、copy.sh、src/、docs/specs/ の実際の Spec）は、コピーしない
# - .gitignore は、上書きせず、足りない除外の行だけを、末尾に追記する
set -euo pipefail

usage() { echo "使い方: $0 [--force] <コピー先のディレクトリ>" >&2; }
die() { echo "copy.sh: $*" >&2; exit 1; }

force=0
if [ "${1:-}" = "--force" ]; then force=1; shift; fi
[ $# -eq 1 ] || { usage; exit 2; }
[ -n "$1" ] || { usage; exit 2; }
[ -d "$1" ] || die "コピー先がありません: $1"

# コピー先は、相対パスでも動くように、移動の前に、絶対パスにする
dest=$(cd "$1" && pwd -P)

# どこから実行しても動くように、テンプレートのルートに移る
cd "$(dirname "$0")"
git rev-parse --show-toplevel >/dev/null 2>&1 || die "テンプレートの git リポジトリの中で、実行してください"
src=$(pwd -P)
[ "$src" != "$dest" ] || die "コピー先が、テンプレート自身です"

# コピーしないもの（テンプレート固有）。docs/specs/ は、雛形（_template-*）だけを、コピーする
skip_template() {
  case "$1" in
    README.md|copy.sh|.gitignore|src/*) return 0 ;;
    docs/specs/[0-9]*) return 0 ;;
  esac
  return 1
}

copied=0
skipped=()
while IFS= read -r -d '' f; do
  skip_template "$f" && continue
  [ -f "$f" ] || continue # 追跡されているが、作業ツリーから消えているもの
  if [ -e "$dest/$f" ] && [ "$force" -eq 0 ]; then
    skipped+=("$f")
    continue
  fi
  mkdir -p "$dest/$(dirname "$f")"
  cp -p "$f" "$dest/$f"
  copied=$((copied + 1))
done < <(git ls-files -z)

# .gitignore: 秘密情報と、個人設定の除外が、なければ追記する（既存の内容は、変えない）
added=()
touch "$dest/.gitignore"
for line in '.env' '.env.*' '/.claude/settings.local.json'; do
  if ! grep -qxF -- "$line" "$dest/.gitignore"; then
    # 末尾が改行で終わっていないときは、改行を足してから追記する
    if [ -s "$dest/.gitignore" ] && [ -n "$(tail -c1 "$dest/.gitignore")" ]; then echo >> "$dest/.gitignore"; fi
    echo "$line" >> "$dest/.gitignore"
    added+=("$line")
  fi
done

echo "copy.sh: ${copied} 件のファイルをコピーしました（コピー先: $dest）"
if [ "${#added[@]}" -gt 0 ]; then
  echo "copy.sh: .gitignore に追記しました: ${added[*]}"
fi
if [ "${#skipped[@]}" -gt 0 ]; then
  echo "copy.sh: 既にあるため、スキップしたファイル（${#skipped[@]} 件。上書きするには --force）:"
  printf '  %s\n' "${skipped[@]}"
  echo "copy.sh: スキップしたファイルは、手動で統合してください。目安:"
  echo "  - CLAUDE.md: AGENTS.md、docs/steering/*、docs/boundary/*.md の @import の行を足す"
  echo "  - Makefile: check / boundary / boundary-check / boundary-test のターゲットを足す"
  echo "  - .claude/settings.json: 既存の permissions は、make boundary で、docs/boundary/ の内容に置き換わる（先に、docs/boundary/ へ、書き起こす）"
fi
echo "次の手順: コピー先で make boundary-check を実行し、生成物と docs/boundary/ が一致することを確認する"
