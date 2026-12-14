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

  # Added to EVERY taggable resource this provider creates
  default_tags {
    tags = {
      Project     = "techudaan"
      Environment = "lab"
      ManagedBy   = "terraform"
      Owner       = var.owner
    }
  }
}
