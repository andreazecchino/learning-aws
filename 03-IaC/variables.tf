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

variable "endpoint" {
  description = "Local Floci's endpoint"
  type        = string
  default     = "http://localhost:4566"
}

variable "bucket_name" {
  description = "Bucket's name"
  type        = string
  default     = "floci-terraformed-bucket"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Invalid bucket name: use alphanumeric string between 3 and 63 chars, lower case, hyphens and dots allowed"
  }
}

variable "versioning_enabled" {
  description = "Enable bucket versioning"
  type        = bool
  default     = true
}

variable "force_destroy" {
  description = "Destroy bucket even if it isn't empty"
  type        = bool
  default     = false
}
