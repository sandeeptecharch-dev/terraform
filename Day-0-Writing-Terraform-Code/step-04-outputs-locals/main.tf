resource "aws_s3_bucket" "logs" {
  # bucket_prefix: AWS adds a random unique suffix, so no name clash
  bucket_prefix = "${local.name_prefix}-logs-"
  force_destroy = true # allow destroy even if the bucket has files (labs only!)

  tags = local.common_tags
}
