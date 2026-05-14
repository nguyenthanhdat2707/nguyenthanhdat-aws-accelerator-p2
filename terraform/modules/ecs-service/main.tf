locals {
  name_prefix  = "${var.project}-${var.environment}"
  fe_log_group = "/aws/ecs/${local.name_prefix}/fe"
  be_log_group = "/aws/ecs/${local.name_prefix}/be"
  fe_image_uri = "${var.fe_repository_url}:${var.fe_image_tag}"
  be_image_uri = "${var.be_repository_url}:${var.be_image_tag}"
  fe_container = "fe"
  be_container = "be"
  db_secret_env = {
    DB_HOST     = "host"
    DB_PORT     = "port"
    DB_NAME     = "dbname"
    DB_USER     = "username"
    DB_PASSWORD = "password"
  }
}

resource "aws_cloudwatch_log_group" "fe" {
  name              = local.fe_log_group
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-fe-log-group"
  })
}

resource "aws_cloudwatch_log_group" "be" {
  name              = local.be_log_group
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-be-log-group"
  })
}

resource "aws_ecs_task_definition" "fe" {
  family                   = var.fe_task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.fe_config.cpu)
  memory                   = tostring(var.fe_config.memory)
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = local.fe_container
      image     = local.fe_image_uri
      essential = true
      portMappings = [
        {
          containerPort = var.fe_port
          hostPort      = var.fe_port
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "NGINX_API_UPSTREAM"
          value = "http://${var.internal_alb_dns_name}"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.fe.name
          awslogs-region        = var.region
          awslogs-stream-prefix = local.fe_container
        }
      }
    }
  ])

  tags = merge(var.tags, {
    Name = var.fe_task_family
  })
}

resource "aws_ecs_task_definition" "be" {
  family                   = var.be_task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.be_config.cpu)
  memory                   = tostring(var.be_config.memory)
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = local.be_container
      image     = local.be_image_uri
      essential = true
      portMappings = [
        {
          containerPort = var.be_port
          hostPort      = var.be_port
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "PORT"
          value = tostring(var.be_port)
        },
        {
          name  = "AWS_REGION"
          value = var.region
        },
        {
          name  = "S3_BUCKET"
          value = var.upload_bucket_name
        },
        {
          name  = "S3_PREFIX_BOOKS"
          value = var.s3_prefix_books
        },
        {
          name  = "S3_PREFIX_AUTHORS"
          value = var.s3_prefix_authors
        },
        {
          name  = "S3_PRESIGN_EXPIRES_SECONDS"
          value = tostring(var.s3_presign_expires_seconds)
        }
      ]
      secrets = [
        for env_name, secret_key in local.db_secret_env : {
          name      = env_name
          valueFrom = "${var.app_secret_arn}:${secret_key}::"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.be.name
          awslogs-region        = var.region
          awslogs-stream-prefix = local.be_container
        }
      }
    }
  ])

  tags = merge(var.tags, {
    Name = var.be_task_family
  })
}

resource "aws_ecs_service" "fe" {
  name                              = var.fe_service_name
  cluster                           = var.cluster_id
  task_definition                   = aws_ecs_task_definition.fe.arn
  desired_count                     = var.fe_config.desired_count
  launch_type                       = "FARGATE"
  health_check_grace_period_seconds = 60
  enable_execute_command            = var.need_ecs_exec
  enable_ecs_managed_tags           = true
  propagate_tags                    = "SERVICE"

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.private_app_subnet_ids
    security_groups  = [var.fe_sg_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.fe_target_group_arn
    container_name   = local.fe_container
    container_port   = var.fe_port
  }

  lifecycle {
    ignore_changes = [task_definition]
  }

  tags = merge(var.tags, {
    Name = var.fe_service_name
  })
}

resource "aws_ecs_service" "be" {
  name                              = var.be_service_name
  cluster                           = var.cluster_id
  task_definition                   = aws_ecs_task_definition.be.arn
  desired_count                     = var.be_config.desired_count
  launch_type                       = "FARGATE"
  health_check_grace_period_seconds = 60
  enable_execute_command            = var.need_ecs_exec
  enable_ecs_managed_tags           = true
  propagate_tags                    = "SERVICE"

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.private_app_subnet_ids
    security_groups  = [var.be_sg_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.be_target_group_arn
    container_name   = local.be_container
    container_port   = var.be_port
  }

  lifecycle {
    ignore_changes = [task_definition]
  }

  tags = merge(var.tags, {
    Name = var.be_service_name
  })
}
