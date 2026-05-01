locals {
  name_prefix = "${var.project}-${var.environment}"
}

resource "aws_lb" "external" {
  name               = "${local.name_prefix}-ealb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.ealb_sg_id]
  subnets            = var.public_subnet_ids

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-ealb"
  })
}

resource "aws_lb_target_group" "fe" {
  name        = "${local.name_prefix}-fe-tg"
  port        = var.fe_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    path                = var.fe_health_path
    port                = "traffic-port"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200-399"
  }

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-fe-tg"
  })
}

resource "aws_lb_listener" "external_http" {
  load_balancer_arn = aws_lb.external.arn
  port              = var.ealb_listener_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.fe.arn
  }
}

resource "aws_lb" "internal" {
  name               = "${local.name_prefix}-ialb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [var.ialb_sg_id]
  subnets            = var.private_app_subnet_ids

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-ialb"
  })
}

resource "aws_lb_target_group" "be" {
  name        = "${local.name_prefix}-be-tg"
  port        = var.be_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    path                = var.be_health_path
    port                = "traffic-port"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200-399"
  }

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-be-tg"
  })
}

resource "aws_lb_listener" "internal_http" {
  load_balancer_arn = aws_lb.internal.arn
  port              = var.ialb_listener_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.be.arn
  }
}
