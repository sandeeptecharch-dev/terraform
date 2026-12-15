data "aws_vpc" "default" {
  default = true
}

resource "aws_s3_bucket" "data" {
  bucket_prefix = "tfday3-drift-"
  force_destroy = true

  tags = {
    Owner = "sandeep"
  }
}

resource "aws_s3_bucket_versioning" "data" {
  bucket = aws_s3_bucket.data.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_security_group" "web" {
  name_prefix = "tfday3-drift-"
  description = "Day 3 drift demo"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Owner = "sandeep"
  }
}

output "bucket_name" {
  value = aws_s3_bucket.data.bucket
}

output "security_group_id" {
  value = aws_security_group.web.id
}
