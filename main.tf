terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Security Group for StackStorm
resource "aws_security_group" "stackstorm_sg" {
  name        = "stackstorm-demo-sg"
  description = "Security group for StackStorm demo"

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidr
    description = "SSH access"
  }

  # StackStorm Web UI (HTTPS)
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "StackStorm Web UI (HTTPS)"
  }

  # StackStorm Web UI (HTTP)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "StackStorm Web UI (HTTP)"
  }

  # StackStorm API
  ingress {
    from_port   = 9101
    to_port     = 9101
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "StackStorm API"
  }

  # StackStorm Auth
  ingress {
    from_port   = 9100
    to_port     = 9100
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "StackStorm Auth"
  }

  # Outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "stackstorm-demo-sg"
  }
}

# EC2 Instance for StackStorm
resource "aws_instance" "stackstorm" {
  ami           = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  vpc_security_group_ids = [aws_security_group.stackstorm_sg.id]

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  user_data = file("${path.module}/user-data.sh")

  tags = {
    Name = "stackstorm-demo"
  }
}

# Elastic IP for stable public IP
resource "aws_eip" "stackstorm_eip" {
  instance = aws_instance.stackstorm.id
  domain   = "vpc"

  tags = {
    Name = "stackstorm-demo-eip"
  }
}
