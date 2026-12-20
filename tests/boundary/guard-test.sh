#!/usr/bin/env bash
# .claude/hooks/guard.sh が、危険なコマンドを止め、安全なコマンドを通すことを確かめる。
# guard.sh を、パターンのファイルから読む形に変えた前後で、同じ結果になるはずなので、変更の確認にも使う。
set -u
cd "$(dirname "$0")/../.."

guard=.claude/hooks/guard.sh
pass=0
fail=0

# check 期待(block|allow) コマンド
check() {
  local want="$1" cmd="$2" code
  jq -n --arg c "$cmd" '{tool_input: {command: $c}}' | "$guard" >/dev/null 2>&1
  code=$?
  if { [ "$want" = block ] && [ "$code" -eq 2 ]; } || { [ "$want" = allow ] && [ "$code" -eq 0 ]; }; then
    pass=$((pass + 1)); echo "ok   $want: $cmd"
  else
    fail=$((fail + 1)); echo "FAIL $want のはずが、終了コード $code: $cmd"
  fi
}

# 止める
check block 'terraform apply'
check block 'terraform destroy -auto-approve'
check block 'terraform  apply -var x=1'
check block 'aws ec2 terminate-instances --instance-ids i-123'
check block 'aws s3api delete-bucket --bucket b'
check block 'aws s3 ls --profile prod'
check block 'aws s3 ls --profile=prod-admin'
check block 'rm -rf /'
check block 'rm -rf ~'
check block 'rm -fr $HOME'
check block 'rm -rf /*'
check block 'git push --force origin main'
check block 'git push -f'
check block 'git push origin main --force'
check block 'git -C . push -f origin x'
check block 'kubectl delete pod web -n production'
check block 'kubectl apply -f x.yaml --namespace prod'

# 通す
check allow 'make check'
check allow 'git status'
check allow 'git log --oneline'
check allow 'git push origin spec/20261220-custom-boundary'
check allow 'rm -rf ./build'
check allow 'rm file.txt'
check allow 'terraform plan'
check allow 'aws s3 ls'
check allow 'aws s3 ls --profile dev'
check allow 'kubectl get pods -n production'

echo "--- guard: 成功 $pass / 失敗 $fail"
[ "$fail" -eq 0 ]
