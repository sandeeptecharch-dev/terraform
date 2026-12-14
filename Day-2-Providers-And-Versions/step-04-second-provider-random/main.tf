resource "random_pet" "name" {
  length = 2 # e.g. "brave-tiger"
}

resource "aws_s3_bucket" "pet" {
  bucket        = "tfday2-${random_pet.name.id}"
  force_destroy = true
}

output "bucket_name" {
  value = aws_s3_bucket.pet.bucket
}
