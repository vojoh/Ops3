# ──────────────────────────────────────────────────────────────
#  Variables — Ops 3 Minecraft Infrastructure
# ──────────────────────────────────────────────────────────────

variable "onid" {
  description = "Your ONID username — used to name and tag every resource"
  type        = string
}

variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance size (t3.small recommended for Minecraft)"
  type        = string
  default     = "t3.small"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 20
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key to install on the instance"
  type        = string
  default     = "~/.ssh/cs312-key.pub"
}

variable "ssh_private_key_path" {
  description = "Path to the SSH private key for Ansible to connect"
  type        = string
  default     = "~/.ssh/cs312-key.pem"
}

variable "ecr_registry" {
  description = "ECR registry URI (account-id.dkr.ecr.region.amazonaws.com)"
  type        = string
}

variable "ecr_repo" {
  description = "ECR repository name"
  type        = string
  default     = "minecraft-server"
}

variable "minecraft_image_tag" {
  description = "Docker image tag to deploy from ECR"
  type        = string
  default     = "mc-1.21.1-build1"
}

variable "s3_backup_bucket" {
  description = "S3 bucket name for world backups"
  type        = string
}

variable "server_motd" {
  description = "Minecraft server Message of the Day"
  type        = string
  default     = "Johnny Vo - CS312"
}
