# tasks.md — タスクの順番

<!-- 1タスク = 30分以内で終わり、それぞれ make check が通る粒度にする -->
<!-- 確認コマンドは `make -f Makefile.python check`（design.md の採用案 C）。タスク 1 だけは例外（下記） -->

## 前提（あなたの操作。タスクには含めない）
- `uv` を導入する。sudo は不要で、`~/.local/bin` に入る
  ```bash
  curl -LsSf https://astral.sh/uv/install.sh | sh
  uv --version
  ```
  - 実行前に、https://docs.astral.sh/uv/ の手順と一致することを確認してください
  - `uv` が見つからない状態で `/next-task` を実行した場合は、タスク 1 に着手せずに止まる

## タスク

- [x] 1. Python 環境を整える（受け入れ条件 5 の下準備）
  - `pyproject.toml`: プロジェクト情報、開発用の依存（pytest、ruff）、pytest の `pythonpath = ["src"]`、ruff の最小設定
  - `uv sync` で `uv.lock` を生成する
  - `.gitignore` に `.venv/`、`__pycache__/`、`.pytest_cache/`、`.ruff_cache/` を追記する
  - `Makefile.python` を作る（現在の `Makefile` の fmt / lint / test を Python 用に差し替え、`check` と `security` はそのまま）
  - `.git/info/exclude` に `Makefile.python` を追記し、`git status` に出ないことを確認する
  - 完了条件: `uv sync` が成功し、`make -f Makefile.python fmt lint` が通る
  - 例外: この時点ではテストが1件もなく、pytest が終了コード 5（テストなし）になるため、`check` 全体はまだ通らない。タスク 2 で通る

- [ ] 2. `hello()` を追加する（受け入れ条件 1、5）
  - 先に `tests/test_hello.py` を書く（`assert hello() == "Hello, world"`）。この時点でテストが失敗することを確認する
  - 次に `src/hello.py` に `hello()` を実装する
  - 完了条件: `make -f Makefile.python check` が全体で通る（fmt、lint、test、security）

- [ ] 3. `main` 以外のブランチでは `/new-spec` が止まることを確認する（受け入れ条件 3、手動）
  - あなたが `spec/20261219-hello` ブランチ上で、`/new-spec dummy 確認用` を実行する
  - 確認すること: ブランチも `docs/specs/*-dummy/` も作られず、理由が報告される
  - 完了条件: `git branch` と `docs/specs/` の一覧が、実行前と変わっていない

- [ ] 4. コミット対象の最終確認と PR 本文の案（受け入れ条件 5）
  - `git status` と `git ls-files` で、コミット対象が design.md の「コミットする」一覧と一致し、`Makefile` が変更されていないことを確認する
  - PR 本文の案を示す（push と PR の作成は、あなたが行う）
  - 完了条件: `make -f Makefile.python check` が通り、`git diff main -- Makefile` が空
