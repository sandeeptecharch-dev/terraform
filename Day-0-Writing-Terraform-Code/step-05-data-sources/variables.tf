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
