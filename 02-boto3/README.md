# 02 — Boto3 and Amazon S3

This lesson demonstrates how to use **Boto3**, the AWS SDK for Python, to manage Amazon S3 resources through Floci emulator.

The accompanying script provides a practical command-line interface for creating buckets, working with objects, and cleaning up old data.

## Prerequisites

- Python 3.14 or newer
- `uv` for dependency management
- Docker and Docker Compose
- Floci emulator running
- AWS CLI environment variables and network settings from [lesson 00](../00-installation/README.md)

Start Floci and load the environment:

```bash
cd ../00-installation
docker compose up -d floci
source env.sh
```

Then return to this lesson:

```bash
cd ../02-boto3
```

## Setup

Install the Python dependencies:

```bash
uv sync --locked
```

## Verify setup

Display the available commands:

```bash
uv run s3_tools.py --help
```

## Bucket Operations

### Create a bucket

```bash
uv run s3_tools.py make demo-bucket
```

The command checks for the bucket before attempting to create it.

### List buckets

```bash
uv run s3_tools.py list
```

## Object Operations

### List objects

```bash
uv run s3_tools.py list demo-bucket
```

Filter objects using a key prefix:

```bash
uv run s3_tools.py list demo-bucket --prefix images/
```

### Upload a file

```bash
uv run s3_tools.py upload demo-bucket ./example.txt
```

It uses the local filename as the S3 key unless `--key` is provided:

```bash
uv run s3_tools.py upload demo-bucket ./example.txt --key documents/example.txt
```

### Download an object

```bash
uv run s3_tools.py download demo-bucket documents/example.txt
```

Choose a custom local destination:

```bash
uv run s3_tools.py download demo-bucket documents/example.txt --file ./downloaded.txt
```

## Object Cleanup

Find and delete objects older than 30 days:

```bash
uv run s3_tools.py delete-older-than demo-bucket 30
```

Limit the cleanup by prefix:

```bash
uv run s3_tools.py delete-older-than demo-bucket 30 --prefix logs/
```

Preview the deletion without changing S3:

```bash
uv run s3_tools.py delete-older-than demo-bucket 30 --dry-run
```

The script deletes objects in batches of up to 1,000 keys.

## What I Learned

- Create and configure AWS service clients with Boto3
- Work with S3 buckets and objects
- Upload and download files using Boto3
- Iterate through paginated S3 listings
- Filter object listings with prefixes
- Compare object modification dates
- Perform safe previews with dry-run operations
- Submit object deletions in batches
