terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # STEP 3b: remove the # from the 3 lines below, then run
  #   terraform init -migrate-state -backend-config=backend.hcl
  # backend "s3" {
  #   key = "day4/migrated/terraform.tfstate"
  # }
}

provider "aws" {
  region  = "ap-south-1"
  profile = "terraform"

  default_tags {
    tags = {
      Project   = "tfday4"
      ManagedBy = "terraform"
    }
  }
}
