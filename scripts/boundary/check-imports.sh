#!/usr/bin/env bash
# boundary/*.md（README.md を除く）が、すべて CLAUDE.md から import されているかを検査する。
# import されていないファイルは、AI に読まれず、「AI への指示」として働かないため。
#
# import は、CLAUDE.md の行頭が「@boundary/<ファイル名>」の行だけを数える（コメントや行頭の空白は、数えない）。
# 環境変数 BOUNDARY_DIR / CLAUDE_MD で、入力先を差し替えられる（テスト用）
set -euo pipefail

BOUNDARY_DIR="${BOUNDARY_DIR:-boundary}"
CLAUDE_MD="${CLAUDE_MD:-CLAUDE.md}"

die() { echo "check-imports.sh: $*" >&2; exit 1; }

[ -d "$BOUNDARY_DIR" ] || die "$BOUNDARY_DIR がありません"
[ -f "$CLAUDE_MD" ] || die "$CLAUDE_MD がありません"

dir_name=$(basename "$BOUNDARY_DIR")
missing=()
count=0
while IFS= read -r f; do
  count=$((count + 1))
  line="@${dir_name}/$(basename "$f")"
  grep -qxF -- "$line" "$CLAUDE_MD" || missing+=("$line")
done < <(find "$BOUNDARY_DIR" -maxdepth 1 -name '*.md' ! -name 'README.md' | LC_ALL=C sort)

if [ "${#missing[@]}" -gt 0 ]; then
  echo "check-imports.sh: $CLAUDE_MD から import されていないファイルがあります。次の行を足してください:" >&2
  printf '  %s\n' "${missing[@]}" >&2
  exit 1
fi
echo "check-imports: ${count} 件のファイルが、すべて import されています" >&2
