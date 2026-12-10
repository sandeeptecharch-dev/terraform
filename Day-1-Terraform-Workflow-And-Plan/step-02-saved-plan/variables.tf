variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "terraform"
}

variable "owner" {
  description = "Your name, goes into the Owner tag"
  type        = string
  default     = "sandeep"
}
