locals {
  name_prefix    = "${var.project}-${var.environment}"
  log_group_name = "/aws/ecs/${local.name_prefix}/migration"
  container_name = "migration"
  flyway_secret_envs = {
    FLYWAY_USER     = "username"
    FLYWAY_PASSWORD = "password"
  }
}

resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-migration-log-group"
  })
}

resource "aws_ecs_task_definition" "this" {
  family                   = var.migration_task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.migration_cpu)
  memory                   = tostring(var.migration_memory)
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = local.container_name
      image     = var.migration_image
      essential = true
      command   = ["migrate"]
      environment = [
        {
          name  = "FLYWAY_URL"
          value = "jdbc:mysql://${var.db_endpoint}:${var.db_port}/${var.db_name}"
        },
        {
          name  = "FLYWAY_LOCATIONS"
          value = "filesystem:/flyway/sql"
        },
        {
          name  = "FLYWAY_CONNECT_RETRIES"
          value = "60"
        }
      ]
      secrets = [
        for env_name, secret_key in local.flyway_secret_envs : {
          name      = env_name
          valueFrom = "${var.master_secret_arn}:${secret_key}::"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.this.name
          awslogs-region        = var.region
          awslogs-stream-prefix = local.container_name
        }
      }
    }
  ])

  tags = merge(var.tags, {
    Name = var.migration_task_family
  })
}
