# claude-template

Claude Code でフロンティアエンジニアリングを始めるためのテンプレート

| 分類 | 役割 | 置き場所 |
|---|---|---|
| Spec | 何を作るか・どう組むか・順番 | `docs/specs/` |
| Steering | AIへの指示・前提知識 | `AGENTS.md`, `CLAUDE.md`, `docs/steering/` |
| Boundary | コードやツールで強制する制限 | `.claude/settings.json`, `.claude/hooks/`, `Makefile`, `.github/workflows/` |

Spec と Steering は AI が「読んで従う」もの、Boundary は AI が従わなくても「強制される」もの。

```
.
├── AGENTS.md / CLAUDE.md   # Steering（AIへの指示）
├── docs/
│   ├── steering/          # Steering（前提知識）
│   ├── specs/             # Spec（機能ごとの仕様）
│   └── decisions/         # ADR（設計判断の記録）
├── .claude/                # Boundary（権限・hooks・サンドボックス）
├── src/                    # ソースコード
└── tests/                  # テスト
```

## Setup

```bash
sudo apt update
sudo apt install -y git make jq bubblewrap socat
scripts/install-gitleaks.sh   # gitleaks（~/.local/bin）
curl -fsSL https://claude.ai/install.sh | bash   # Claude Code

make setup   # MISSING が出なければOK
```

- Claude Code 起動後に `/sandbox` で依存関係とサンドボックスの状態を確認する

## 新しいプロジェクトの始め方

1. このテンプレートをコピーして `git init`
2. `docs/steering/` の4ファイルを埋める
3. `Makefile` の fmt / lint / test を使う言語のものに差し替え
4. `make check` が通る状態にする
5. `claude` を起動して `/new-spec xxx ＜機能の説明＞`（`docs/specs/YYYYMMDD-xxx/` が作られる）
6. requirements → design → tasks をそれぞれ承認しながら進める
7. `/next-task YYYYMMDD-xxx` を繰り返す。差分をレビューしてコミット

## Boundary の中身

- **最重要**: 本番の AWS プロファイルや SSH 鍵をこの WSL 環境に置かない
- `.claude/settings.json`
  - `allow`: 確認なしで実行
  - `ask`: 毎回承認
  - `deny`: 禁止
  - サンドボックスを有効化
- `.claude/hooks/guard.sh`: `&&` 連結などで deny をすり抜けた危険コマンドを実行前に止める
- `make security`: gitleaks で秘密情報の混入をチェック（CI でも実行）
- GitHub 側で main ブランチを保護する（PR 必須、CI 必須、force push 禁止）

ルールは狭く始めて、毎回承認しているものから `ask` → `allow` に移していく。
