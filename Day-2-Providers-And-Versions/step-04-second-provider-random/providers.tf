terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    # A provider that never talks to a cloud: it just makes random values
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region  = "ap-south-1"
  profile = "terraform"
}

# random needs no configuration, so no provider "random" {} block is required
