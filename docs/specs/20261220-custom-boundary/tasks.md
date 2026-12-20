# tasks.md — タスクの順番

<!-- 1タスク = 30分以内で終わり、それぞれ make check が通る粒度にする -->
<!-- 【あなた】の付いたタスクは、人間が行う（AI は、必要な差分とコマンドを示して止まる） -->
<!-- 各タスクは、テストを先に書く。確認コマンドは `make check` -->

- [x] 1. テスト基盤と、パーサ・検証を作る（受け入れ条件 2）
  - 先に `tests/boundary/run.sh` とフィクスチャを書く（失敗を確認する）
    - 正常系: `内容`・`理由` だけのルール、権限つきのルール
    - 異常系: `内容` なし、`理由` なし、未知の項目名、権限の形式が不正、同じ権限が異なる区分に重複、ルールが0件
  - 次に `scripts/boundary/generate.sh` の、解析と検証だけを実装する（生成は、まだしない）
  - `Makefile` に `boundary-test` を追加し、`check` に含める
  - 完了条件: `make check` が通る（`boundary-test` を含む）

- [x] 2. 生成を実装する（受け入れ条件 3）
  - 先に期待出力（`permissions`、`guard-patterns.txt`）のフィクスチャを書く
    - 生成物が、ファイル名の昇順、出現順で、毎回同じになること
    - `sandbox` と `hooks` が、変わらないこと
  - `generate.sh` に、`settings.json` の `permissions` と `guard-patterns.txt` の生成を足す
  - 完了条件: `make check` が通る

- [x] 3. `--check` と、種類の一覧表示を実装する（受け入れ条件 2、5）
  - 先にテストを書く
    - 生成物が食い違うフィクスチャで、`--check` が失敗し、差分が出る
    - 一致するフィクスチャで、`--check` が成功する
    - 種類（生成で強制 / 検査で強制 / AI への指示のみ）の判定と、件数・強制のないルールの一覧の表示
  - `generate.sh --check` を実装する
  - 完了条件: `make check` が通る

- [x] 4. `check-imports.sh` を実装する（受け入れ条件 8 の一部）
  - 先にテストを書く: `boundary/*.md`（`README.md` を除く）が、すべて `CLAUDE.md` から import されていれば成功し、欠けていれば失敗する
  - `scripts/boundary/check-imports.sh` を実装する
  - 完了条件: `make check` が通る

- [x] 5. `boundary/` の記述を作る（受け入れ条件 1、9 の型）
  - 実施時の追加: 分野ファイル `workflow.md`（進め方）、`Makefile` の `boundary` と `boundary-check`（タスク 7 で必要）、`パターン` を「生成で強制」と判定する修正（design.md の判定規則の漏れ。design.md は、承認を得て修正済み）
  - `boundary/README.md`: 書式、項目、強制の種類の説明、分野の一覧
  - `boundary/commands.md`、`boundary/files.md`、`boundary/git.md`: 現在の `settings.json` と `guard.sh` の内容を、書式に沿って書き起こす
    - 新しく足すルール: `boundary/` への `Edit` の禁止（`Edit(/boundary/**)`）
    - 強制のない例: AGENTS.md の「小さく変更する」など、数件
    - 検査で強制する例: 秘密情報の混入（`make security`）、`main` の保護（GitHub）
  - `CLAUDE.md` に、`boundary/` の各ファイルの import を足す
  - `AGENTS.md` に、`boundary/` の扱い（従うべき制約。編集は人間。変更後に `make boundary` を人間が実行）を追記する
  - 完了条件: `make check` が通る（この時点では、`boundary-check` は、まだ `check` に含めない）

- [x] 6. 初回の生成が、現在の設定と同等であることを確認する（受け入れ条件 4）
  - 一時ディレクトリに、書き込まずに生成し、現在の `settings.json` の `permissions` と、`guard.sh` のパターンと、集合として比較する（順序は問わない）
  - 許容する差分は、`Edit(/boundary/**)` の追加だけ
  - 差分があれば、`boundary/` を直す
  - 完了条件: 比較の結果（差分なし、または許容する差分のみ）を報告する。`make check` が通る

- [x] 7. 【あなた】生成物を反映し、`guard.sh` を変更する
  - 手順（この順番を守る。`guard.sh` を先に変更すると、パターンのファイルがなく、すべての Bash が拒否される）:
    1. `make boundary` を実行する（`settings.json` と `guard-patterns.txt` が更新される）
    2. `.claude/hooks/guard.sh` を、パターンを `guard-patterns.txt` から読むように変更する（AI が、差分を示す）
    3. 次のコマンドが、期待どおりに通る・拒否されることを確認する（AI が、テスト用の一覧を示す）
  - 完了条件: `git diff` で、`settings.json` の差分が、タスク 6 で確認した内容と一致している
  - 注意: この反映で、`boundary/` への `Edit` が deny になり、AI は `boundary/` を編集できなくなる

