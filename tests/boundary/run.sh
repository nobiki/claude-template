#!/usr/bin/env bash
# boundary の生成スクリプトのテスト。フィクスチャごとに、期待どおりの成否・エラー・生成物を確かめる
set -u
cd "$(dirname "$0")/../.."

script=scripts/boundary/generate.sh
fixtures=tests/boundary/fixtures
pass=0
fail=0

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ok() { pass=$((pass + 1)); echo "ok   $1"; }
ng() { fail=$((fail + 1)); echo "FAIL $1: $2"; }

# 本物の .claude/ を書き換えないよう、出力先は、必ず一時ファイルにする
run_gen() { # $1=boundary ディレクトリ  $2=settings の入力（省略時は、空の設定）
  local out="$work/out"
  rm -rf "$out"; mkdir -p "$out"
  if [ -n "${2:-}" ]; then cp "$2" "$out/settings.json"; else echo '{}' > "$out/settings.json"; fi
  BOUNDARY_DIR="$1" SETTINGS="$out/settings.json" PATTERNS="$out/guard-patterns.txt" "$script" 2>&1 >/dev/null
}

# 正常系: 成功（終了コード 0）すること
for d in "$fixtures"/valid/*/; do
  name="valid/$(basename "$d")"
  if err=$(run_gen "$d/boundary"); then ok "$name"; else ng "$name" "成功するはずが失敗した: $err"; fi
done

# 異常系: 失敗し、期待するメッセージが標準エラーに出ること
for d in "$fixtures"/invalid/*/; do
  name="invalid/$(basename "$d")"
  expect=$(cat "$d/expect-error")
  if err=$(run_gen "$d/boundary"); then
    ng "$name" "失敗するはずが成功した"
  elif printf '%s' "$err" | grep -qF -- "$expect"; then
    ok "$name"
  else
    ng "$name" "期待するメッセージ「$expect」がない: $err"
  fi
done

# settings.json がないときは、何も作らずに失敗する
name="invalid/no-settings"
if err=$(BOUNDARY_DIR="$fixtures/valid/instruction-only/boundary" SETTINGS="$work/none.json" PATTERNS="$work/none.txt" "$script" 2>&1 >/dev/null); then
  ng "$name" "失敗するはずが成功した"
elif [ -e "$work/none.txt" ]; then
  ng "$name" "失敗したのに guard-patterns.txt を書いた"
elif printf '%s' "$err" | grep -qF -- 'がありません'; then
  ok "$name"
else
  ng "$name" "期待するメッセージがない: $err"
fi

