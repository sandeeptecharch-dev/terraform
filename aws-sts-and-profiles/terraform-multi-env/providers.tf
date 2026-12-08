terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Pattern used here: base profile + assume_role inside Terraform.
# Terraform calls STS AssumeRole itself and uses the temporary credentials.
provider "aws" {
  region = var.region
  # "" means: no profile, use env vars / OIDC / instance role instead (CI)
  profile = var.base_profile == "" ? null : var.base_profile

  # Only assume a role when role_arn is set ("" skips it, e.g. in CI where
  # GitHub OIDC already gave us a role)
  dynamic "assume_role" {
    for_each = var.role_arn == "" ? [] : [var.role_arn]
    content {
      role_arn     = assume_role.value
      session_name = "terraform-${var.environment}"
    }
  }

  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# ---------------------------------------------------------------
# ALTERNATIVE pattern (simpler): let the AWS CLI profile do the
# AssumeRole. Delete the provider above and use:
#
# provider "aws" {
#   region  = var.region
#   profile = var.environment   # "dev" | "staging" | "prod" from ~/.aws/config
# }
#
# or leave profile out and run:  export AWS_PROFILE=dev
# NOTE: profiles with mfa_serial need an interactive MFA prompt,
# which Terraform cannot show. For prod-with-MFA, get a session first
# (see scripts/assume-role.sh) and export the temporary keys.
# ---------------------------------------------------------------
