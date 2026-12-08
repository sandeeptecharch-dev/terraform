# Proves WHICH identity Terraform is really using.
data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "lab" {
  # bucket_prefix lets AWS add a random suffix, so the name is always unique
  bucket_prefix = "${var.bucket_prefix}-${var.environment}-"
  force_destroy = true
}
