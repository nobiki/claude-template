#!/usr/bin/env bash
# gitleaks を ~/.local/bin にインストールする（sudo 不要）
# 使い方: scripts/setup/install-gitleaks.sh [バージョン]   例: scripts/setup/install-gitleaks.sh 8.28.0
# 省略時は最新リリース。公式の checksums で SHA256 を検証してから置く
set -euo pipefail

for c in curl jq tar sha256sum install; do
  command -v "$c" >/dev/null 2>&1 || { echo "install-gitleaks.sh: $c が必要です" >&2; exit 1; }
done

ver="${1:-$(curl -fsSL https://api.github.com/repos/gitleaks/gitleaks/releases/latest | jq -r .tag_name)}"
ver="${ver#v}"
base="https://github.com/gitleaks/gitleaks/releases/download/v${ver}"
dest="${HOME}/.local/bin"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

(
  cd "$tmp"
  curl -fsSLO "${base}/gitleaks_${ver}_linux_x64.tar.gz"
  curl -fsSLO "${base}/gitleaks_${ver}_checksums.txt"
  # 検証に失敗したら set -e でここで止まり、何も置かない
  sha256sum --ignore-missing -c "gitleaks_${ver}_checksums.txt"
  tar -xzf "gitleaks_${ver}_linux_x64.tar.gz" gitleaks
  mkdir -p "$dest"
  install -m 755 gitleaks "$dest/gitleaks"
)

echo "installed: $dest/gitleaks (v${ver})"
on_path=0
IFS=: read -ra path_entries <<<"$PATH"
for e in "${path_entries[@]}"; do
  if [ "${e%/}" = "$dest" ]; then on_path=1; fi
done
if [ "$on_path" -eq 0 ]; then
  echo "注意: $dest が PATH に入っていません" >&2
fi
