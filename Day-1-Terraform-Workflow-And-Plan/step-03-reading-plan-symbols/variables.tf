variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "terraform"
}

# Change these three with -var to make each plan symbol appear.

variable "owner" {
  description = "Changing this only edits a tag  ->  ~ update in-place"
  type        = string
  default     = "sandeep"
}

variable "sg_description" {
  description = "AWS cannot edit an SG description  ->  -/+ destroy and then create replacement"
  type        = string
  default     = "Day 1 web security group"
}

variable "create_log_bucket" {
  description = "true = bucket exists, false = bucket removed  ->  - destroy"
  type        = bool
  default     = true
}
