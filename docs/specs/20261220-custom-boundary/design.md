# design.md — どう組むか

## 概要
`boundary/<分野>.md` を、Boundary の正本にする。ルールは、自然言語の `内容` と `理由` を必須とし、強制したいときだけ、機械が読む項目（`禁止` / `確認` / `許可`、`パターン`、`仕組み`）を足す。
`scripts/boundary/generate.sh`（bash + awk + jq）が、「生成で強制」のルールから、次の2つを決定的に生成する。
- `.claude/settings.json` の `permissions`（allow / ask / deny）。他のキー（`sandbox`、`hooks`）は、そのまま残す
- `.claude/hooks/guard-patterns.txt`（`guard.sh` が読む正規表現、1行1パターン）

`make boundary-check` が、生成結果とコミット済みの内容の食い違いと、`boundary/` の各ファイルが `CLAUDE.md` から import されているかを検査する。`make check` に含める。
「検査で強制」と「AI への指示のみ」のルールは、`CLAUDE.md` の import を通じて AI が読み、`/code-review` が違反を指摘する。
`boundary/` への `Edit` は deny する（ルールの1つとして、`boundary/files.md` に書き、生成で `settings.json` に反映する）。権限ルールは、`Edit(/boundary/**)`（`/` 始まりは、プロジェクト直下からのパス）と書く。`./boundary/**` と書くと、`tests/boundary/` や `scripts/boundary/` にも一致して、実装の編集まで止まるため。

## 変更するファイル・モジュール

新規（AI が作る）:
- `boundary/README.md`: 書式の説明、強制の種類の説明、分野の一覧
- `boundary/commands.md`: コマンドの実行（make、terraform、aws、kubectl、rm など）
- `boundary/files.md`: ファイルの読み書き（`.env`、`~/.aws`、`~/.ssh`、`.claude/`、`boundary/` など）
- `boundary/git.md`: git の操作（push、force push、PR の作成など）
- `scripts/boundary/generate.sh`: 生成と、`--check`（書き込まずに差分を検査）
- `scripts/boundary/check-imports.sh`: `boundary/*.md`（`README.md` を除く）が、すべて `CLAUDE.md` から import されているかの検査
- `tests/boundary/run.sh` と、フィクスチャ（正常系・異常系・期待出力）

変更（AI が変更する）:
- `Makefile`: `boundary`（生成）、`boundary-check`、`boundary-test` を追加。`check` に `boundary-check` と `boundary-test` を含める
- `CLAUDE.md`: `boundary/` の各ファイルを import する
- `AGENTS.md`: `boundary/` の扱い（従うべき制約、編集は人間、変更後に `make boundary` を人間が実行）を追記

変更（人間が行う。`.claude/hooks/` と `settings.json` は、AI が書けないため）:
- `.claude/hooks/guard.sh`: パターンを `guard-patterns.txt` から読むように変更
- `make boundary` の実行（生成物 `settings.json`、`guard-patterns.txt` の更新）

変更しない:
- README の「Boundary」節、`sandbox`、`hooks` の設定、CI、GitHub の保護

## データ構造 / インターフェース

### ルールの書式（`boundary/<分野>.md`）
1つのルールは、`## ルール名` の見出しと、決まった項目の箇条書きで書く。

```markdown
## terraform apply / destroy の禁止
- 内容: AI は、terraform の apply と destroy を実行しない。plan で止める。
- 理由: 本番環境を、取り返しのつかない形で変更する可能性があるため
- 禁止: `Bash(terraform apply:*)`
- 禁止: `Bash(terraform destroy:*)`
- パターン: `terraform +(apply|destroy)`
```

何も強制しない、自然言語だけのルールは、次のように書ける。

```markdown
## 小さく変更する
- 内容: 1タスクで、複数の関心事を混ぜない。
- 理由: レビューしやすくするため
```

必須の項目:
- `内容`: 自然言語の本文
- `理由`: 自然言語

任意の項目（強制を指定したいときだけ書く）:
- `禁止` / `確認` / `許可`: Claude Code の権限ルール。1行に1つ。禁止は deny、確認は ask、許可は allow に入る
- `パターン`: `guard.sh` の正規表現。1行に1つ
- `仕組み`: 検査の仕組み（例: `make security`（gitleaks）、`/code-review`）

「強制の種類」は、書かない。項目から、自動で判定する（生成の規則を参照）。
「検査で強制」の「検査」には、ツール（gitleaks など）と、AI の検査（`/code-review`）の両方を含める。

