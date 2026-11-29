# IAM, STS, and S3

This lesson demonstrates AWS identity management and S3 operations using the Floci emulator and the AWS CLI in Docker.

## Prerequisites

- Docker and Docker Compose
- The Floci emulator running
- Bash-compatible terminal
- `curl`
- AWS CLI environment variables and network settings from [lesson 00](../00-installation/README.md)

Start Floci and load the environment:

```bash
cd ../00-installation
docker compose up -d floci
source env.sh
```

## Run the Lesson

From the repository root:

```bash
cd 01-IAM-STS-S3
bash iam-sts-s3.sh
```

The script can be run from any directory. It uses the following default values:

```bash
BUCKET=demo-bucket
USER_NAME=dev-user
ROLE_NAME=app-role
POLICY_NAME=read-demo
AWS_DOCKER_CLI_VERSION=2.42.1
```

## Lesson Flow

1. Prints the caller identity from STS.
2. Creates an IAM user.
3. Creates and attaches a policy granting `s3:GetObject` access to the demo bucket.
4. Creates an IAM role that can be assumed through STS.
5. Attaches the policy to the role.
6. Assumes the role and uses temporary credentials.
7. Creates an S3 bucket, uploads a file, and synchronizes a directory.
8. Enables S3 versioning and retrieves the oldest stored version.
9. Generates a five-second presigned URL and verifies that it expires.
10. Adds a lifecycle rule that expires current objects and noncurrent versions after 30 days.
11. Prompts to clean up all created resources.

## Generated Files

The script generates these files inside this directory:

- `policy.json`: read-only S3 policy
- `role.json`: role trust policy
- `hello.txt`: uploaded sample file
- `original.txt`: oldest retrieved object version
- `lifecycle.json`: S3 lifecycle configuration
- `site/index.html`: synchronized sample page
- `site/style.css`: synchronized sample stylesheet

## Cleanup

When the script prompts for cleanup, enter `y` or `Y`. It will attempt to remove:

- Object versions and objects in the demo bucket
- The S3 bucket
- The IAM role and policy attachments
- The IAM user and policy attachments
- The custom IAM policy

To stop Floci afterward:

```bash
cd ../00-installation
docker compose down
```

## What I learned

- Verify the active AWS identity with STS
- Create an IAM user, role, and read-only policy
- Attach policies to IAM identities
- Assume a role and use temporary credentials
- Create and populate an S3 bucket
- Upload files and synchronize a directory
- Enable object versioning and retrieve an older version
- Generate and test a presigned URL
- Configure an S3 lifecycle rule
- Remove the resources created by the script
