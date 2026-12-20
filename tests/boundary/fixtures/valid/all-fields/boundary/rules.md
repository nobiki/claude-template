## 確認が必要な操作
- 内容: 公開の操作は、毎回確認する。
- 理由: 取り消しにくいため
- 確認: `Bash(git push:*)`
- 禁止: `Read(./.env)`
- 許可: `Bash(make:*)`
- パターン: `rm +-rf +/`
- 仕組み: `make security`