### 生成の規則
- 対象ファイルは、`boundary/*.md` のうち、`README.md` を除いたもの
- 順序は、ファイル名の昇順、ファイル内の出現順。同じ入力から、同じ出力を作る（決定的）
- 強制の種類は、項目から判定する。`禁止` / `確認` / `許可` / `パターン` のどれかがある → 生成で強制（`パターン` は、`guard.sh` が止める）。`仕組み` がある → 検査で強制。どちらもない → AI への指示のみ。両方ある場合は、生成で強制
- `settings.json` は、`permissions.allow`、`permissions.ask`、`permissions.deny` だけを置き換える。他のキーは、変更しない
- `guard-patterns.txt` は、先頭にコメント（生成物であること）と、1行1パターン

### コマンド
- `make boundary`: 生成して、`settings.json` と `guard-patterns.txt` を更新する（人間が実行）
- `make boundary-check`: 書き込まずに、生成結果とコミット済みの内容を比較し、`check-imports.sh` も実行する。差分があれば、失敗して表示する。種類ごとの件数と、強制のない（AI への指示のみの）ルールの一覧も表示する
- `make boundary-test`: 生成スクリプトの自動テスト（`tests/boundary/run.sh`）
- 環境変数 `BOUNDARY_DIR`、`SETTINGS`、`PATTERNS`、`CLAUDE_MD` で、入出力先を差し替えられる（テスト用）

## エラー処理
生成スクリプトは、次の場合に、何も書き込まずに、行番号つきのメッセージを出して、非ゼロで終了する。
- 必須項目（`内容`、`理由`）の欠落
- 未知の項目名
- 権限の形式が `名前(…)` でない
- 同じ権限が、異なる区分（禁止 / 確認 / 許可）に重複して書かれている
- `boundary/` に、ルールが1つもない
- `jq` が見つからない

## テスト方針
自動テスト（`make boundary-test`、`tests/boundary/run.sh`）:
- 受け入れ条件 2: `内容` や `理由` が欠けたフィクスチャが、エラーになる。項目から、種類が正しく判定される（生成で強制 / 検査で強制 / AI への指示のみ）
- 受け入れ条件 3: 正常系フィクスチャから、期待どおりの `permissions` と `guard-patterns.txt` が生成される（期待出力と比較）。`sandbox` と `hooks` が変わらない
- 受け入れ条件 5: 生成物を書き換えたフィクスチャで、`--check` が失敗し、差分が表示される
- 受け入れ条件 8（一部）: import が欠けたフィクスチャで、`check-imports.sh` が失敗する

手動で確認する項目:
- 受け入れ条件 1: `boundary/` に、3つの分野ファイルがある
- 受け入れ条件 4: 生成前の `settings.json` と `guard.sh` のパターンの、集合が、生成後と等しい（順序は問わない）。実装時に、1回比較する
- 受け入れ条件 6: 「検査で強制」のルールに違反する変更を作り、`/code-review` が指摘することを確認する（結果は、毎回同じとは限らない）
- 受け入れ条件 7: 反映後に、AI が `boundary/` を `Edit` しようとすると、拒否される
- 受け入れ条件 8: `AGENTS.md` と `CLAUDE.md` から `boundary/` にたどれる
- 受け入れ条件 9: 新しいルールを、書式に沿って足し、`make boundary` で反映される

## 検討した代替案
- **LLM で自由な文章から生成する**: 書きやすいが、結果が毎回変わり、`make check` の食い違い検査が成立しない。見送った。
- **YAML だけで書く**: 決定的で、パースも簡単だが、自然言語の説明が、書きにくい。「自然言語で明示的に記述する」という目的に合わない。見送った。
- **1ファイルの `boundary.md`**: 分野ごとの追加や、変更の履歴が追いにくいため、見送った（決定事項: `boundary/<分野>.md`）。
- **Python や Node で生成スクリプトを書く**: 構造化の処理は書きやすいが、雛形の言語を固定してしまう。`bash`、`awk`、`jq` は、`make setup` の必須ツールで、追加の依存がないため、見送った。
- **`guard.sh` の配列を、直接書き換える**: 生成物が、スクリプトの本体に混ざる。パターンを別ファイルにし、`guard.sh` が読む形にした。

## 要確認（実装時に検証）
- `/code-review` が、`CLAUDE.md` から import された `boundary/` のルールを、違反の判定に使うか。使わない場合は、`AGENTS.md` に、「レビュー時は `boundary/` の『検査で強制』のルールを確認する」と明記する。
- `boundary/` の `Edit` の deny は、反映すると、AI は `boundary/` を編集できなくなる。実装の最後に反映する（それまでの `boundary/` の作成は、AI が行う）。以後の変更は、人間が行う。
