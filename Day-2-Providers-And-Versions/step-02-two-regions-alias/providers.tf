terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Default provider (no alias): every resource uses this unless told otherwise
provider "aws" {
  region  = "ap-south-1" # Mumbai
  profile = "terraform"
}

# Second copy of the same provider, for another region
provider "aws" {
  alias   = "virginia"
  region  = "us-east-1" # N. Virginia: CloudFront certificates and many global services live here
  profile = "terraform"
}
