# Outputs = values printed after apply (and readable with: terraform output)

output "bucket_name" {
  description = "Final bucket name (with random suffix)"
  value       = aws_s3_bucket.logs.bucket
}

output "bucket_arn" {
  value = aws_s3_bucket.logs.arn
}

output "bucket_region" {
  value = aws_s3_bucket.logs.region
}

output "common_tags" {
  value = local.common_tags
}