- [x] 8. `check` に `boundary-check` を含める（受け入れ条件 5、8）
  - 先に、`boundary-check` が、現在のリポジトリで成功することを確認する
  - `Makefile` の `check` に、`boundary-check` を足す
  - 完了条件: `make check` が通る（`boundary-check` を含む）

- [x] 9. 【あなた】手動で確認する（受け入れ条件 6、7、8、9）
  - 6: 「検査で強制」のルールに違反する変更を作り、`/code-review` が指摘することを確認する。指摘しない場合は、`AGENTS.md` に、レビュー時は `boundary/` を確認する旨を足す
  - 7: AI に `boundary/` の編集を頼み、拒否されることを確認する
  - 8: `AGENTS.md` と `CLAUDE.md` から、`boundary/` にたどれることを確認する
  - 9: 新しいルールを、書式に沿って足し、`make boundary` で反映されることを確認する
  - 完了条件: 4項目の結果を、`review.md` に記録する

<!-- 以下は、タスク 9 の `/code-review` の指摘（nit）のうち、対応するもの -->

- [x] 10. 項目が、ルールの外にあるときは、エラーにする（`/code-review` の指摘）
  - 先にテストを書く: `## ` の前、または `# ` 見出しの下にある、既知の項目（`禁止:` など）が、エラーになる。通常の説明の箇条書き（`項目: 値` の形でないもの）は、エラーにしない
  - `generate.sh` の解析を直す（ルールの外にある既知の項目に、ファイル名と行番号つきのエラーを出す）
  - 完了条件: `make check` が通る

- [x] 11. 「止める」のケースが 0 件のときは、失敗する（`/code-review` の指摘）
  - 先にテストを書く: ケースが0件の `guard-test.sh` の入力で、失敗する（`block` と `allow` のそれぞれが、1件以上あること）
  - `guard-test.sh` に、件数のガードを足す
  - 完了条件: `make check` が通る

<!-- 以下は、ブランチ全体の `/code-review` の指摘（重要）への対応。nit 7件は、対応しない（理由は、review.md に記録する） -->

- [x] 12. 不正な正規表現の `パターン` を、エラーにする（`/code-review` の指摘）
  - 先にテストを書く: `kubectl +(delete`（かっこの対応なし）のような、`grep -E` で不正になるパターンが、ファイル名と行番号つきでエラーになる。正常なパターンは、通る
  - `generate.sh` で、各パターンを `grep -E` で検証する（終了コード 2 を、不正とする）。エラーは、何も書き込む前に出す
  - 完了条件: `make check` が通る（実物の `boundary/` のパターンが、すべて通る）
  - 補足: `guard.sh` が、`grep` の終了コード 2 を、ブロック扱いにする変更は、`.claude/hooks/` のため、人間が行う（任意）

- [x] 13. ルール内の、書式が崩れた項目を、エラーにする（`/code-review` の指摘）
  - 先にテストを書く: ルール内の箇条書きが、既知の項目名で始まり、直後が全角のコロン（`禁止：`）、または空白のない半角のコロン（`禁止:x`）のとき、エラーになる。`- 内容を確認する` のような、通常の説明は、エラーにしない
  - `generate.sh` の解析を直す（エラーには、ファイル名と行番号を付ける）
  - 完了条件: `make check` が通る（実物の `boundary/` が、通る）

<!-- 以下は、2回目のブランチ全体の `/code-review` の指摘（重要）への対応。nit 3件（バッククォートの2組目以降、仕組みの表示、権限の丸ごと置き換え）は、対応しない -->

- [x] 14. 閉じていないコードブロックを、エラーにする（`/code-review` の指摘）
  - 先にテストを書く: ``` を閉じ忘れたファイルが、ファイル名と行番号（開いた行）つきでエラーになる。閉じたコードブロックは、通る（`valid/readme-and-fence` が、既にある）
  - `generate.sh` の解析で、ファイルの末尾（次のファイルの先頭、または全体の終わり）に、コードブロックが開いたままなら、エラーにする
  - 完了条件: `make check` が通る（実物の `boundary/` が、通る）

- [x] 15. パターンが 0 件のときは、警告を出す（`/code-review` の指摘）
  - 先にテストを書く: パターンが 0 件のとき、`generate.sh` の生成時と `--check` の両方で、警告が出る（失敗は、しない）。パターンがあるときは、警告が出ない
  - `generate.sh` に、警告を足す（`guard.sh` が、何も止めなくなることを、メッセージに書く）
  - 完了条件: `make check` が通る
  - 補足: `guard.sh` が、パターン 0 件で拒否する変更は、しない（`.claude/hooks/` のため、人間が行う。任意）
