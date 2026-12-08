output "instance_id" {
  value = aws_instance.web.id
}

output "public_ip" {
  value = aws_instance.web.public_ip
}

output "website_url" {
  description = "Open this in the browser (wait about 1 minute after apply)"
  value       = "http://${aws_instance.web.public_ip}"
}

output "ami_used" {
  value = data.aws_ami.al2023.name
}
