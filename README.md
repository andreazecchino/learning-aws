# Learning AWS with Floci

A hands-on, step-by-step journey for learning AWS using the [Floci emulator](https://github.com/floci/floci).

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) with Docker Compose support
- A terminal with `bash`-compatible syntax
- `curl` for the presigned URL exercise

## Lessons

| # | Lesson | What you will learn |
|---|--------|---------------------|
| 00 | [Installation](00-installation/README.md) | Start Floci with Docker Compose, configure the AWS CLI container, and verify S3, SQS, and DynamoDB requests |
| 01 | [IAM, STS, and S3](01-IAM-STS-S3/iam-sts-s3.sh) | Create IAM users, policies, and roles; assume a role with STS; and practice S3 uploads, sync, versioning, presigned URLs, and lifecycle configuration |

## Quick start

Start the local AWS emulator:

```bash
cd 00-installation
docker compose up -d floci
```

Follow [lesson 00](00-installation/README.md) for the initial setup and verification commands.

To run the IAM, STS, and S3 walkthrough:

```bash
cd ../01-IAM-STS-S3
source ../00-installation/env.sh
bash iam-sts-s3.sh
```

The script creates demo IAM resources and S3 objects in Floci. At the end, it asks whether to clean them up.

## Notes

- These lessons use the local Floci emulator, not a real AWS account. Do not use the example credentials with AWS.
- Lesson 01 runs the AWS CLI in Docker and connects it to the `floci-network` Compose network.
- Lesson 01 generates policy, role, and sample files in its own directory while running.
- Stop Floci from `00-installation` with `docker compose down`.
