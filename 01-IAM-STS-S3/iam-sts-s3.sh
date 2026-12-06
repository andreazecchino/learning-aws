#!/usr/bin/env bash

set -euo pipefail

BUCKET="${BUCKET:-demo-bucket}"
USER_NAME="${USER_NAME:-dev-user}"
ROLE_NAME="${ROLE_NAME:-app-role}"
POLICY_NAME="${POLICY_NAME:-read-demo}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

aws() {
  docker run --rm -i \
    -e AWS_ENDPOINT_URL=$AWS_ENDPOINT_URL \
    -e AWS_DEFAULT_REGION=$AWS_DEFAULT_REGION \
    -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID \
    -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY \
    -e AWS_SESSION_TOKEN=${AWS_SESSION_TOKEN:-''} \
    --network floci-network \
    -q -v $HERE:/aws amazon/aws-cli:$AWS_DOCKER_CLI_VERSION "$@"
}

delete_all() {
  local bucket="$1" kind="$2" payload
  payload="$(aws s3api list-object-versions --bucket "$bucket" \
    --query "{Objects: ${kind}[].{Key: Key, VersionId: VersionId}}" \
    --output json 2>/dev/null || true)"
  if grep -q '"Key"' <<<"$payload"; then
    aws s3api delete-objects --bucket "$bucket" --delete "$payload" >/dev/null
  fi
}

log() { printf '\n==> %s\n' "$*"; }

# 1. Identity
log "Current Identity"
aws sts get-caller-identity
ACCOUNT_ID="$(
  aws --no-cli-auto-prompt sts get-caller-identity --query Account --output text | tr -cd '0-9'
)" # --no-cli-auto-prompt is used to clean the output before assign the result to env var

# 2. IAM user and policy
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
    --policy-document "file:///aws/policy.json" # the json file is inside the container
log "Attaching policy to user"
aws iam attach-user-policy --user-name "$USER_NAME" --policy-arn "$POLICY_ARN"
aws iam list-attached-user-policies --user-name "$USER_NAME"

# 3. IAM role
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
    --assume-role-policy-document "file:///aws/role.json" # the json file is inside the container
log "Attaching policy to role"
aws iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn "$POLICY_ARN"
aws iam list-attached-role-policies --role-name "$ROLE_NAME"

# 4. STS assume-role
log "STS: get temporary credentials"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"
CREDS="$(aws --no-cli-auto-prompt sts assume-role \
  --role-arn "$ROLE_ARN" \
  --role-session-name learning-session \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
  --output text)" # --no-cli-auto-prompt is used to clean the output before assign the result to env var
read -r TMP_KEY TMP_SECRET TMP_TOKEN <<<"$CREDS"
AWS_ACCESS_KEY_ID="$TMP_KEY" \
  AWS_SECRET_ACCESS_KEY="$TMP_SECRET" \
  AWS_SESSION_TOKEN="$TMP_TOKEN" \
  aws sts get-caller-identity

# 5. S3: Base commands
log "S3: bucket, upload and sync"
aws s3 ls "s3://$BUCKET/" || aws s3 mb "s3://$BUCKET"
echo "Hello Floci" >"$HERE/hello.txt"
aws s3 cp "/aws/hello.txt" "s3://$BUCKET/hello.txt" # the text file is inside the container
mkdir -p "$HERE/site"
echo '<h1>demo</h1>' >"$HERE/site/index.html"
echo 'body { margin: 0; }' >"$HERE/site/style.css"
aws s3 sync "/aws/site" "s3://$BUCKET/site/" # the site folder is inside the container
aws s3 ls "s3://$BUCKET/" --recursive

# 6. S3: Versioning
log "S3: file versioning"
aws s3api put-bucket-versioning \
  --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled

for v in 1 2 3; do
  echo "Version $v" | aws s3 cp - "s3://$BUCKET/versioned.txt"
  sleep 1
done

aws s3api list-object-versions \
  --bucket "$BUCKET" --prefix versioned.txt \
  --query 'Versions[].[VersionId,LastModified,IsLatest]' --output table

OLDEST="$(aws s3api list-object-versions \
  --bucket "$BUCKET" --prefix versioned.txt \
  --query 'Versions[-1].VersionId' --output text)"
aws s3api get-object \
  --bucket "$BUCKET" --key versioned.txt \
  --version-id "$OLDEST" "/aws/original.txt" # the text file is inside the container
echo "Source file content: $(cat "$HERE/original.txt")"

# 7. S3: Presigned URL
log "S3: presigned URL with expire time"
URL="$(aws s3 presign "s3://$BUCKET/hello.txt" --expires-in 5 | sed s"/floci/localhost/")"
echo "URL: $URL"
echo "Download: $(curl -fsS "$URL")"
sleep 7
if curl -fsS "$URL" >/dev/null 2>&1; then
  echo "WARNING! URL is still valid"
else
  echo "URL expired"
fi

# 8. S3: Lifecycle
log "S3: objects expire after 30 days"
cat >"$HERE/lifecycle.json" <<EOF
{
  "Rules": [
    {
      "ID": "expire-after-30-days",
      "Status": "Enabled",
      "Filter": { "Prefix": "" },
      "Expiration": { "Days": 30 },
      "NoncurrentVersionExpiration": { "NoncurrentDays": 30 }
    }
  ]
}
EOF
aws s3api put-bucket-lifecycle-configuration \
  --bucket "$BUCKET" \
  --lifecycle-configuration "file:///aws/lifecycle.json" # the json file is inside the container
aws s3api get-bucket-lifecycle-configuration --bucket "$BUCKET"

# 9. Cleanup
read -p "Cleanup? (y/n): " choice
if [[ "$choice" == "y" || "$choice" == "Y" ]]; then
  echo "Cleaning..."

  if aws s3api head-bucket --bucket "$BUCKET" >/dev/null 2>&1; then
    log "Deleting bucket $BUCKET and its own objects"
    delete_all "$BUCKET" Versions
    delete_all "$BUCKET" DeleteMarkers
    aws s3 rm "s3://$BUCKET" --recursive >/dev/null 2>&1 || true
    aws s3api delete-bucket --bucket "$BUCKET"
  else
    log "Missing bucket $BUCKET"
  fi

  log "Delete role, user and policy"
  aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn "$POLICY_ARN" 2>/dev/null || true
  aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || true
  aws iam detach-user-policy --user-name "$USER_NAME" --policy-arn "$POLICY_ARN" 2>/dev/null || true
  aws iam delete-user --user-name "$USER_NAME" 2>/dev/null || true
  aws iam delete-policy --policy-arn "$POLICY_ARN" 2>/dev/null || true

  log "Cleaned up"
else
  echo "Cleanup cancelled"
fi
