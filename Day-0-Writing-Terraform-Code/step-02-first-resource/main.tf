# STEP 02: first resource.
#
# resource "<PROVIDER>_<TYPE>" "<LOCAL_NAME>" { ... }
#            aws_s3_bucket      my_first_bucket
#
# - "aws_s3_bucket" = resource TYPE (from the AWS provider docs)
# - "my_first_bucket" = YOUR name for it, used only inside Terraform
# - Full address    = aws_s3_bucket.my_first_bucket

resource "aws_s3_bucket" "my_first_bucket" {
  # S3 names are global: CHANGE this to something unique (lowercase, no spaces)
  bucket = "change-me-tf-day1-step02-12345"

  tags = {
    Name    = "my-first-bucket"
    Project = "terraform-day1"
  }
}
