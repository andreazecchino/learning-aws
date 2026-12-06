resource "aws_s3_bucket" "demo" {
  bucket        = var.bucket_name
  force_destroy = var.force_destroy
}

resource "aws_s3_bucket_versioning" "demo" {
  count  = var.versioning_enabled ? 1 : 0
  bucket = aws_s3_bucket.demo.id

  versioning_configuration {
    status = "Enabled"
  }
}
