locals {
  name_prefix    = "${var.project}-${var.environment}"
  log_group_name = "/aws/ecs/${local.name_prefix}/bootstrap"
  container_name = "bootstrap"
  command = join("\n", [
    "set -euo pipefail",
    "",
    "mysql \\",
    "  --protocol=TCP \\",
    "  --host=\"$${APP_DB_HOST}\" \\",
    "  --port=\"$${APP_DB_PORT}\" \\",
    "  --user=\"$${MASTER_DB_USERNAME}\" \\",
    "  --password=\"$${MASTER_DB_PASSWORD}\" <<SQL",
    "CREATE DATABASE IF NOT EXISTS \\`$${APP_DB_NAME}\\`;",
    "CREATE USER IF NOT EXISTS '$${APP_DB_USERNAME}'@'%' IDENTIFIED BY '$${APP_DB_PASSWORD}';",
    "ALTER USER '$${APP_DB_USERNAME}'@'%' IDENTIFIED BY '$${APP_DB_PASSWORD}';",
    "GRANT ALL PRIVILEGES ON \\`$${APP_DB_NAME}\\`.* TO '$${APP_DB_USERNAME}'@'%';",
    "FLUSH PRIVILEGES;",
    "SQL",
  ])
}

resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = "${local.name_prefix}-bootstrap-log-group"
  })
}

resource "aws_ecs_task_definition" "this" {
  family                   = var.task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.bootstrap_cpu)
  memory                   = tostring(var.bootstrap_memory)
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name       = local.container_name
      image      = var.bootstrap_image
      essential  = true
      entryPoint = ["sh", "-lc"]
      command    = [local.command]
      secrets = [
        {
          name      = "APP_DB_HOST"
          valueFrom = "${var.app_secret_arn}:host::"
        },
        {
          name      = "APP_DB_PORT"
          valueFrom = "${var.app_secret_arn}:port::"
        },
        {
          name      = "APP_DB_NAME"
          valueFrom = "${var.app_secret_arn}:dbname::"
        },
        {
          name      = "APP_DB_USERNAME"
          valueFrom = "${var.app_secret_arn}:username::"
        },
        {
          name      = "APP_DB_PASSWORD"
          valueFrom = "${var.app_secret_arn}:password::"
        },
        {
          name      = "MASTER_DB_USERNAME"
          valueFrom = "${var.master_secret_arn}:username::"
        },
        {
          name      = "MASTER_DB_PASSWORD"
          valueFrom = "${var.master_secret_arn}:password::"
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
    Name = var.task_family
  })
}
