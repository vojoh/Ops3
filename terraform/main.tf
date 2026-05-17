# ──────────────────────────────────────────────────────────────
#  Ops 3 — Minecraft Infrastructure (Terraform)
#  Johnny Vo — CS312
# ──────────────────────────────────────────────────────────────

terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ─── Networking ──────────────────────────────────────────────
# Strategy: Use the default VPC with a public subnet.
# The instance gets a direct public IP — acceptable per the
# assignment constraints. No NAT gateway or load balancer needed.

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

# ─── AMI ─────────────────────────────────────────────────────
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# ─── SSH Key ─────────────────────────────────────────────────
resource "aws_key_pair" "minecraft" {
  key_name   = "minecraft-key-${var.onid}"
  public_key = file(var.ssh_public_key_path)

  tags = {
    Owner = var.onid
  }
}

# ─── Security Group ─────────────────────────────────────────
resource "aws_security_group" "minecraft" {
  name        = "minecraft-sg-${var.onid}"
  description = "Allow SSH and Minecraft traffic"
  vpc_id      = data.aws_vpc.default.id

  # SSH — admin access
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Minecraft — game clients
  ingress {
    description = "Minecraft"
    from_port   = 25565
    to_port     = 25565
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound (needed for Docker pulls, S3, ECR, etc.)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name  = "minecraft-sg-${var.onid}"
    Owner = var.onid
  }
}

# ─── EC2 Instance ────────────────────────────────────────────
resource "aws_instance" "minecraft" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.minecraft.key_name
  vpc_security_group_ids = [aws_security_group.minecraft.id]
  subnet_id              = data.aws_subnets.default.ids[0]
  iam_instance_profile   = "LabInstanceProfile"

  associate_public_ip_address = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
  }

  user_data = file("${path.module}/../cloud-init/userdata.yml")

  tags = {
    Name  = "minecraft-${var.onid}"
    Owner = var.onid
  }
}

# ─── Ansible Provisioner ────────────────────────────────────
# Chains Terraform → Ansible: after the instance is created,
# wait for SSH then run the playbook automatically.

resource "null_resource" "ansible" {
  depends_on = [aws_instance.minecraft]

  triggers = {
    instance_id = aws_instance.minecraft.id
  }

  provisioner "local-exec" {
    working_dir = "${path.module}/../ansible"
    command     = <<-EOT
      # Wait for cloud-init to finish and SSH to become available
      echo "Waiting for instance to be ready..."
      sleep 60

      # Generate dynamic inventory
      echo '[minecraft]' > inventory.ini
      echo '${aws_instance.minecraft.public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${var.ssh_private_key_path} ansible_ssh_common_args="-o StrictHostKeyChecking=accept-new"' >> inventory.ini

      # Run the playbook
      ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook \
        -i inventory.ini \
        playbook.yml \
        -e "ecr_registry=${var.ecr_registry}" \
        -e "ecr_repo=${var.ecr_repo}" \
        -e "minecraft_image_tag=${var.minecraft_image_tag}" \
        -e "s3_backup_bucket=${var.s3_backup_bucket}" \
        -e "aws_region=${var.aws_region}" \
        -e "server_motd=${var.server_motd}"
    EOT
  }
}
