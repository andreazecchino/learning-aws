variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-south-1"
}

variable "account" {
  description = "AWS account"
  type        = string
}

variable "access_key" {
  description = "AWS access key ID"
  type        = string
}

variable "secret_key" {
  description = "AWS secret access key ID"
  type        = string
}

variable "endpoint" {
  description = "Local Floci's endpoint"
  type        = string
  default     = "http://localhost:4566"
}
