terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Variables are NOT allowed here. The values come from backend.hcl:
  #   terraform init -backend-config=backend.hcl
  backend "s3" {}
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
