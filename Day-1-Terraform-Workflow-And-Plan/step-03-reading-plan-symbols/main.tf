# Everything here is free: empty S3 buckets and a security group cost nothing.

data "aws_vpc" "default" {
  default = true
}

resource "aws_s3_bucket" "app" {
  bucket_prefix = "tfday1-app-"
  force_destroy = true

  tags = {
    Project = "tfday1"
    Owner   = var.owner
  }
}

resource "aws_security_group" "web" {
  name_prefix = "tfday1-web-"
  description = var.sg_description
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Project = "tfday1"
    Owner   = var.owner
  }
}

# count = 1 creates it, count = 0 removes it (count is covered properly on Day 8)
resource "aws_s3_bucket" "logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket_prefix = "tfday1-logs-"
  force_destroy = true

  tags = {
    Project = "tfday1"
  }
}

output "app_bucket" {
  value = aws_s3_bucket.app.bucket
}

output "security_group_id" {
  value = aws_security_group.web.id
}