# 生成: 期待出力と一致し、他のキーが残り、2回目も同じ結果になること
for d in "$fixtures"/gen/*/; do
  name="gen/$(basename "$d")"
  if ! err=$(run_gen "$d/boundary" "$d/settings.json"); then ng "$name" "生成に失敗した: $err"; continue; fi
  out="$work/out"
  if ! diff <(jq -S . "$out/settings.json") <(jq -S . "$d/expected-settings.json") >"$work/diff" 2>&1; then
    ng "$name" "settings.json が期待と違う: $(cat "$work/diff")"; continue
  fi
  if ! diff "$out/guard-patterns.txt" "$d/expected-patterns.txt" >"$work/diff" 2>&1; then
    ng "$name" "guard-patterns.txt が期待と違う: $(cat "$work/diff")"; continue
  fi
  first=$(cat "$out/settings.json" "$out/guard-patterns.txt")
  BOUNDARY_DIR="$d/boundary" SETTINGS="$out/settings.json" PATTERNS="$out/guard-patterns.txt" "$script" >/dev/null 2>&1
  if [ "$first" = "$(cat "$out/settings.json" "$out/guard-patterns.txt")" ]; then ok "$name"; else ng "$name" "2回目の結果が違う（決定的でない）"; fi
done

# --check: 書き込まずに、生成結果とコミット済みの内容を比べる
d="$fixtures/gen/basic"
out="$work/out"
run_check() { BOUNDARY_DIR="$d/boundary" SETTINGS="$out/settings.json" PATTERNS="$out/guard-patterns.txt" "$script" --check 2>&1; }
# check_case 名前 期待する終了(ok|ng) [出力に含まれるべき文字列]
check_case() {
  local name="check/$1" want="$2" expect="${3:-}" got
  if got=$(run_check); then got_exit=ok; else got_exit=ng; fi
  if [ "$got_exit" != "$want" ]; then ng "$name" "終了が $want のはずが $got_exit: $got"; return; fi
  if [ -n "$expect" ] && ! printf '%s' "$got" | grep -qF -- "$expect"; then ng "$name" "出力に「$expect」がない: $got"; return; fi
  ok "$name"
}
fresh() { run_gen "$d/boundary" "$d/settings.json" >/dev/null; }

fresh; check_case in-sync ok

fresh; jq -c . "$out/settings.json" > "$work/c.json" && mv "$work/c.json" "$out/settings.json"
check_case ignores-format ok

fresh; jq '.permissions.allow += ["Extra"]' "$out/settings.json" > "$work/e.json" && mv "$work/e.json" "$out/settings.json"
cp "$out/settings.json" "$work/before.json"
check_case settings-drift ng '"Extra"'
if cmp -s "$out/settings.json" "$work/before.json"; then ok "check/does-not-write"; else ng "check/does-not-write" "--check が settings.json を書き換えた"; fi

fresh; echo 'extra-pattern' >> "$out/guard-patterns.txt"
check_case patterns-drift ng '-extra-pattern'

fresh; rm "$out/guard-patterns.txt"
check_case patterns-missing ng 'がありません'
if [ ! -e "$out/guard-patterns.txt" ]; then ok "check/does-not-create"; else ng "check/does-not-create" "--check が guard-patterns.txt を作った"; fi

# パターンが 0 件のとき、guard.sh は何も止めない。生成時と --check の両方で警告し、失敗はしないこと
warn_msg='guard.sh は、何も止めません'
nd="$fixtures/gen/no-patterns"
name="no-patterns/warns-on-generate"
if got=$(run_gen "$nd/boundary" "$nd/settings.json") && printf '%s' "$got" | grep -qF -- "$warn_msg"; then ok "$name"; else ng "$name" "生成時に警告が出ない（または失敗した）: $got"; fi
name="no-patterns/warns-on-check"
if got=$(BOUNDARY_DIR="$nd/boundary" SETTINGS="$out/settings.json" PATTERNS="$out/guard-patterns.txt" "$script" --check 2>&1) && printf '%s' "$got" | grep -qF -- "$warn_msg"; then
  ok "$name"
else
  ng "$name" "--check で警告が出ない（または失敗した）: $got"
fi
name="no-patterns/silent-when-patterns-exist"
if got=$(run_gen "$d/boundary" "$d/settings.json") && ! printf '%s' "$got" | grep -qF -- "$warn_msg"; then ok "$name"; else ng "$name" "パターンがあるのに、警告が出た（または失敗した）: $got"; fi

# 種類の判定、件数、強制のないルールの一覧
name="kinds"
if ! err=$(run_gen "$fixtures/kinds/boundary"); then
  ng "$name" "生成に失敗した: $err"
else
  missing=""
  for want in '生成で強制: 3' '検査で強制: 1' 'AI への指示のみ: 1' '何も強制しないルール'; do
    printf '%s' "$err" | grep -qF -- "$want" || missing="$missing「$want」"
  done
  printf '%s' "$err" | grep -qF -- 'パターンだけを指定するルール' && missing="$missing（パターンのルールが、強制のない一覧に出ている）"
  printf '%s' "$err" | grep -qF -- '検査の仕組みだけを指定するルール' && missing="$missing（検査のルールが、強制のない一覧に出ている）"
  if [ -z "$missing" ]; then ok "$name"; else ng "$name" "出力に不足または過剰: $missing / $err"; fi
fi

# check-imports.sh: docs/boundary/*.md（README.md を除く）が、すべて CLAUDE.md から import されていること
imp=scripts/boundary/check-imports.sh
run_imp() { # $1=フィクスチャ名 $2=CLAUDE.md のパス（省略時はフィクスチャ内）
  IMPORT_PREFIX=boundary BOUNDARY_DIR="$fixtures/imports/$1/boundary" CLAUDE_MD="${2:-$fixtures/imports/$1/CLAUDE.md}" "$imp" 2>&1
}
if got=$(run_imp ok); then ok "imports/ok"; else ng "imports/ok" "成功するはずが失敗した: $got"; fi

name="imports/missing"
if got=$(run_imp missing); then
  ng "$name" "失敗するはずが成功した"
else
  bad=""
  for want in '@boundary/git.md' '@boundary/files.md'; do
    printf '%s' "$got" | grep -qF -- "$want" || bad="$bad「$want」"
  done
  printf '%s' "$got" | grep -qF -- '@boundary/commands.md' && bad="$bad（import 済みの commands.md を、欠けていると報告した）"
  if [ -z "$bad" ]; then ok "$name"; else ng "$name" "出力が期待と違う: $bad / $got"; fi
fi

name="imports/no-claude-md"
if got=$(run_imp ok "$work/none.md"); then
  ng "$name" "失敗するはずが成功した"
elif printf '%s' "$got" | grep -qF -- 'がありません'; then ok "$name"; else ng "$name" "期待するメッセージがない: $got"; fi

# 実物の docs/boundary/ が、書式に沿っていて、CLAUDE.md から import されていること
name="repo/boundary-valid"
if err=$(run_gen docs/boundary); then ok "$name"; else ng "$name" "$err"; fi
name="repo/boundary-imported"
if err=$("$imp" 2>&1); then ok "$name"; else ng "$name" "$err"; fi

# 生成結果が、導入時の Boundary（baseline/）を、すべて含むこと。順序は問わない。
# 基準に、deny の Edit(/docs/boundary/**) を足したものが、最低限の制約。ルールの追加は許し、基準を弱める変更（欠落）だけを検出する
baseline=tests/boundary/baseline
compare_baseline() { # $1=boundary ディレクトリ。欠けている項目を標準出力に出し、欠けがあれば失敗する
  run_gen "$1" >/dev/null || return 1
  local got missing missing_patterns
  got=$(jq '.permissions | {allow, ask, deny}' "$work/out/settings.json")
  missing=$(jq -nr --argjson g "$got" --slurpfile b "$baseline/permissions.json" '
    ($b[0] | .deny += ["Edit(/docs/boundary/**)"]) | to_entries[] | .key as $k | .value[] as $v
    | select(($g[$k] | any(.[]; . == $v)) | not) | "\($k) に \($v) がない"')
  missing_patterns=$(LC_ALL=C comm -23 <(LC_ALL=C sort "$baseline/patterns.txt") \
    <(grep -v '^#' "$work/out/guard-patterns.txt" | LC_ALL=C sort) | sed 's/^/パターンがない: /')
  [ -z "$missing$missing_patterns" ] || { printf '%s\n%s\n' "$missing" "$missing_patterns"; return 1; }
}
name="baseline/includes-all"
if diffout=$(compare_baseline docs/boundary); then ok "$name"; else ng "$name" "基準が欠けている: $diffout"; fi

name="baseline/detects-missing-rule"
cp -r docs/boundary "$work/boundary-lacking" && rm "$work/boundary-lacking/git.md"
if compare_baseline "$work/boundary-lacking" >/dev/null; then ng "$name" "ルールを欠いても、差分が検出されなかった"; else ok "$name"; fi

# 利用者が、自分のルールを足しても、通ること（追加は、許す。基準を弱める変更だけを、検出する）
name="baseline/allows-added-rule"
cp -r docs/boundary "$work/boundary-added"
printf '\n## 追加のルール\n- 内容: 内容\n- 理由: 理由\n- 確認: `Bash(kubectl apply:*)`\n- パターン: `extra +pattern`\n' >> "$work/boundary-added/commands.md"
if diffout=$(compare_baseline "$work/boundary-added"); then ok "$name"; else ng "$name" "足したルールで失敗した: $diffout"; fi

# make check が、生成物の食い違いと import 漏れの検査（boundary-check）を含むこと
name="repo/check-includes-boundary-check"
plan=$(make -n check 2>&1)
if printf '%s' "$plan" | grep -qF -- 'generate.sh --check' && printf '%s' "$plan" | grep -qF -- 'check-imports.sh'; then
  ok "$name"
else
  ng "$name" "make check が boundary-check を実行しない"
fi

# guard-test.sh は、「止める」と「通す」が、それぞれ 1 件以上ないと、失敗すること（0 件で、緑にならない）
guard_test=tests/boundary/guard-test.sh
for c in only-allow:止める only-block:通す empty:止める; do
  case_name=${c%%:*}; want_msg=${c##*:}
  name="guard-test/zero-cases-$case_name"
  if got=$(GUARD_CASES="$fixtures/guard/$case_name.txt" "$guard_test" 2>&1); then
    ng "$name" "失敗するはずが成功した"
  elif printf '%s' "$got" | grep -qF -- "$want_msg"; then
    ok "$name"
  else
    ng "$name" "期待するメッセージ「$want_msg」がない: $got"
  fi
done

echo "--- 成功 $pass / 失敗 $fail"
[ "$fail" -eq 0 ]
