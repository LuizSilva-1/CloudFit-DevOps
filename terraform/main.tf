terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# -------------------------
# Variável nova: chave pública SSH (opcional)
# Preencha com o conteúdo do seu ~/.ssh/cloudfit.pub ao aplicar:
#   -var="ssh_public_key=$(cat ~/.ssh/cloudfit.pub)"
# Se deixar vazio, a instância sobe SEM keypair (use EC2 Instance Connect/SSM).
variable "ssh_public_key" {
  description = "Chave pública SSH para acesso (ex.: conteúdo de ~/.ssh/id_ed25519.pub). Vazia = sem keypair."
  type        = string
  default     = ""
}

# -------------------------
# VPC/AMI
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default_public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Amazon Linux 2023 (x86_64) oficial
data "aws_ami" "al2023" {
  owners      = ["137112412989"] # Amazon
  most_recent = true
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# -------------------------
# Security Group: HTTP 80 + SSH 22 (para depuração; em produção restrinja ao seu IP)
resource "aws_security_group" "web" {
  name        = "${var.project_name}-sg-web"
  description = "Allow HTTP/SSH inbound"
  vpc_id      = data.aws_vpc.default.id

  # HTTP 80
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH 22 (depuração; restrinja ao seu IP em produção)
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# -------------------------
# user_data: instala Python/Flask, desativa firewalld (se ativo),
# cria serviço systemd e grava logs de saúde
locals {
  user_data = <<-EOT
    #!/bin/bash
    set -euxo pipefail

    # instala Python e pip
    dnf install -y python3 python3-pip curl

    # cria app Flask
    mkdir -p /opt/cloudfit
    cat > /opt/cloudfit/app.py << 'PY'
from flask import Flask, jsonify
app = Flask(__name__)
@app.route('/status')
def status():
    return jsonify({'status': 'ok'})
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=80)
PY

    pip3 install flask

    # cria serviço systemd
    cat > /etc/systemd/system/cloudfit.service << 'UNIT'
[Unit]
Description=CloudFit Flask
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/bin/python3 /opt/cloudfit/app.py
Restart=always
User=root

[Install]
WantedBy=multi-user.target
UNIT

    systemctl daemon-reload
    systemctl enable --now cloudfit.service
  EOT
}


# -------------------------
# Key Pair (opcional). Só cria se ssh_public_key != "".
resource "aws_key_pair" "this" {
  count      = var.ssh_public_key != "" ? 1 : 0
  key_name   = "${var.project_name}-kp"
  public_key = var.ssh_public_key
}

# -------------------------
# SSM (Session Manager) – acesso via console sem abrir SSH local (recomendado)
resource "aws_iam_role" "ssm_role" {
  name = "${var.project_name}-ssm-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "ec2.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "${var.project_name}-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

# -------------------------
# EC2
resource "aws_instance" "web" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.web.id]
  subnet_id              = element(data.aws_subnets.default_public.ids, 0)

  associate_public_ip_address = true
  user_data                   = local.user_data
  user_data_replace_on_change = true

  # usa key pair se fornecida; do contrário, fica sem (use EC2 Instance Connect/SSM)
  key_name = length(aws_key_pair.this) > 0 ? aws_key_pair.this[0].key_name : null

  # Perfis SSM para Session Manager pelo Console
  iam_instance_profile = aws_iam_instance_profile.ssm_profile.name

  tags = {
    Name = "${var.project_name}-web"
  }
}

# -------------------------
# S3 opcional
resource "random_id" "suffix" {
  byte_length = 3
}

resource "aws_s3_bucket" "this" {
  count  = var.create_bucket ? 1 : 0
  bucket = "${var.project_name}-${random_id.suffix.hex}"
}
