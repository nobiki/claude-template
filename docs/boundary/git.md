# git — git の操作

## 読み取りは実行してよい
- 内容: `git status`、`git diff`、`git log` は、実行してよい。
- 理由: 変更を壊さずに、状況を確認できるため
- 許可: `Bash(git status *)`
- 許可: `Bash(git diff:*)`
- 許可: `Bash(git log:*)`

## push と PR の作成は確認する
- 内容: `git push` と `gh pr create` は、人間が行う。AI が実行する場合は、毎回、確認を取る。
- 理由: 外部への書き込みで、取り消しにくいため
- 確認: `Bash(git push:*)`
- 確認: `Bash(gh pr create:*)`

## force push の禁止
- 内容: `git push --force`（`-f`）を、実行しない。
- 理由: リモートの履歴を、失う可能性があるため
- 禁止: `Bash(git push --force:*)`
- 禁止: `Bash(git push -f:*)`
- パターン: `git +(.+ +)?push +(.+ +)?(-f|--force)( |=|$)`

## main に直接コミットしない
- 内容: 作業は、`main` から切った短命のブランチで行い、1つの Spec を、1つの PR にする。
- 理由: `main` を、常にリリース可能に保つため
- 仕組み: GitHub のブランチ保護（Rulesets）
