#!/usr/bin/env bash
# PreToolUse hook: Bash コマンドを実行前に検査し、危険なものを止める
# exit 0 = 許可 / exit 2 = 拒否（stderr の内容が Claude に返る）
set -u

if ! command -v jq >/dev/null 2>&1; then
  echo "guard.sh: jq が見つかりません（sudo apt install jq）。安全のため拒否します" >&2
  exit 2
fi

cmd=$(jq -r '.tool_input.command // ""')

# 取り返しのつかない操作・本番への操作のパターン。docs/boundary/ から生成される（make boundary）
patterns_file="$(dirname "$0")/guard-patterns.txt"
if [ ! -f "$patterns_file" ]; then
  echo "guard.sh: $patterns_file がありません（make boundary を実行してください）。安全のため拒否します" >&2
  exit 2
fi
patterns=()
while IFS= read -r line; do
  case "$line" in ''|'#'*) continue ;; esac
  patterns+=("$line")
done < "$patterns_file"

for p in "${patterns[@]}"; do
  if printf '%s' "$cmd" | grep -Eq -- "$p"; then
    echo "guard.sh: このコマンドはブロックされました（パターン: $p）: $cmd" >&2
    exit 2
  fi
done

exit 0
