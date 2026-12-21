# files — ファイルの読み書き

## 秘密情報のファイルを読まない
- 内容: `.env`、`.env.*`、`~/.aws/`、`~/.ssh/` を、読まない。
- 理由: 認証情報が、会話やログに残るのを防ぐため
- 禁止: `Read(./.env)`
- 禁止: `Read(./.env.*)`
- 禁止: `Read(~/.aws/**)`
- 禁止: `Read(~/.ssh/**)`

## Boundary の設定を、AI が変更しない
- 内容: `.claude/settings.json`、`.claude/settings.local.json`、`.claude/hooks/` を、AI は編集しない。変更は、人間が行う。
- 理由: AI が、自分を縛る設定を、書き換えられないようにするため
- 禁止: `Edit(./.claude/settings.json)`
- 禁止: `Edit(./.claude/settings.local.json)`
- 禁止: `Edit(./.claude/hooks/**)`

## docs/boundary/ を、AI が編集しない
- 内容: `docs/boundary/` の中のファイルを、AI は編集しない。変更は、人間が行い、`make boundary` で反映する。
- 理由: Boundary の正本を、AI が書き換えると、制約が意味を失うため
- 禁止: `Edit(/docs/boundary/**)`

## 秘密情報を、コードやログに書かない
- 内容: API キー、パスワード、トークンを、コードやログに書かない。
- 理由: リポジトリや、ログから、漏れるのを防ぐため
- 仕組み: `make security`（gitleaks）
