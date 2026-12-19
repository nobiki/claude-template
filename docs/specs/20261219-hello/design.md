# design.md — どう組むか

## 概要
`src/hello.py` に、`"Hello, world"` を返す関数 `hello()` を1つ追加する。
Python のツールは `uv`（環境・依存管理）、`pytest`（テスト）、`ruff`（整形・静的チェック）を使う。
Python 用の fmt / lint / test は、`main` の Makefile を変更せず、リポジトリ直下の `Makefile.python`（コミットしない）に置く。
`make -f Makefile.python check` で、requirements.md の受け入れ条件 5 を確認する。

## 変更するファイル・モジュール

コミットする:
- `src/hello.py`（新規）: `hello()` を定義する
- `tests/test_hello.py`（新規）: `hello()` のテスト
- `pyproject.toml`（新規）: プロジェクト情報、開発用の依存（pytest、ruff）、pytest と ruff の設定
- `uv.lock`（新規）: 依存のバージョンを固定する。`uv sync` で生成される
- `.gitignore`（追記）: `.venv/`、`__pycache__/`、`.pytest_cache/`、`.ruff_cache/`

コミットしない:
- `Makefile.python`（新規）: 現在の `Makefile` の fmt / lint / test を Python 用に差し替えたもの。`check` と `security` は、そのまま使う
  - `.git/info/exclude` に追記して、`git status` に出ないようにする（リポジトリの設定ファイルは変更しない）

変更しない:
- `Makefile`、`docs/steering/`、`src/.gitkeep`、`tests/.gitkeep`

## データ構造 / インターフェース

```python
# src/hello.py
def hello() -> str:
    return "Hello, world"
```

- 引数なし、戻り値は `str`。副作用なし（標準出力には書かない）

`Makefile.python` の差し替え内容:

```make
fmt:  uv run ruff format .
lint: uv run ruff check .
test: uv run pytest
```

## エラー処理
入力がなく、例外を起こす処理もないため、エラー処理は不要。

## テスト方針

| 受け入れ条件 | 方法 |
|---|---|
| 1. `hello()` が `"Hello, world"` を返す | 自動: `tests/test_hello.py` で `assert hello() == "Hello, world"`。pytest の `pythonpath` に `src` を指定して `from hello import hello` で読む |
| 2. `/new-spec` がブランチとディレクトリを作る | 手動: 今回の実行で確認済み（`spec/20261219-hello`、`docs/specs/20261219-hello/`） |
| 3. `main` 以外では `/new-spec` が止まる | 手動: このブランチ上で `/new-spec` を実行し、何も作られず、理由が報告されることを確認する |
| 4. `/next-task` が未完了タスクを1つだけ実装する | 手動: tasks.md の各タスクの実行で確認する |
| 5. `make check` が通る | 手動: `make -f Makefile.python check`（fmt、lint、test、security の全部） |

## 検討した代替案

- **Makefile の変更を取り込まない方法**（決めてほしい点）
  - A. `Makefile` を直接書き換え、コミットせずに置いておく
    - 長所: 受け入れ条件どおり、`make check` と打てる。編集後に自動で走る `make fmt` フックも、Python 用になる
    - 短所: `git commit -a` やスタッシュで、うっかり混ざる。ブランチを切り替えるたびに、変更が付いて回る
  - B. `Makefile` を書き換えてコミットし、PR の前に `git revert` で元へ戻す
    - 長所: 作業の履歴が残る
    - 短所: 履歴に、追加と取り消しの2つのコミットが残る
  - **C（採用案）. `Makefile.python` を別ファイルとして置く**
    - 長所: `Makefile` に触れないので、混ざる危険がない。`.git/info/exclude` で、`git status` にも出ない
    - 短所: `make check` ではなく、`make -f Makefile.python check` と打つ必要がある。編集後の自動 `make fmt` は、元の Makefile（TODO の `echo`）のまま動く
- **言語: Rattle**: 研究プレビューで、本番利用が非推奨。フルビルドに 32 GiB と4〜6時間が必要なため、見送った
- **`pip` + `venv`**: ツールは標準だが、仮想環境の手順が増えるため、見送った
- **`unittest`（標準ライブラリ）**: 追加の依存は不要だが、`pytest` のほうが記述が短く、一般的なため見送った

## 前提（あなたの操作）
- `uv` が未導入。導入は sudo が不要で、公式の手順で `~/.local/bin` に入る。コマンドは、tasks.md の段階で示す
