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

variable "instance_type" {
  description = "EC2 size (t3.micro / t2.micro are Free Tier eligible)"
  type        = string
  default     = "t3.micro"
}

variable "my_ip_cidr" {
  description = "Your public IP for SSH, e.g. 49.36.10.20/32 (find it at checkip.amazonaws.com)"
  type        = string
  default     = "0.0.0.0/0" # open to all: OK for a 10-minute lab, NOT for real use
}
