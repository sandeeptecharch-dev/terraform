variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  description = "Laptop: export AWS_PROFILE=terraform. Jenkins: leave null, keys come from credentials."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Free tier size"
  type        = string
  default     = "t3.micro"
}

variable "owner" {
  description = "Goes into the Owner tag. Change it to see a ~ update in the plan."
  type        = string
  default     = "sandeep"
}
