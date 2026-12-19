# AGENTS.md — AIエージェントへの指示書

## 基本
- 返答は日本語で行う
- プロダクトの前提は docs/steering/ を参照する
- 設計判断の経緯は docs/decisions/ を参照する。新しい判断をしたら ADR を追加する

## コマンド
- 全チェック: `make check`（fmt / lint / test / security）
- テストのみ: `make test`
- フォーマット: `make fmt`

## 完了の定義
- `make check` が通ること。通るまで作業を終えない
- 新しい振る舞いには必ずテストを追加する
- チェックを通すためにテストを消したり、無効化したりしない

## 仕様の扱い
- 機能の作業は docs/specs/<日付-名前>/ で requirements.md → design.md → tasks.md の順に進める
  - <日付>は `YYYYMMDD`、<名前>は英小文字とハイフン（例: `20261219-user-login`）
  - 日付は推測せず `date +%Y%m%d` で取得する
- 各ファイルを書き終えたら止まり、人間の承認を待つ
- requirements.md と design.md は、人間の承認なしに変更しない
- tasks.md は1タスクずつ進め、完了したらチェックを入れる
- 不具合の修正は bugfix.md に再現手順・原因・修正方針を書いてから着手する
- 雛形は docs/specs/_template-feature/ と docs/specs/_template-bugfix/ にある

## 進め方
- 変更は小さく保つ。1タスクで複数の関心事を混ぜない
- 判断に迷ったら勝手に決めず、選択肢とトレードオフを示して止まる
- `git push`、本番環境への操作、外部サービスへの書き込みは行わない（Boundary 側でも制限している）
- 秘密情報（APIキー、パスワード、トークン）をコードやログに書かない
