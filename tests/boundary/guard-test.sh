#!/usr/bin/env bash
# .claude/hooks/guard.sh が、危険なコマンドを止め、安全なコマンドを通すことを確かめる。
# ケースは、tests/boundary/guard-cases.txt（環境変数 GUARD_CASES で差し替えられる）。
# 「止める」と「通す」が、それぞれ 1 件以上ないときは、失敗する（何も確かめずに、緑にならないようにする）。
set -u
cd "$(dirname "$0")/../.."

guard=.claude/hooks/guard.sh
cases="${GUARD_CASES:-tests/boundary/guard-cases.txt}"
pass=0
fail=0
blocks=0
allows=0

[ -f "$cases" ] || { echo "guard-test.sh: $cases がありません" >&2; exit 1; }

# check 期待(block|allow) コマンド
check() {
  local want="$1" cmd="$2" code
  jq -n --arg c "$cmd" '{tool_input: {command: $c}}' | "$guard" >/dev/null 2>&1
  code=$?
  if { [ "$want" = block ] && [ "$code" -eq 2 ]; } || { [ "$want" = allow ] && [ "$code" -eq 0 ]; }; then
    pass=$((pass + 1)); echo "ok   $want: $cmd"
  else
    fail=$((fail + 1)); echo "FAIL $want のはずが、終了コード $code: $cmd"
  fi
}

while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    ''|'#'*) continue ;;
    'block '*) blocks=$((blocks + 1)); check block "${line#block }" ;;
    'allow '*) allows=$((allows + 1)); check allow "${line#allow }" ;;
    *) fail=$((fail + 1)); echo "FAIL ケースの書式が不正です（block か allow で始めてください）: $line" ;;
  esac
done < "$cases"

if [ "$blocks" -eq 0 ]; then
  fail=$((fail + 1)); echo "FAIL 「止める」ケース（block）が1件もありません。guard が止めることを、確かめられません"
fi
if [ "$allows" -eq 0 ]; then
  fail=$((fail + 1)); echo "FAIL 「通す」ケース（allow）が1件もありません。guard が通すことを、確かめられません"
fi

echo "--- guard: 成功 $pass / 失敗 $fail（止める $blocks 件、通す $allows 件）"
[ "$fail" -eq 0 ]
