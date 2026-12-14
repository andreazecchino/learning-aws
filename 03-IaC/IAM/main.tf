terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region     = var.region
  access_key = var.access_key
  secret_key = var.secret_key

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    iam = var.endpoint
  }
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-south-1"
}

variable "access_key" {
  description = "AWS access key ID"
  type        = string
}

variable "secret_key" {
  description = "AWS secret access key ID"
  type        = string
}

variable "account" {
  description = "AWS account"
  type        = string
}

variable "endpoint" {
  description = "Local Floci's endpoint"
  type        = string
  default     = "http://localhost:4566"
}

variable "bucket_name" {
  description = "Bucket's name"
  type        = string
  default     = "floci-terraformed-bucket"
}

resource "aws_iam_role" "terraform_s3_deployer" {
  name = "terraform-s3-deployer-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.account}:root"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    ManagedBy = "Terraform/OpenTofu"
    Purpose   = "s3-deploy"
  }
}

resource "aws_iam_policy" "terraform_s3_scoped" {
  name        = "terraform-s3-scoped-policy"
  description = "Permission to manage a single bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:CreateBucket",
          "s3:DeleteBucket",
          "s3:List*",
          "s3:Get*",
          "s3:Put*",
        ]
        Resource = "arn:aws:s3:::${var.bucket_name}"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:Get*",
          "s3:Put*",
          "s3:DeleteObject*",
          "s3:ListBucketMultipartUploads"
        ]
        Resource = "arn:aws:s3:::${var.bucket_name}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "terraform_s3_attach" {
  role       = aws_iam_role.terraform_s3_deployer.name
  policy_arn = aws_iam_policy.terraform_s3_scoped.arn
}

