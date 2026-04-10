terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS region to deploy the baseline resources"
  type        = string
  default     = "us-east-1"
}

variable "log_bucket_suffix" {
  description = "Unique suffix for the logging bucket name"
  type        = string
}

# Logging bucket — receives access logs from the secure baseline bucket
resource "aws_s3_bucket" "log_bucket" {
  bucket = "log-bucket-${var.log_bucket_suffix}"

  tags = {
    Purpose    = "access-logging"
    ManagedBy  = "terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "log_bucket_pab" {
  bucket = aws_s3_bucket.log_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Secure baseline bucket
resource "aws_s3_bucket" "secure_baseline" {
  bucket = "secure-baseline-${var.log_bucket_suffix}"

  tags = {
    Purpose    = "secure-baseline-demo"
    ManagedBy  = "terraform"
    CISControl = "2.1.5"
  }
}

# Block all public access — CIS AWS 2.1.5
resource "aws_s3_bucket_public_access_block" "secure_baseline_pab" {
  bucket = aws_s3_bucket.secure_baseline.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable versioning — CIS AWS 2.1.3
resource "aws_s3_bucket_versioning" "secure_baseline_versioning" {
  bucket = aws_s3_bucket.secure_baseline.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Enable server-side encryption — CIS AWS 2.1.1
resource "aws_s3_bucket_server_side_encryption_configuration" "secure_baseline_encryption" {
  bucket = aws_s3_bucket.secure_baseline.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# Enable access logging — CIS AWS 2.1.4
resource "aws_s3_bucket_logging" "secure_baseline_logging" {
  bucket        = aws_s3_bucket.secure_baseline.id
  target_bucket = aws_s3_bucket.log_bucket.id
  target_prefix = "secure-baseline-access-logs/"
}

# Deny non-SSL requests — CIS AWS 2.1.2
resource "aws_s3_bucket_policy" "secure_baseline_ssl_only" {
  bucket = aws_s3_bucket.secure_baseline.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyNonSSLRequests"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.secure_baseline.arn,
          "${aws_s3_bucket.secure_baseline.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

output "secure_baseline_bucket_name" {
  value = aws_s3_bucket.secure_baseline.bucket
}

output "log_bucket_name" {
  value = aws_s3_bucket.log_bucket.bucket
}
