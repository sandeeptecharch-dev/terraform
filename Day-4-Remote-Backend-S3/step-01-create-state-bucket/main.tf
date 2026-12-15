# The bucket that will HOLD Terraform state for every other project.
# Chicken-and-egg: this small project itself keeps LOCAL state.

data "aws_caller_identity" "me" {}

resource "aws_s3_bucket" "state" {
  # Account id makes the name unique and easy to recognise
  bucket = "tfstate-${data.aws_caller_identity.me.account_id}-ap-south-1"

  # LAB ONLY: lets destroy delete it even with state files inside.
  # In real life: force_destroy = false + lifecycle { prevent_destroy = true } (Day 9)
  force_destroy = true
}

# Keep every old version of every state file -> you can roll back a broken state
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt at rest (SSE-S3 is free)
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# State has secrets: nobody on the internet may ever read it
resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "state_bucket" {
  value = aws_s3_bucket.state.bucket
}
