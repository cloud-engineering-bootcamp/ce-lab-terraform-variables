variable "aws_region" {
  description = "The AWS region to deploy resources in"
  type        = string
  default     = "eu-north-1"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "value"
  }
}

variable "bucket_prefix" {
  description = "Prefix for the S3 bucket name"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.bucket_prefix))
    error_message = "Bucket prefix can only contain alphanumeric characters and hyphens."
  }
}

variable "enable_versioning" {
  description = "Whether to enable versioning for the S3 bucket"
  type        = bool
  default     = false
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}
