# Installation

## Prerequisites

- Docker and Docker Compose
- Bash-compatible terminal
- AWS CLI variables from `env.sh`

## 1. Start Floci

From this directory:

```bash
docker compose up -d floci
docker compose ps
```

Keep Docker running while completing the lessons.

## 2. Configure the AWS CLI

Load the local emulator settings:

```bash
source env.sh
```

This sets the Floci endpoint, default region, test credentials, AWS CLI container version.

For AWS CLI, you can use the original CLI or the container one. If you use the container one, put the `aws.cli.sh` script into `~/.local/bin` folder and set execution permission, then check the AWS CLI:

```bash
aws --version
```

## 3. Verify the setup

### S3

```bash
aws s3 mb s3://demo-bucket
echo "hello floci" | aws s3 cp - s3://demo-bucket/hello.txt
aws s3 ls s3://demo-bucket
aws s3 cp s3://demo-bucket/hello.txt -
```

### SQS

```bash
aws sqs create-queue --queue-name orders
QUEUE_URL="$(aws sqs get-queue-url \
  --queue-name orders \
  --query QueueUrl \
  --output text)"

aws sqs send-message \
  --queue-url "$QUEUE_URL" \
  --message-body '{"event":"order.placed"}'

aws sqs receive-message --queue-url "$QUEUE_URL"
```

### DynamoDB

```bash
aws dynamodb create-table \
  --table-name Users \
  --attribute-definitions AttributeName=id,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

Verify that the table exists:

```bash
aws dynamodb list-tables
```

## Stop or Reset Floci

Stop the emulator:

```bash
docker compose down
```

Remove its persistent data as well:

```bash
docker compose down -v
```
