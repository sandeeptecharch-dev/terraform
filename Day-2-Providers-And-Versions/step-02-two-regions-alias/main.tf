# 1. Uses the default provider -> Mumbai
resource "aws_s3_bucket" "mumbai" {
  bucket_prefix = "tfday2-mumbai-"
  force_destroy = true
}

# 2. Uses the aliased provider -> N. Virginia
resource "aws_s3_bucket" "virginia" {
  provider      = aws.virginia
  bucket_prefix = "tfday2-virginia-"
  force_destroy = true
}

# 3. AWS provider 6.x only: set region on the resource itself, no alias needed
resource "aws_s3_bucket" "singapore" {
  region        = "ap-southeast-1"
  bucket_prefix = "tfday2-singapore-"
  force_destroy = true
}

# Data sources can use an alias too
data "aws_region" "virginia" {
  provider = aws.virginia
}

output "buckets" {
  value = {
    mumbai    = aws_s3_bucket.mumbai.bucket
    virginia  = aws_s3_bucket.virginia.bucket
    singapore = aws_s3_bucket.singapore.bucket
  }
}

output "aliased_region" {
  value = data.aws_region.virginia.region
}
