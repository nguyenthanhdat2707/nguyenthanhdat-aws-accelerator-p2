locals {
  name_prefix = "${var.project}-${var.environment}"
}

resource "aws_security_group" "ealb" {
  name        = "${local.name_prefix}-ealb-sg"
  description = "External ALB security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-ealb-sg"
  })
}

resource "aws_security_group" "fe" {
  name        = "${local.name_prefix}-fe-sg"
  description = "Frontend ECS tasks security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-fe-sg"
  })
}

resource "aws_security_group" "ialb" {
  name        = "${local.name_prefix}-ialb-sg"
  description = "Internal ALB security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-ialb-sg"
  })
}

resource "aws_security_group" "be" {
  name        = "${local.name_prefix}-be-sg"
  description = "Backend ECS tasks security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-be-sg"
  })
}

resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-rds-sg"
  description = "RDS security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-rds-sg"
  })
}

resource "aws_security_group" "vpce" {
  name        = "${local.name_prefix}-vpce-sg"
  description = "VPC endpoint security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-vpce-sg"
  })
}

resource "aws_security_group" "bastion" {
  name        = "${local.name_prefix}-bastion-sg"
  description = "Private bastion security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-bastion-sg"
  })
}

resource "aws_security_group" "migration" {
  name        = "${local.name_prefix}-migration-sg"
  description = "Migration task security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-migration-sg"
  })
}

resource "aws_vpc_security_group_ingress_rule" "ealb_http" {
  security_group_id = aws_security_group.ealb.id
  description       = "Allow HTTP from the internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.ealb_http
  to_port           = var.ports.ealb_http
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "ealb_to_fe" {
  security_group_id            = aws_security_group.ealb.id
  description                  = "Forward traffic to frontend tasks"
  referenced_security_group_id = aws_security_group.fe.id
  from_port                    = var.ports.fe_app
  to_port                      = var.ports.fe_app
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "fe_from_ealb" {
  security_group_id            = aws_security_group.fe.id
  description                  = "Allow frontend traffic from external ALB"
  referenced_security_group_id = aws_security_group.ealb.id
  from_port                    = var.ports.fe_app
  to_port                      = var.ports.fe_app
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "fe_to_ialb" {
  security_group_id            = aws_security_group.fe.id
  description                  = "Call backend through internal ALB"
  referenced_security_group_id = aws_security_group.ialb.id
  from_port                    = var.ports.ialb_http
  to_port                      = var.ports.ialb_http
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "fe_to_vpce" {
  security_group_id            = aws_security_group.fe.id
  description                  = "Reach VPC interface endpoints"
  referenced_security_group_id = aws_security_group.vpce.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "fe_to_internet_https" {
  security_group_id = aws_security_group.fe.id
  description       = "HTTPS via NAT fallback"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.https
  to_port           = var.ports.https
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "ialb_from_fe" {
  security_group_id            = aws_security_group.ialb.id
  description                  = "Allow frontend traffic to internal ALB"
  referenced_security_group_id = aws_security_group.fe.id
  from_port                    = var.ports.ialb_http
  to_port                      = var.ports.ialb_http
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "ialb_to_be" {
  security_group_id            = aws_security_group.ialb.id
  description                  = "Forward traffic to backend tasks"
  referenced_security_group_id = aws_security_group.be.id
  from_port                    = var.ports.be_app
  to_port                      = var.ports.be_app
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "be_from_ialb" {
  security_group_id            = aws_security_group.be.id
  description                  = "Allow backend traffic from internal ALB"
  referenced_security_group_id = aws_security_group.ialb.id
  from_port                    = var.ports.be_app
  to_port                      = var.ports.be_app
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "be_to_rds" {
  security_group_id            = aws_security_group.be.id
  description                  = "Connect backend to RDS"
  referenced_security_group_id = aws_security_group.rds.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "be_to_vpce" {
  security_group_id            = aws_security_group.be.id
  description                  = "Reach VPC interface endpoints"
  referenced_security_group_id = aws_security_group.vpce.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "be_to_internet_https" {
  security_group_id = aws_security_group.be.id
  description       = "HTTPS via NAT fallback"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.https
  to_port           = var.ports.https
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_be" {
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow backend access to MySQL"
  referenced_security_group_id = aws_security_group.be.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_bastion" {
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow bastion access to MySQL"
  referenced_security_group_id = aws_security_group.bastion.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_migration" {
  security_group_id            = aws_security_group.rds.id
  description                  = "Allow migration tasks to MySQL"
  referenced_security_group_id = aws_security_group.migration.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "rds_all_egress" {
  security_group_id = aws_security_group.rds.id
  description       = "Default outbound access for dev RDS"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_fe" {
  security_group_id            = aws_security_group.vpce.id
  description                  = "Allow frontend access to interface endpoints"
  referenced_security_group_id = aws_security_group.fe.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_be" {
  security_group_id            = aws_security_group.vpce.id
  description                  = "Allow backend access to interface endpoints"
  referenced_security_group_id = aws_security_group.be.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_bastion" {
  security_group_id            = aws_security_group.vpce.id
  description                  = "Allow bastion access to interface endpoints"
  referenced_security_group_id = aws_security_group.bastion.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_migration" {
  security_group_id            = aws_security_group.vpce.id
  description                  = "Allow migration tasks access to interface endpoints"
  referenced_security_group_id = aws_security_group.migration.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "vpce_https_outbound" {
  security_group_id = aws_security_group.vpce.id
  description       = "Allow HTTPS outbound from interface endpoints"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.https
  to_port           = var.ports.https
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "bastion_to_rds" {
  security_group_id            = aws_security_group.bastion.id
  description                  = "Connect bastion to RDS"
  referenced_security_group_id = aws_security_group.rds.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "bastion_to_vpce" {
  security_group_id            = aws_security_group.bastion.id
  description                  = "Reach VPC interface endpoints"
  referenced_security_group_id = aws_security_group.vpce.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "bastion_to_internet_https" {
  security_group_id = aws_security_group.bastion.id
  description       = "HTTPS via NAT fallback"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.https
  to_port           = var.ports.https
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "migration_to_rds" {
  security_group_id            = aws_security_group.migration.id
  description                  = "Connect migration task to RDS"
  referenced_security_group_id = aws_security_group.rds.id
  from_port                    = var.ports.db
  to_port                      = var.ports.db
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "migration_to_vpce" {
  security_group_id            = aws_security_group.migration.id
  description                  = "Reach VPC interface endpoints"
  referenced_security_group_id = aws_security_group.vpce.id
  from_port                    = var.ports.https
  to_port                      = var.ports.https
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "migration_to_internet_https" {
  security_group_id = aws_security_group.migration.id
  description       = "HTTPS via NAT fallback"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.ports.https
  to_port           = var.ports.https
  ip_protocol       = "tcp"
}
