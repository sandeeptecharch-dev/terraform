data "aws_vpc" "default" {
  default = true
}

resource "aws_s3_bucket" "app" {
  bucket_prefix = "tfday4-app-"
  force_destroy = true
}

resource "aws_security_group" "web" {
  name_prefix = "tfday4-web-"
  description = "Day 4 remote state demo"
  vpc_id      = data.aws_vpc.default.id
}

output "app_bucket" {
  value = aws_s3_bucket.app.bucket
}
