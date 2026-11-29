#!/usr/bin/env bash

set -euo pipefail

BUCKET="${BUCKET:-demo-bucket}"
USER_NAME="${USER_NAME:-dev-user}"
ROLE_NAME="${ROLE_NAME:-app-role}"
POLICY_NAME="${POLICY_NAME:-read-demo}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

aws() {
  docker run --rm -it \
    -e AWS_ENDPOINT_URL=$AWS_ENDPOINT_URL \
    -e AWS_DEFAULT_REGION=$AWS_DEFAULT_REGION \
    -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID \
    -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY \
    --network floci-network \
    -q -v $(pwd):/aws amazon/aws-cli:$AWS_DOCKER_CLI_VERSION "$@"
}

log() { printf '\n==> %s\n' "$*"; }

log "Current Identity"
aws sts get-caller-identity
ACCOUNT_ID="$(
  aws --no-cli-pager --no-cli-auto-prompt sts get-caller-identity --query Account --output text | tr -cd '0-9'
)"

log "Creating IAM user"
aws iam get-user --user-name "$USER_NAME" ||
  aws iam create-user --user-name "$USER_NAME"

log "Creating policy"
cat >"$HERE/policy.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadOnlyDemoBucket",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET}/*"
      ]
    }
  ]
}
EOF
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"
aws iam get-policy --policy-arn "$POLICY_ARN" ||
  aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document "file:///aws/policy.json"
log "Attaching policy to user"
aws iam attach-user-policy --user-name "$USER_NAME" --policy-arn "$POLICY_ARN"
aws iam list-attached-user-policies --user-name "$USER_NAME"

log "Creating role"
cat >"$HERE/role.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "AWS": "arn:aws:iam::${ACCOUNT_ID}:root" },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF
aws iam get-role --role-name "$ROLE_NAME" ||
  aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document "file:///aws/role.json"
log "Attaching policy to role"
aws iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn "$POLICY_ARN"
aws iam list-attached-role-policies --role-name "$ROLE_NAME"

log "STS get temporary credentials"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"
CREDS="$(aws --no-cli-pager --no-cli-auto-prompt sts assume-role \
  --role-arn "$ROLE_ARN" \
  --role-session-name learning-session \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
  --output text)"
read -r TMP_KEY TMP_SECRET TMP_TOKEN <<<"$CREDS"
AWS_ACCESS_KEY_ID="$TMP_KEY" \
  AWS_SECRET_ACCESS_KEY="$TMP_SECRET" \
  AWS_SESSION_TOKEN="$TMP_TOKEN" \
  aws sts get-caller-identity
