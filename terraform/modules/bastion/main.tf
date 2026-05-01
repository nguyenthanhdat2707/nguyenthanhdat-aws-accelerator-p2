data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64"
}

locals {
  name_prefix = "${var.project}-${var.environment}"
}

resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  iam_instance_profile        = var.instance_profile_name
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail

    dnf makecache

    for pkg in mariadb105 mysql nmap-ncat bind-utils telnet; do
      dnf install -y "$pkg" || true
    done

    if ! command -v mysql >/dev/null 2>&1 && command -v mariadb >/dev/null 2>&1; then
      ln -sf "$(command -v mariadb)" /usr/local/bin/mysql
    fi
  EOF

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-bastion"
  })
}
