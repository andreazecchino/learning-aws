# Infrastructure as Code with Terraform and OpenTofu

This lesson uses Terraform or OpenTofu to provision AWS IAM and S3 resources against the local Floci emulator.

It demonstrates two related configurations:

- `IAM/` creates an IAM role and a least-privilege policy for S3.
- `S3/` assumes that role and creates an S3 bucket, enables optional versioning and AES256 encryption, and uploads a text object.

## Prerequisites

- Docker and Docker Compose
- The Floci emulator running
- Terraform or OpenTofu
- Bash-compatible terminal
- AWS CLI variables and network settings from [lesson 00](../00-installation/README.md)

Start Floci and load the emulator settings:

```bash
cd ../00-installation
docker compose up -d floci
source env.sh
```

The AWS account ID used by Floci is `000000000000`.

## 1. Create the IAM resources

OpenTofu and Terraform use the same commands in this lesson. Replace `tofu` with `terraform` if you use Terraform.

From the repository root:

```bash
cd ../03-IaC/IAM

tofu init
tofu validate
tofu plan -var="account=000000000000" -var="access_key=$AWS_ACCESS_KEY_ID" -var="secret_key=$AWS_SECRET_ACCESS_KEY"
tofu apply -var="account=000000000000" -var="access_key=$AWS_ACCESS_KEY_ID" -var="secret_key=$AWS_SECRET_ACCESS_KEY"
```

This configuration creates:

- `terraform-s3-deployer-role`, an IAM role that can be assumed by the Floci account
- `terraform-s3-scoped-policy`, a scoped policy for the configured S3 bucket
- A policy attachment linking the role to the policy

The IAM configuration uses the AWS provider without validating credentials against AWS, and sends IAM requests to `http://localhost:4566`.

## 2. Create the S3 resources

After the IAM configuration has been applied, move to the S3 configuration:

```bash
cd ../S3

tofu init
tofu validate
tofu plan -var="account=000000000000"
tofu apply -var="account=000000000000"
```

The configuration:

- creates a bucket with default name `floci-terraformed-bucket`
- apply AES256 server-side encryption
- set bucket versioning when `versioning_enabled` is `true`
- creates `notes/hello.txt` file

The provider assumes `terraform-s3-deployer-role` before making S3 requests.

## 3. Verify the result

Set the AWS endpoint for verification on the host:

```bash
aws s3 ls
aws s3 ls s3://floci-terraformed-bucket --recursive --summarize
aws s3 cp s3://floci-terraformed-bucket/notes/hello.txt -
```

Terraform/OpenTofu will also print the bucket name and ARN as outputs:

```bash
tofu output
```

## Cleanup

Destroy the S3 resources before destroying the IAM resources:

```bash
cd ../S3
tofu destroy -var="account=000000000000"

cd ../IAM
tofu destroy -var="account=000000000000" -var="access_key=$AWS_ACCESS_KEY_ID" -var="secret_key=$AWS_SECRET_ACCESS_KEY"

# a IAM policy without "s3:DeleteBucket" and "s3:DeleteObject*" will prevent the S3 bucket from being deleted
```

To stop Floci afterward:

```bash
cd ../../00-installation
docker compose down
```

Use `docker compose down -v` only when you also want to remove Floci's persistent data.

## What I learned

- Define Terraform/OpenTofu providers and resource dependencies
- Configure an AWS provider for the local Floci emulator
- Use variables and variable validation
- Create an IAM role and policy, attaching them and assume that role from another Terraform/OpenTofu configuration
- Create and configure an S3 bucket
- Upload an object declaratively
- Read Terraform/OpenTofu outputs
- Destroy dependent infrastructure in the correct order
