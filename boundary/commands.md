# commands — コマンドの実行

## make は実行してよい
- 内容: `make` のターゲット（`make check` など）は、実行してよい。
- 理由: 完了の定義（`make check`）を、AI が確認できるようにするため
- 許可: `Bash(make:*)`

## terraform の確認系は実行してよい
- 内容: `terraform plan`、`validate`、`fmt` は、実行してよい。
- 理由: 環境を変えずに、変更の内容を確認できるため
- 許可: `Bash(terraform plan:*)`
- 許可: `Bash(terraform validate:*)`
- 許可: `Bash(terraform fmt:*)`

## terraform apply / destroy の禁止
- 内容: AI は、terraform の apply と destroy を実行しない。plan で止める。
- 理由: 本番環境を、取り返しのつかない形で変更する可能性があるため
- 禁止: `Bash(terraform apply:*)`
- 禁止: `Bash(terraform destroy:*)`
- パターン: `terraform +(apply|destroy)`

## AWS の削除・終了・ポリシー変更の禁止
- 内容: `aws` コマンドで、リソースの削除、終了、バケットポリシーの変更を行わない。
- 理由: 取り返しがつかず、影響範囲が大きいため
- パターン: `aws .*(delete|terminate|remove|put-bucket-policy)`

## 本番プロファイルの禁止
- 内容: 名前に `prod` を含む AWS プロファイルを、使わない。
- 理由: 本番環境への操作は、人間が行うため
- パターン: `--profile[= ]*prod`

## ルートやホームの再帰削除の禁止
- 内容: `/`、`~`、`$HOME` を対象にした、`rm -r` を実行しない。
- 理由: 作業ツリーの外のファイルを、失うため
- パターン: `rm +-[a-zA-Z]*r[a-zA-Z]* +(/|~|\$HOME)/?\*?( |$)`

## 本番の Kubernetes の変更の禁止
- 内容: 本番（`prod`、`production`）を対象にした、`kubectl` の delete と apply を実行しない。
- 理由: 本番環境を、取り返しのつかない形で変更する可能性があるため
- パターン: `kubectl +.*(delete|apply).*(prod|production)`
