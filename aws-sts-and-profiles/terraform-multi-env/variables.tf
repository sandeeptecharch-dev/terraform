variable "environment" {
  description = "dev, staging or prod"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "base_profile" {
  description = "Profile with long-term keys, used to call STS (\"\" = none)"
  type        = string
  default     = "terraform"
}

variable "role_arn" {
  description = "Role to assume for this environment (\"\" = do not assume)"
  type        = string
  default     = ""
}

variable "bucket_prefix" {
  type    = string
  default = "sts-lab"
}
