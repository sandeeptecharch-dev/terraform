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

variable "project" {
  description = "Short name used in every resource name"
  type        = string
  default     = "tfday1"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "vpc_cidr" {
  description = "IP range for the whole VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidr" {
  description = "IP range for the public subnet (must be inside vpc_cidr)"
  type        = string
  default     = "10.10.1.0/24"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "allowed_ssh_cidr" {
  description = "Who can SSH (your IP/32)"
  type        = string
  default     = "0.0.0.0/0"
}
