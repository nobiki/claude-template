# claude-template

Claude CodeでFrontier engineeringを始めるためのテンプレート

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
make setup # MISSING が出なければOK
```


## Boundary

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

## 新しいプロジェクトの始め方

### 最初に1度だけやること

1. このテンプレートをコピーして `git init`
2. `docs/steering/` の4ファイルを埋める
3. `Makefile` の fmt / lint / test を使う言語のものに差し替える
4. `make check` が通る状態にする
5. GitHub で `main` を保護する（PR 必須、CI 必須、force push 禁止）
6. Claude Code 起動後に `/sandbox` で依存関係とサンドボックスの状態を確認する

### 新しいタスクが出るたびにやること

1. `claude` を起動して `/new-spec xxx ＜機能名＞`（`spec/YYYYMMDD-xxx` ブランチと `docs/specs/YYYYMMDD-xxx/` が作られる）
2. `docs/specs/YYYYMMDD-xxx/requirements.md` → `design.md` → `tasks.md` の順に、各ファイルを確認して承認する
3. `/next-task YYYYMMDD-xxx` を実行し、差分をレビューしてコミットする
4. tasks.md の未完了タスクがなくなるまで、3 を繰り返す
5. push の前に `/code-review medium` を実行し、指摘を確認する（結果は画面に出る。内容は手順 7 で `review.md` に記録する。直す場合は、1タスクとして扱う）
6. `git push` して PR を作る（人間が行う）
7. PR の URL と AI レビューの結果を、`docs/specs/YYYYMMDD-xxx/review.md` に書き、コミットして push する（AI に頼んでよい）。承認の前に済ませる
8. 人間のレビューと承認は、PR 上（コメント、Approve）で行う。メモは、`review.md` の「人間のレビュー」欄に書く。残したい AI の指摘は、PR にコメントとして転記してもよい（`/code-review medium <PR番号> --comment` で、投稿まで自動にもできる）
9. CI が通り、承認されたら `main` にマージし、ブランチを削除する

不具合の修正は、`fix/YYYYMMDD-xxx` ブランチを切り、`docs/specs/_template-bugfix/` を `docs/specs/YYYYMMDD-xxx/` にコピーして、`bugfix.md` に再現手順・原因・修正方針を書いてから着手する。
