terraform {
  # Which Terraform CLI versions may run this code
  required_version = ">= 1.6.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws" # registry.terraform.io/hashicorp/aws
      version = "~> 6.0"        # any 6.x, never 7.0
    }
  }
}

provider "aws" {
  region  = "ap-south-1"
  profile = "terraform"
}
