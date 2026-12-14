# No tags here: gets all 4 default tags
resource "aws_s3_bucket" "plain" {
  bucket_prefix = "tfday2-plain-"
  force_destroy = true
}

# Own tags are ADDED to the defaults. Same key? The resource's value wins.
resource "aws_s3_bucket" "custom" {
  bucket_prefix = "tfday2-custom-"
  force_destroy = true

  tags = {
    Name        = "custom-bucket" # extra tag
    Environment = "dev"           # overrides default "lab"
  }
}

output "plain_tags_all" {
  value = aws_s3_bucket.plain.tags_all
}

output "custom_tags_all" {
  value = aws_s3_bucket.custom.tags_all
}
