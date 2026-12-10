resource "aws_s3_bucket" "notes" {
  bucket_prefix = "tfday1-plan-" # AWS adds a random suffix, so the name is unique
  force_destroy = true           # lets destroy delete the bucket even if it has files

  tags = {
    Project   = "tfday1"
    Owner     = var.owner
    ManagedBy = "terraform"
  }
}

output "bucket_name" {
  value = aws_s3_bucket.notes.bucket
}
