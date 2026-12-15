data "aws_vpc" "default" {
  default = true
}

resource "aws_s3_bucket" "notes" {
  bucket_prefix = "tfday3-notes-"
  force_destroy = true
}

resource "aws_security_group" "web" {
  name_prefix = "tfday3-web-"
  description = "Day 3 state demo"
  vpc_id      = data.aws_vpc.default.id
}

output "bucket_name" {
  value = aws_s3_bucket.notes.bucket
}

output "security_group_id" {
  value = aws_security_group.web.id
}
