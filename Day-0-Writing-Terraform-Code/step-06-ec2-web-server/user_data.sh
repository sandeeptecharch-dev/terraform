#!/bin/bash
# Runs as root on first boot (Amazon Linux 2023)
dnf install -y nginx
echo "<h1>Hello from Terraform Day 1</h1><p>Host: $(hostname -f)</p>" > /usr/share/nginx/html/index.html
systemctl enable --now nginx
