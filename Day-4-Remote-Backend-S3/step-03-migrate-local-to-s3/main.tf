resource "aws_s3_bucket" "legacy" {
  bucket_prefix = "tfday4-legacy-"
  force_destroy = true
}

output "legacy_bucket" {
  value = aws_s3_bucket.legacy.bucket
}
