#!/usr/bin/env bash
# 参加者用の IAM ユーザーをチームごとに作る（既存のアカウントを使うとき用。払い出しアカウントなら不要）
#   使い方: ./scripts/create-team-users.sh team01 [team02 ...]
#   先に deploy.sh でそのチームの環境を作っておくこと（API の ID を権限に使うため）
#   実行するたびにパスワードは作り直される（前のパスワードは使えなくなる）
source "$(dirname "$0")/lib.sh"
[ $# -ge 1 ] || { echo "使い方: $0 <環境ID> [環境ID ...]"; exit 1; }

user_stack_name() { echo "aws-cafe-user-$1"; }

# 英大文字・英小文字・数字・記号を必ず含む 16 文字（よくあるパスワードポリシーを満たすように）
gen_password() {
  python3 - <<'PY'
import secrets, string
sets = [string.ascii_uppercase, string.ascii_lowercase, string.digits, "#%+-_"]
alphabet = "".join(sets)
while True:
    pw = "".join(secrets.choice(alphabet) for _ in range(16))
    if all(any(c in s for c in pw) for s in sets):
        print(pw)
        break
PY
}

pw_file="$WORK_DIR/passwords"
: >"$pw_file"
pids=()
for team in "$@"; do
  api=$(output "$team" RestApiId 2>/dev/null || true)
  [ -n "$api" ] && [ "$api" != "None" ] || { log "$team: aws-cafe-$team スタックが見つかりません。先に deploy.sh を実行してください"; exit 1; }
  pw=$(gen_password)
  printf "%s\t%s\n" "$team" "$pw" >>"$pw_file"
  log "$team: 参加者用ユーザーを作成 ($(user_stack_name "$team"))"
  aws cloudformation deploy \
    --template-file "$REPO_DIR/cfn/team-user.yaml" \
    --stack-name "$(user_stack_name "$team")" \
    --parameter-overrides "TeamName=$team" "RestApiId=$api" "Password=$pw" \
    --capabilities CAPABILITY_NAMED_IAM >/dev/null &
  pids+=($!)
done

fail=0
for p in "${pids[@]}"; do wait "$p" || fail=1; done
[ $fail -eq 0 ] || { log "作成に失敗したスタックがあります。CloudFormation コンソールでイベントを確認してください"; exit 1; }

account=$(aws sts get-caller-identity --query Account --output text)
alias=$(aws iam list-account-aliases --query "AccountAliases[0]" --output text 2>/dev/null || true)
[ -n "$alias" ] && [ "$alias" != "None" ] && signin_id=$alias || signin_id=$account

echo
log "作成完了。参加者に配るログイン情報（パスワードはここにしか表示されません）:"
echo "ログインURL: https://$signin_id.signin.aws.amazon.com/console"
printf "%s\t%s\t%s\n" "環境ID" "ユーザー名" "パスワード"
while IFS=$'\t' read -r team pw; do
  printf "%s\t%s\t%s\n" "$team" "aws-cafe-$team" "$pw"
done <"$pw_file"
