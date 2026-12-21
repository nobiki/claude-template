# claude-template

Claude CodeでFrontier engineeringを始めるためのテンプレート

| 分類 | 役割 | 置き場所 |
|---|---|---|
| Spec | 何を作るか・どう組むか・順番 | `docs/specs/` |
| Steering | AIへの指示・前提知識 | `AGENTS.md`, `CLAUDE.md`, `docs/steering/` |
| Boundary | コードやツールで強制する制限 | `docs/boundary/`, `.claude/settings.json`, `.claude/hooks/`, `Makefile`, `.github/workflows/` |

Spec と Steering は AI が「読んで従う」もの、Boundary は AI が従わなくても「強制される」もの。

```
.
├── AGENTS.md / CLAUDE.md   # Steering（AIへの指示）
├── docs/
│   ├── steering/          # Steering（前提知識）
│   ├── specs/             # Spec（機能ごとの仕様）
│   ├── decisions/         # ADR（設計判断の記録）
│   └── boundary/          # Boundary の正本（自然言語で書く）
├── .claude/                # Boundary（権限・hooks・サンドボックス）。permissions は docs/boundary/ から生成
├── scripts/                # スクリプト
├── src/                    # ソースコード
└── tests/                  # テスト
```

## Setup

```bash
make setup # MISSING が出なければOK
```


## Boundary

- **最重要**: 本番の AWS プロファイルや SSH 鍵をこの WSL 環境に置かない

### 書き方（docs/boundary/）

- 制約は `docs/boundary/<分野>.md` に、自然言語で書く（`内容` と `理由` は必須。強制したいときだけ `禁止:` `確認:` `許可:` `パターン:` `仕組み:` を足す）。書式は `docs/boundary/README.md`
- `CLAUDE.md` から読み込まれ、AI は従うべき制約として扱う。`禁止:` などを書くと、`make boundary` が `.claude/settings.json` の `permissions` と `.claude/hooks/guard-patterns.txt` を生成し、AI が従わなくても止まる
- 強制の種類は、書いた項目から自動で決まる（生成で強制 / 検査で強制 / AI への指示のみ）。強制のないルールは、`make boundary-check` が一覧する
- `docs/boundary/` は AI が編集できない。人間が編集し、`make boundary` で反映する。新しい分野のファイルは、`CLAUDE.md` に `@docs/boundary/<ファイル名>` を足す
- `make check` は、生成物の食い違いと、import 漏れも検査する（`make boundary-check`）

### 仕組み

- `.claude/settings.json`
  - `permissions` は、`docs/boundary/` から生成される（直接編集しない）
  - `allow`: 確認なしで実行
  - `ask`: 毎回承認
  - `deny`: 禁止
  - サンドボックスを有効化
- `.claude/hooks/guard.sh`: `&&` 連結などで deny をすり抜けた危険コマンドを実行前に止める（パターンは `guard-patterns.txt` を読む）
- `make security`: gitleaks で秘密情報の混入をチェック（CI でも実行）
- GitHub 側で main ブランチを保護する（PR 必須、CI 必須、force push 禁止）

ルールは狭く始めて、毎回承認しているものから `ask` → `allow` に移していく（`docs/boundary/` の `確認:` を `許可:` に変えて、`make boundary`）。

## 新しいプロジェクトの始め方

### 最初に1度だけやること

1. このテンプレートをコピーして `git init`
2. `docs/steering/` の4ファイルを埋める
3. `docs/boundary/` のルールを、プロジェクトに合わせて編集し、`make boundary` で反映する（人間が行う）
4. `Makefile` の fmt / lint / test を使う言語のものに差し替える
5. `make check` が通る状態にする
6. GitHub で `main` を保護する（PR 必須、CI 必須、force push 禁止）
7. Claude Code 起動後に `/sandbox` で依存関係とサンドボックスの状態を確認する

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

## 既存のプロジェクトにルールをコピーする

```bash
./copy.sh /path/to/target
```
