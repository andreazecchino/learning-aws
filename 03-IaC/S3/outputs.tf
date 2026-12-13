output "bucket_name" {
  description = "Bucket's name"
  value       = aws_s3_bucket.demo.bucket
}

output "bucket_arn" {
  description = "Bucket's ARN"
  value       = aws_s3_bucket.demo.arn
}
