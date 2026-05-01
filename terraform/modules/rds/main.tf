locals {
  name_prefix = "${var.project}-${var.environment}"
}

resource "aws_db_subnet_group" "this" {
  name       = "${local.name_prefix}-db-subnet-group"
  subnet_ids = var.private_db_subnet_ids

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-db-subnet-group"
  })
}

resource "aws_db_instance" "this" {
  identifier                    = "${local.name_prefix}-mysql"
  engine                        = var.engine
  engine_version                = var.engine_version
  instance_class                = var.instance_class
  allocated_storage             = var.allocated_storage
  storage_type                  = "gp3"
  storage_encrypted             = true
  db_name                       = var.db_name
  username                      = var.username
  password                      = var.manage_master_user_password ? null : var.password
  manage_master_user_password   = var.manage_master_user_password
  master_user_secret_kms_key_id = var.master_user_secret_kms_key_id
  port                          = var.port
  db_subnet_group_name          = aws_db_subnet_group.this.name
  vpc_security_group_ids        = [var.rds_sg_id]
  publicly_accessible           = false
  multi_az                      = var.multi_az
  backup_retention_period       = var.backup_retention
  deletion_protection           = var.deletion_protection
  skip_final_snapshot           = var.skip_final_snapshot
  final_snapshot_identifier     = var.skip_final_snapshot ? null : "${local.name_prefix}-mysql-final"
  copy_tags_to_snapshot         = true
  auto_minor_version_upgrade    = true
  apply_immediately             = true

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-mysql"
  })
}
