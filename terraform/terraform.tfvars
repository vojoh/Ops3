# ──────────────────────────────────────────────────────────────
#  Variable Values — Ops 3 Minecraft Infrastructure
#  Update these to match your AWS Academy environment.
# ──────────────────────────────────────────────────────────────

onid                = "vojoh"
aws_region          = "us-east-1"
instance_type       = "t3.small"
root_volume_size    = 20
ssh_public_key_path = "~/.ssh/cs312-key.pub"
ssh_private_key_path = "~/.ssh/cs312-key.pem"
ecr_registry        = "818216022992.dkr.ecr.us-east-1.amazonaws.com"
ecr_repo            = "minecraft-server"
minecraft_image_tag = "mc-1.21.1-build1"
s3_backup_bucket    = "minecraft-backups-vojoh"
server_motd         = "Johnny Vo - CS312"
