# STEP 05: data blocks READ things that already exist. They never create anything.
# Address: data.<TYPE>.<NAME>.<ATTRIBUTE>

# Who am I? (account id, user ARN)
data "aws_caller_identity" "me" {}

# Which region am I in?
data "aws_region" "current" {}

# Availability zones in this region
data "aws_availability_zones" "available" {
  state = "available"
}

# Every AWS account has a default VPC per region
data "aws_vpc" "default" {
  default = true
}

# Latest Amazon Linux 2023 AMI (AMI IDs differ per region and change often,
# so we LOOK IT UP instead of hard-coding "ami-0abc...")
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}
