#!/usr/bin/env bash
# boundary/*.md を解析・検証する。生成は、後続のタスクで追加する。
#
# 書式（1つのルール）:
#   ## ルール名
#   - 内容: 自然言語の本文                  （必須）
#   - 理由: 自然言語                        （必須）
#   - 禁止: `権限ルール`                    （任意。確認・許可も同様。1行に1つ）
#   - パターン: `guard.sh の正規表現`       （任意。1行に1つ）
#   - 仕組み: 検査の仕組み                  （任意）
#
# 環境変数 BOUNDARY_DIR で、読み込み先を差し替えられる（テスト用）
set -euo pipefail

BOUNDARY_DIR="${BOUNDARY_DIR:-boundary}"

die() { echo "generate.sh: $*" >&2; exit 1; }

command -v jq >/dev/null 2>&1 || die "jq が見つかりません（make setup を実行してください）"
[ -d "$BOUNDARY_DIR" ] || die "$BOUNDARY_DIR がありません"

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
    FNR == 1 { finish_rule(); in_fence = 0 }
    /^```/ { in_fence = !in_fence; next }
    in_fence { next }
    /^## / {
      finish_rule()
      in_rule = 1; rname = substr($0, 4); rfile = FILENAME; rline = FNR; nrules++
      print "RULE\t" FILENAME "\t" FNR "\t" rname
      next
    }
    /^# / { finish_rule(); next }
    !in_rule { next }
    !/^- / { next }
    {
      rest = substr($0, 3)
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
echo "boundary: ${rules} 件のルールを検証しました" >&2
