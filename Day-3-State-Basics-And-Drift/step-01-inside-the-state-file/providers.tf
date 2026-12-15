terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = "ap-south-1"
  profile = "terraform"

  default_tags {
    tags = {
      Project   = "tfday3"
      ManagedBy = "terraform"
    }
  }
}
