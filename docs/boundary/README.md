# docs/boundary/ — Boundary を自然言語で書く場所

`docs/boundary/<分野>.md` が、このプロジェクトの Boundary（AI が越えてはいけない線）の正本です。
`CLAUDE.md` から読み込まれ、AI は、ここに書かれたことを、従うべき制約として扱います。

編集するのは、人間です。AI は、編集しません（反映後は、`Edit` が拒否されます）。

## 書き方

1つのルールは、`## ルール名` の見出しと、`- 項目: 値` の箇条書きで書きます。
項目名と値の間は、半角のコロン（`:`）と、半角の空白です（全角のコロンは、認識されません）。

```markdown
## terraform apply / destroy の禁止
- 内容: AI は、terraform の apply と destroy を実行しない。plan で止める。
- 理由: 本番環境を、取り返しのつかない形で変更する可能性があるため
- 禁止: `Bash(terraform apply:*)`
- 禁止: `Bash(terraform destroy:*)`
- パターン: `terraform +(apply|destroy)`
```

必須の項目:
- `内容`: 自然言語の本文
- `理由`: 自然言語

任意の項目（強制を指定したいときだけ書く。1行に1つ。値は、バッククォートで囲む）:
- `禁止` / `確認` / `許可`: Claude Code の権限ルール。それぞれ、deny / ask / allow になる
- `パターン`: `guard.sh` が、Bash コマンドを止める正規表現
- `仕組み`: 検査の仕組み（例: `make security`、`/code-review`）。バッククォートは、なくてもよい

## 強制の種類

種類は、書かずに、書かれた項目から、自動で決まります。

- 生成で強制: `禁止` / `確認` / `許可` / `パターン` のどれかがある。`make boundary` が、`.claude/settings.json` の `permissions` と、`guard-patterns.txt` を生成する。AI が従わなくても、止まる
- 検査で強制: `仕組み` がある。ツール（gitleaks など）や、AI の検査（`/code-review`）が、違反を見つける。毎回、同じ結果になるとは限らない
- AI への指示のみ: どれもない。AI が従うことを、期待するだけ。違反しても、止まらない

`make boundary-check` が、種類ごとの件数と、「AI への指示のみ」のルールの一覧を表示します。

## 反映の手順（人間が行う）

1. `docs/boundary/*.md` を編集する
2. `make boundary` を実行する（`.claude/settings.json` と `.claude/hooks/guard-patterns.txt` が更新される）
3. 新しい分野のファイルを足したときは、`CLAUDE.md` に `@docs/boundary/<ファイル名>` の行を足す
4. `make check` が通ることを確認する（生成物との食い違いと、import 漏れが、検出される）

## 範囲

このファイルから生成するのは、`permissions` と、`guard-patterns.txt` だけです。
`sandbox`、`hooks`、GitHub のブランチ保護、CI の設定は、生成しません。

## 分野の一覧

- `commands.md`: コマンドの実行
- `files.md`: ファイルの読み書き
- `git.md`: git の操作
- `workflow.md`: 進め方
