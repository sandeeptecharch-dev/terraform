# STEP 03: variables = inputs. Declare them here, give values in terraform.tfvars.

variable "region" {
  description = "AWS region to create resources in"
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "AWS CLI profile to use (from aws configure --profile)"
  type        = string
  default     = "terraform"
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
  # no default -> Terraform MUST get a value (tfvars, -var, or it will ask you)
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "enable_versioning" {
  description = "Turn on S3 versioning?"
  type        = bool
  default     = true
}

variable "extra_tags" {
  description = "Extra tags to add to every resource"
  type        = map(string)
  default     = {}
}
