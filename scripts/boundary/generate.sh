#!/usr/bin/env bash
# docs/boundary/*.md を解析・検証し、次の2つを生成する。
#   - SETTINGS の permissions.allow / ask / deny（他のキーは、そのまま残す）
#   - PATTERNS（guard.sh が読む正規表現。1行に1つ）
# 検証に失敗したときは、何も書き込まない。
#
# 書式（1つのルール）:
#   ## ルール名
#   - 内容: 自然言語の本文                  （必須）
#   - 理由: 自然言語                        （必須）
#   - 禁止: `権限ルール`                    （任意。確認・許可も同様。1行に1つ）
#   - パターン: `guard.sh の正規表現`       （任意。1行に1つ）
#   - 仕組み: 検査の仕組み                  （任意）
#
# 使い方:
#   generate.sh           生成して、SETTINGS と PATTERNS を更新する
#   generate.sh --check   書き込まずに、生成結果とコミット済みの内容を比べる。食い違えば、差分を出して失敗する
#
# どちらも、種類（生成で強制 / 検査で強制 / AI への指示のみ）ごとの件数と、強制のないルールを表示する。
# 環境変数 BOUNDARY_DIR / SETTINGS / PATTERNS で、入出力先を差し替えられる（テスト用）
set -euo pipefail

mode=generate
case "${1:-}" in
  "") ;;
  --check) mode=check ;;
  *) echo "使い方: generate.sh [--check]" >&2; exit 2 ;;
esac

BOUNDARY_DIR="${BOUNDARY_DIR:-docs/boundary}"
SETTINGS="${SETTINGS:-.claude/settings.json}"
PATTERNS="${PATTERNS:-.claude/hooks/guard-patterns.txt}"

die() { echo "generate.sh: $*" >&2; exit 1; }

command -v jq >/dev/null 2>&1 || die "jq が見つかりません（make setup を実行してください）"
[ -d "$BOUNDARY_DIR" ] || die "$BOUNDARY_DIR がありません"
[ -f "$SETTINGS" ] || die "$SETTINGS がありません"

# README.md は説明用なので、対象から除く。順序は、ファイル名の昇順で固定する
files=()
while IFS= read -r f; do
  files+=("$f")
done < <(find "$BOUNDARY_DIR" -maxdepth 1 -name '*.md' ! -name 'README.md' | LC_ALL=C sort)
[ "${#files[@]}" -gt 0 ] || die "$BOUNDARY_DIR に、ルールを書いた *.md がありません"

