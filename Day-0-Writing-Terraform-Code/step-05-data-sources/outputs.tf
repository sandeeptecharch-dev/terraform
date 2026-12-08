output "account_id" {
  value = data.aws_caller_identity.me.account_id
}

output "caller_arn" {
  value = data.aws_caller_identity.me.arn
}

output "region" {
  value = data.aws_region.current.region
}

output "availability_zones" {
  value = data.aws_availability_zones.available.names
}

output "default_vpc_id" {
  value = data.aws_vpc.default.id
}

output "default_vpc_cidr" {
  value = data.aws_vpc.default.cidr_block
}

output "latest_al2023_ami" {
  value = data.aws_ami.al2023.id
}

output "latest_al2023_ami_name" {
  value = data.aws_ami.al2023.name
}
