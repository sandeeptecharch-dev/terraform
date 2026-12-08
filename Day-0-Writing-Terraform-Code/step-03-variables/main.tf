resource "aws_s3_bucket" "app" {
  bucket = var.bucket_name # read a variable with var.<name>

  # merge() joins two maps into one
  tags = merge(
    {
      Name        = var.bucket_name
      Environment = var.environment
    },
    var.extra_tags
  )
}

# Versioning is a SEPARATE resource in AWS provider v4+.
# It points to the bucket above -> Terraform creates the bucket first.
resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id # reference: <TYPE>.<NAME>.<ATTRIBUTE>

  versioning_configuration {
    # condition ? value_if_true : value_if_false
    status = var.enable_versioning ? "Enabled" : "Suspended"
  }
}