# 解析と検証。検査に通れば、正規化した記録を標準出力に出す
#   RULE<TAB>ファイル<TAB>行<TAB>ルール名
#   ITEM<TAB>ファイル<TAB>行<TAB>項目名<TAB>値（権限・パターンは、バッククォートの中身）
parse_rules() {
  awk '
    function err(file, ln, msg) {
      printf "%s:%d: %s\n", file, ln, msg > "/dev/stderr"
      errors++
    }
    function finish_rule() {
      if (!in_rule) return
      if (!("内容" in seen)) err(rfile, rline, "ルール「" rname "」に「内容」がありません")
      if (!("理由" in seen)) err(rfile, rline, "ルール「" rname "」に「理由」がありません")
      split("", seen)
      in_rule = 0
    }
    BEGIN {
      allowed["内容"] = 1; allowed["理由"] = 1; allowed["仕組み"] = 1
      allowed["禁止"] = 1; allowed["確認"] = 1; allowed["許可"] = 1; allowed["パターン"] = 1
      perm["禁止"] = 1; perm["確認"] = 1; perm["許可"] = 1
      quoted["禁止"] = 1; quoted["確認"] = 1; quoted["許可"] = 1; quoted["パターン"] = 1
    }
    # コードブロックの閉じ忘れは、ファイルの末尾まで、読み飛ばされる。後ろのルールが消えるので、エラーにする
    function check_fence() {
      if (!in_fence) return
      err(fence_file, fence_line, "コードブロック（```）が閉じられていません。これ以降のルールは、読み込まれません")
      in_fence = 0
    }
    FNR == 1 { finish_rule(); check_fence() }
    /^```/ {
      in_fence = !in_fence
      if (in_fence) { fence_file = FILENAME; fence_line = FNR }
      next
    }
    in_fence { next }
    /^## / {
      finish_rule()
      in_rule = 1; rname = substr($0, 4); rfile = FILENAME; rline = FNR; nrules++
      print "RULE\t" FILENAME "\t" FNR "\t" rname
      next
    }
    /^# / { finish_rule(); next }
    !in_rule {
      # ルールの外に、既知の項目があると、そのルールは、黙って無視される。気づけるように、エラーにする
      # （項目名でない箇条書きは、説明として読み飛ばす）
      if (/^- / && (i = index(substr($0, 3), ": ")) > 0) {
        f = substr($0, 3, i - 1)
        if (f in allowed) err(FILENAME, FNR, "ルールの外に項目「" f "」があります（## 見出しの下に書いてください）")
      }
      next
    }
    !/^- / { next }
    {
      rest = substr($0, 3)
      # 既知の項目名の直後が、全角のコロン、または空白のない半角のコロンのとき、項目を書いたつもりで、
      # 書式が崩れている（読み飛ばすと、強制の項目が、黙って落ちる）。項目名で始まるだけの説明は、対象にしない
      for (n in allowed) {
        if (index(rest, n "：") == 1 || (index(rest, n ":") == 1 && index(rest, n ": ") != 1)) {
          err(FILENAME, FNR, "項目の書式が不正です（「" n ": 値」の形で、半角のコロンと空白を使ってください）: " $0)
          bad = 1
        }
      }
      if (bad) { bad = 0; next }
      idx = index(rest, ": ")
      if (idx == 0) next                      # 「項目: 値」の形でない箇条書きは、補足として読み飛ばす
      field = substr(rest, 1, idx - 1)
      value = substr(rest, idx + 2)
      if (!(field in allowed)) { err(FILENAME, FNR, "未知の項目名「" field "」"); next }
      if (field in quoted) {
        if (!match(value, /`[^`]+`/)) {
          err(FILENAME, FNR, "「" field "」の値は、バッククォートで囲んでください: " value); next
        }
        value = substr(value, RSTART + 1, RLENGTH - 2)
      }
      if (value == "") { err(FILENAME, FNR, "「" field "」の値が空です"); next }
      if (field in perm) {
        if (value !~ /^[A-Za-z]+\(.+\)$/) {
          err(FILENAME, FNR, "権限の形式が不正です（例: Bash(make:*)）: " value); next
        }
        if ((value in cat) && cat[value] != field) {
          err(FILENAME, FNR, "同じ権限が、異なる区分（" cat[value] " と " field "）に書かれています: " value); next
        }
        cat[value] = field
      }
      seen[field] = 1
      print "ITEM\t" FILENAME "\t" FNR "\t" field "\t" value
    }
    END {
      finish_rule()
      check_fence()
      if (nrules == 0) {
        print "boundary: ルールが1つもありません（## 見出しでルールを書いてください）" > "/dev/stderr"
        errors++
      }
      exit (errors > 0)
    }
  ' "$@"
}

records=$(parse_rules "${files[@]}") || exit 1
rules=$(printf '%s\n' "$records" | grep -c '^RULE' || true)
# パターンは、guard.sh が grep -E で使う。不正な正規表現は、grep が終了コード 2 を返し、guard.sh では「不一致」と
# 扱われて、黙って効かなくなる。生成の前に、検出する
bad_regex=0
while IFS=$'\t' read -r kind file line field value; do
  [ "$kind" = ITEM ] && [ "$field" = パターン ] || continue
  # 空行を1行、入力して試す（入力が0行だと、何にも一致せず、空に一致するパターンを見逃す）
  rc=0
  printf '\n' | grep -Eq -- "$value" 2>/dev/null || rc=$?
  if [ "$rc" -gt 1 ]; then
    echo "${file}:${line}: パターンが、正規表現として不正です（grep -E で、解釈できません）: ${value}" >&2
    bad_regex=1
  elif [ "$rc" -eq 0 ]; then
    # 空に一致するパターンは、どのコマンドにも一致する。guard.sh が、すべての Bash を止めてしまう
    echo "${file}:${line}: パターンが、空の入力に一致します（すべてのコマンドを止めてしまいます）: ${value}" >&2
    bad_regex=1
  fi
done <<< "$records"
[ "$bad_regex" -eq 0 ] || exit 1

