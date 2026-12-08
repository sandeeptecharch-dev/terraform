# Creates 3 practice roles in YOUR single AWS account:
#   TerraformDevRole, TerraformStagingRole, TerraformProdRole (prod needs MFA)
# Each role trusts the IAM user that runs this code (terraform-user).
#
# Run with the "terraform" profile (the IAM user with admin rights):
#   terraform init && terraform apply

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
  region  = var.region
  profile = "terraform"
}

variable "region" {
  type    = string
  default = "ap-south-1"
}

# Who is running this? (Uses STS GetCallerIdentity under the hood.)
data "aws_caller_identity" "current" {}

locals {
  envs = {
    dev = {
      role_name   = "TerraformDevRole"
      require_mfa = false
      policy_arn  = "arn:aws:iam::aws:policy/PowerUserAccess"
    }
    staging = {
      role_name   = "TerraformStagingRole"
      require_mfa = false
      policy_arn  = "arn:aws:iam::aws:policy/PowerUserAccess"
    }
    prod = {
      role_name   = "TerraformProdRole"
      require_mfa = true
      policy_arn  = "arn:aws:iam::aws:policy/PowerUserAccess"
      # Experiment: change to ReadOnlyAccess and watch prod applies fail with AccessDenied
    }
  }
}

# Trust policy = WHO may assume the role
data "aws_iam_policy_document" "trust" {
  for_each = local.envs

  statement {
    sid     = "AllowCallerToAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [data.aws_caller_identity.current.arn]
    }

    dynamic "condition" {
      for_each = each.value.require_mfa ? [1] : []
      content {
        test     = "Bool"
        variable = "aws:MultiFactorAuthPresent"
        values   = ["true"]
      }
    }
  }
}

resource "aws_iam_role" "env" {
  for_each = local.envs

  name                 = each.value.role_name
  assume_role_policy   = data.aws_iam_policy_document.trust[each.key].json
  max_session_duration = 3600

  tags = {
    Environment = each.key
    ManagedBy   = "terraform"
  }
}

# Permission policy = WHAT the role may do
resource "aws_iam_role_policy_attachment" "env" {
  for_each = local.envs

  role       = aws_iam_role.env[each.key].name
  policy_arn = each.value.policy_arn
}

output "caller_arn" {
  value = data.aws_caller_identity.current.arn
}

output "role_arns" {
  description = "Paste these into ~/.aws/config"
  value       = { for k, r in aws_iam_role.env : k => r.arn }
}
