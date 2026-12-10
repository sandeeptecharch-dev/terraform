# This file is BROKEN on purpose.
# 1. Run terraform fmt  -> fixes the spacing.
# 2. Run terraform validate -> shows 2 real errors. Fix them yourself.

resource "aws_s3_bucket" "notes" {
bucket_prefix="tfday1-notes-"
        force_destory = true
  tags = {
      Project = var.projekt
         ManagedBy="terraform"
  }
}
