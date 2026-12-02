import argparse
import os
import sys
from datetime import UTC, datetime, timedelta
from pathlib import Path

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError

DELETE_BATCH_SIZE = 1000
DEFAULT_REGION = "eu-south-1"


def _kwargs(service):
    kwargs = {
        "endpoint_url": os.environ.get("AWS_ENDPOINT_URL") or None,
        "region_name": os.environ.get("AWS_DEFAULT_REGION", DEFAULT_REGION),
    }
    if service == "s3":
        kwargs["config"] = Config(s3={"addressing_style": "path"})
    return kwargs


def client(service):
    return boto3.client(service, **_kwargs(service))


def make_bucket(s3, bucket):
    try:
        s3.head_bucket(Bucket=bucket)
        return False
    except ClientError as exc:
        if exc.response["Error"]["Code"] not in ("404", "NoSuchBucket", "NotFound"):
            raise
    region = s3.meta.region_name
    params = {
        "Bucket": bucket,
        "CreateBucketConfiguration": {"LocationConstraint": region},
    }
    s3.create_bucket(**params)
    return True


def list_buckets(s3):
    return [b["Name"] for b in s3.list_buckets().get("Buckets", [])]


def upload_file(s3, bucket, path, key=None):
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {path}")
    key = key or path.name
    s3.upload_file(str(path), bucket, key)
    return key


def iter_objects(s3, bucket, prefix="", page_size=None):
    paginator = s3.get_paginator("list_objects_v2")
    config = {"PageSize": page_size} if page_size else {}
    for page in paginator.paginate(
        Bucket=bucket, Prefix=prefix, PaginationConfig=config
    ):
        yield from page.get("Contents", [])


def download_file(s3, bucket, key, filename=None):
    try:
        s3.head_object(Bucket=bucket, Key=key)
    except ClientError as e:
        if e.response["Error"]["Code"] in ("404", "NoSuchKey"):
            raise
    filename = filename or Path(".") / os.path.basename(key)
    s3.download_file(bucket, key, filename)
    return key


def delete_older_than(s3, bucket, days, prefix="", dry_run=False):
    now = datetime.now(UTC)
    cutoff = now - timedelta(days=days)
    old_keys = [
        obj["Key"]
        for obj in iter_objects(s3, bucket, prefix)
        if obj["LastModified"] < cutoff
    ]
    if dry_run:
        return old_keys

    for i in range(0, len(old_keys), DELETE_BATCH_SIZE):
        batch = old_keys[i : i + DELETE_BATCH_SIZE]
        response = s3.delete_objects(
            Bucket=bucket,
            Delete={"Objects": [{"Key": k} for k in batch], "Quiet": True},
        )
        errors = response.get("Errors", [])
        if errors:
            raise RuntimeError(f"Deleting errors: {errors}")
    return old_keys


def build_parser():
    parser = argparse.ArgumentParser(description="S3 tools")
    sub = parser.add_subparsers(dest="command", required=True)

    p_list = sub.add_parser("list", help="List buckets or buckets objects")
    p_list.add_argument("bucket", nargs="?")
    p_list.add_argument("--prefix", default="")

    p_make = sub.add_parser("make", help="Create bucket if not exists")
    p_make.add_argument("bucket")

    p_up = sub.add_parser("upload", help="Upload a file")
    p_up.add_argument("bucket")
    p_up.add_argument("file")
    p_up.add_argument("--key", help="Destination (default: file name)")

    p_down = sub.add_parser("download", help="Download a file")
    p_down.add_argument("bucket")
    p_down.add_argument("key")
    p_down.add_argument("--file", help="Destination (default: key)")

    p_del = sub.add_parser("delete-older-than", help="Delete objects older than N days")
    p_del.add_argument("bucket")
    p_del.add_argument("days", type=int)
    p_del.add_argument("--prefix", default="")
    p_del.add_argument("--dry-run", action="store_true")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    s3 = client("s3")

    try:
        if args.command == "make":
            result = make_bucket(s3, args.bucket)
            print(
                f"Bucket s3:://{args.bucket} {'created' if result else 'already exists'}"
            )

        elif args.command == "list":
            if args.bucket is None:
                for name in list_buckets(s3):
                    print(name)
            else:
                total = 0
                for obj in iter_objects(s3, args.bucket, args.prefix):
                    print(
                        f"{obj['LastModified']:%Y-%m-%d %H:%M:%S} "
                        f"{obj['Size']:>10} {obj['Key']}"
                    )
                    total += 1
                print(f"-- {total} objects")

        elif args.command == "upload":
            key = upload_file(s3, args.bucket, args.file, args.key)
            print(f"Uploaded s3://{args.bucket}/{key}")

        elif args.command == "download":
            key = download_file(s3, args.bucket, args.key, args.file)
            print(f"Downloaded s3://{args.bucket}/{key}")

        elif args.command == "delete-older-than":
            keys = delete_older_than(
                s3, args.bucket, args.days, args.prefix, args.dry_run
            )
            verb = "To be delete" if args.dry_run else "Deleted"
            for key in keys:
                print(f"{verb}: {key}")
            print(f"-- {len(keys)} objects")

    except (ClientError, FileNotFoundError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
