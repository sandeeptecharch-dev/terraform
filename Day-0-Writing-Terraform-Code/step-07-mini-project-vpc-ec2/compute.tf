resource "aws_instance" "web" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]

  # templatefile() = file() + fill in ${...} placeholders
  user_data = templatefile("${path.module}/templates/user_data.sh.tftpl", {
    project     = var.project
    environment = var.environment
  })
  user_data_replace_on_change = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(local.common_tags, { Name = "${local.name}-web" })

  # The route table must be attached before the server tries to reach the internet
  # (dnf install). Nothing references it, so we say it explicitly:
  depends_on = [aws_route_table_association.public]
}