echo "boundary: ${rules} 件のルールを検証しました" >&2

# 指定した項目の値を、出現順に、重複を除いて取り出す
values_of() {
  printf '%s\n' "$records" | awk -F'\t' -v f="$1" '$1 == "ITEM" && $4 == f { print $5 }' | awk '!seen[$0]++'
}
json_array() { jq -Rn '[inputs]'; }

allow=$(values_of 許可 | json_array)
ask=$(values_of 確認 | json_array)
deny=$(values_of 禁止 | json_array)

# 種類の判定: 権限（禁止/確認/許可）かパターンがあれば生成で強制（guard.sh も、生成物で止める）、
# 仕組みがあれば検査で強制、どれもなければ AI への指示のみ
kinds=$(printf '%s\n' "$records" | awk -F'\t' '
  function flush() {
    if (!have) return
    print (gen ? "生成で強制" : (mech ? "検査で強制" : "AI への指示のみ")) "\t" name "\t" loc
  }
  $1 == "RULE" { flush(); have = 1; name = $4; loc = $2 ":" $3; gen = 0; mech = 0; next }
  $1 == "ITEM" { if ($4 == "禁止" || $4 == "確認" || $4 == "許可" || $4 == "パターン") gen = 1; else if ($4 == "仕組み") mech = 1 }
  END { flush() }
')

print_summary() {
  local k
  echo "boundary: 種類ごとの件数" >&2
  for k in "生成で強制" "検査で強制" "AI への指示のみ"; do
    printf '  %s: %s\n' "$k" "$(printf '%s\n' "$kinds" | awk -F'\t' -v k="$k" '$1 == k' | wc -l)" >&2
  done
  local unenforced
  unenforced=$(printf '%s\n' "$kinds" | awk -F'\t' '$1 == "AI への指示のみ" { print "  - " $2 " (" $3 ")" }')
  if [ -n "$unenforced" ]; then
    echo "boundary: 強制のないルール（AI への指示のみ。違反しても、止まりません）" >&2
    printf '%s\n' "$unenforced" >&2
  fi
  # パターンが0件でも、guard.sh は、拒否もエラーもしない。止まっていると、思い込まないように、警告する
  if [ -z "$(values_of パターン)" ]; then
    echo "boundary: 警告: パターンが1件もありません。guard.sh は、何も止めません（Bash コマンドの拒否は、permissions の deny だけになります）" >&2
  fi
}

# 書き込みは、すべて作り終えてから行う（途中で失敗しても、片方だけ更新されないようにする）
tmp_settings=$(mktemp)
tmp_patterns=$(mktemp)
trap 'rm -f "$tmp_settings" "$tmp_patterns"' EXIT

jq --argjson allow "$allow" --argjson ask "$ask" --argjson deny "$deny" \
  '.permissions = ((.permissions // {}) + {allow: $allow, ask: $ask, deny: $deny})' \
  "$SETTINGS" > "$tmp_settings"

{
  echo "# docs/boundary/*.md から生成しています。直接編集せず、make boundary で更新してください。"
  values_of パターン
} > "$tmp_patterns"

if [ "$mode" = check ]; then
  drift=0
  # settings.json は、整形の違いを無視して、内容で比べる（配列の順序は、区別する）
  if ! diff -u --label "$SETTINGS（コミット済み）" --label "生成結果" \
      <(jq -S . "$SETTINGS") <(jq -S . "$tmp_settings") >&2; then
    drift=1
  fi
  if [ ! -f "$PATTERNS" ]; then
    echo "$PATTERNS がありません" >&2
    drift=1
  elif ! diff -u --label "$PATTERNS（コミット済み）" --label "生成結果" "$PATTERNS" "$tmp_patterns" >&2; then
    drift=1
  fi
  print_summary
  if [ "$drift" -ne 0 ]; then
    echo "boundary: 生成物が docs/boundary/ と食い違っています。人間が make boundary を実行して、更新してください" >&2
    exit 1
  fi
  echo "boundary: 生成物は、docs/boundary/ と一致しています" >&2
  exit 0
fi

cat "$tmp_settings" > "$SETTINGS"
cat "$tmp_patterns" > "$PATTERNS"
echo "boundary: ${SETTINGS} と ${PATTERNS} を生成しました" >&2
print_summary
