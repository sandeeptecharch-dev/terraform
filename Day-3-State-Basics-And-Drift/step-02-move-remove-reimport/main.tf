# Exercise: you will RENAME "logs" to "app_logs" (Part 2a),
# then make Terraform FORGET and RE-ADOPT the bucket (Part 2b).

resource "aws_s3_bucket" "logs" {
  bucket_prefix = "tfday3-logs-"
  force_destroy = true
}

output "bucket_name" {
  value = aws_s3_bucket.logs.bucket
}
