#!/usr/bin/env bash
# boundary の生成スクリプトのテスト。フィクスチャごとに、期待どおりの成否と、エラー内容を確かめる
set -u
cd "$(dirname "$0")/../.."

script=scripts/boundary/generate.sh
fixtures=tests/boundary/fixtures
pass=0
fail=0

ok()  { pass=$((pass + 1)); echo "ok   $1"; }
ng()  { fail=$((fail + 1)); echo "FAIL $1: $2"; }

# 正常系: 成功（終了コード 0）すること
for d in "$fixtures"/valid/*/; do
  name="valid/$(basename "$d")"
  if err=$(BOUNDARY_DIR="$d/boundary" "$script" 2>&1 >/dev/null); then
    ok "$name"
  else
    ng "$name" "成功するはずが失敗した: $err"
  fi
done

# 異常系: 失敗し、期待するメッセージが標準エラーに出ること
for d in "$fixtures"/invalid/*/; do
  name="invalid/$(basename "$d")"
  expect=$(cat "$d/expect-error")
  if err=$(BOUNDARY_DIR="$d/boundary" "$script" 2>&1 >/dev/null); then
    ng "$name" "失敗するはずが成功した"
  elif printf '%s' "$err" | grep -qF -- "$expect"; then
    ok "$name"
  else
    ng "$name" "期待するメッセージ「$expect」がない: $err"
  fi
done

echo "--- 成功 $pass / 失敗 $fail"
[ "$fail" -eq 0 ]
