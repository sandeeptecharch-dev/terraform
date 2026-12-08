output "who_am_i" {
  description = "Should show assumed-role/TerraformXxxRole/terraform-<env>"
  value       = data.aws_caller_identity.current.arn
}

output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "bucket_name" {
  value = aws_s3_bucket.lab.bucket
}
