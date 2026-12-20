## make は実行してよい
- 内容: make のターゲットは、実行してよい。
- 理由: 検査を回すため
- 許可: `Bash(make:*)`

## terraform apply / destroy の禁止
- 内容: apply と destroy は実行しない。
- 理由: 本番環境を変更する可能性があるため
- 禁止: `Bash(terraform apply:*)`
- パターン: `terraform +(apply|destroy)`
