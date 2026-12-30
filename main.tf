# Key pair bhi Terraform se banega
resource "tls_private_key" "key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "key" {
  key_name   = var.key_name
  public_key = tls_private_key.key.public_key_openssh
}

resource "local_file" "pem" {
  filename        = "${path.module}/${var.key_name}.pem"
  content         = tls_private_key.key.private_key_pem
  file_permission = "0400"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_security_group" "servers" {
  name        = "${var.environment}-servers-sg"
  description = "SSH and Jenkins access from my IP only"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  ingress {
    description = "Jenkins"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-servers-sg"
  }
}

resource "aws_instance" "servers" {
  for_each = var.instances

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value.instance_type
  key_name               = aws_key_pair.key.key_name
iam_instance_profile = aws_iam_instance_profile.servers.name
  vpc_security_group_ids = [aws_security_group.servers.id]
  user_data              = file(each.value.script)

  tags = {
    Name = "${var.environment}-${each.key}"
    Role = each.key
    Env  = var.environment
  }
}

resource "aws_ecr_repository" "repos" {
  for_each = toset(var.ecr_repos)

  name                 = "${var.environment}-${each.key}"
  image_tag_mutability = "MUTABLE"
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }
  
}