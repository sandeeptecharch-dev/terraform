# STEP 06: real infrastructure. A web server in the default VPC.
# Order Terraform will use (from references, you never write the order):
#   data sources -> security group -> SG rules -> EC2 instance

# Manage the default VPC
resource "aws_default_vpc" "default" {
  tags = {
    Name        = "Default-VPC"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

# 1. Security group (a firewall) in the default VPC
resource "aws_security_group" "web" {
  name        = "tf-day1-web-sg"
  description = "Allow HTTP and SSH in, everything out"
  vpc_id      = data.aws_vpc.default.id # reference to a data source

  tags = {
    Name = "tf-day1-web-sg"
  }
}

# 2. Rules: one resource per rule (current recommended style)
resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id # reference -> SG created first
  description       = "HTTP from anywhere"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.web.id
  description       = "SSH from my IP"
  cidr_ipv4         = var.my_ip_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "all_out" {
  security_group_id = aws_security_group.web.id
  description       = "All outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # -1 = all protocols
}

# 3. The EC2 instance
resource "aws_instance" "web" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  vpc_security_group_ids      = [aws_security_group.web.id] # a LIST
  associate_public_ip_address = true

  # Script that runs once at first boot: install and start nginx
  user_data = file("${path.module}/user_data.sh")

  # Re-create the instance if the script changes
  user_data_replace_on_change = true

  tags = {
    Name = "tf-day1-web"
  }
}
