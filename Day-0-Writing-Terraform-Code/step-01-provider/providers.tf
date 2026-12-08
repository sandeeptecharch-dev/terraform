# STEP 01: the smallest useful Terraform code.
# It creates NOTHING. It only tells Terraform:
#   1) which Terraform version is OK
#   2) which provider plugin to download (AWS)
#   3) how to connect to AWS (region + profile)

terraform {
  required_version = ">= 1.6.0" # Terraform CLI version allowed

  required_providers {
    aws = {
      source  = "hashicorp/aws" # registry.terraform.io/hashicorp/aws
      version = "~> 6.0"        # any 6.x version, but not 7.0
    }
  }
}

provider "aws" {
  region  = "ap-south-1" # Mumbai
  profile = "terraform"  # profile created with: aws configure --profile terraform
}
