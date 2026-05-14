data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  name_prefix                   = "${var.project}-${var.environment}"
  ecs_task_execution_role_name  = "${local.name_prefix}-ecs-task-execution-role"
  ecs_task_role_name            = "${local.name_prefix}-ecs-task-role"
  bastion_ssm_role_name         = "${local.name_prefix}-bastion-ssm-role"
  bastion_instance_profile_name = "${local.name_prefix}-bastion-instance-profile"
  gitlab_ci_user_name           = "${local.name_prefix}-gitlab-ci"
}

data "aws_iam_policy_document" "ecs_tasks_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "ecs_task_execution_secret_access" {
  statement {
    sid       = "ReadDatabaseSecret"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = var.execution_secret_arns
  }
}

data "aws_iam_policy_document" "ecs_task_runtime_policy" {
  statement {
    sid = "ManageUploadedImages"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:DeleteObject"
    ]
    resources = ["${var.upload_bucket_arn}/*"]
  }

  statement {
    sid = "EnableEcsExecChannels"
    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel"
    ]
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "gitlab_ci_policy" {
  statement {
    sid     = "EcrAuth"
    actions = ["ecr:GetAuthorizationToken"]
    resources = [
      "*"
    ]
  }

  statement {
    sid = "EcrPushPull"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:CompleteLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:DescribeImages",
      "ecr:BatchGetImage"
    ]
    resources = [
      var.fe_repo_arn,
      var.be_repo_arn
    ]
  }

  statement {
    sid = "EcsDeploy"
    actions = [
      "ecs:DescribeServices",
      "ecs:DescribeTaskDefinition",
      "ecs:RegisterTaskDefinition",
      "ecs:UpdateService",
      "ecs:RunTask",
      "ecs:DescribeTasks"
    ]
    resources = ["*"]
  }

  statement {
    sid = "PassTaskRoles"
    actions = [
      "iam:PassRole"
    ]
    resources = [
      aws_iam_role.ecs_task_execution.arn,
      aws_iam_role.ecs_task.arn
    ]
  }

  statement {
    sid = "ReadCloudWatchLogs"
    actions = [
      "logs:GetLogEvents",
      "logs:DescribeLogStreams",
      "logs:DescribeLogGroups"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role" "ecs_task_execution" {
  name               = local.ecs_task_execution_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = merge(var.tags, {
    Name = local.ecs_task_execution_role_name
  })
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution_managed" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "ecs_task_execution_secret_access" {
  name   = "${local.name_prefix}-ecs-task-execution-secret-access"
  role   = aws_iam_role.ecs_task_execution.id
  policy = data.aws_iam_policy_document.ecs_task_execution_secret_access.json
}

resource "aws_iam_role" "ecs_task" {
  name               = local.ecs_task_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = merge(var.tags, {
    Name = local.ecs_task_role_name
  })
}

resource "aws_iam_role_policy" "ecs_task_runtime" {
  name   = "${local.name_prefix}-ecs-task-runtime"
  role   = aws_iam_role.ecs_task.id
  policy = data.aws_iam_policy_document.ecs_task_runtime_policy.json
}

resource "aws_iam_role" "bastion_ssm" {
  name               = local.bastion_ssm_role_name
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = merge(var.tags, {
    Name = local.bastion_ssm_role_name
  })
}

resource "aws_iam_role_policy_attachment" "bastion_ssm_managed" {
  role       = aws_iam_role.bastion_ssm.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "bastion" {
  name = local.bastion_instance_profile_name
  role = aws_iam_role.bastion_ssm.name

  tags = merge(var.tags, {
    Name = local.bastion_instance_profile_name
  })
}

resource "aws_iam_user" "gitlab_ci" {
  name = local.gitlab_ci_user_name

  tags = merge(var.tags, {
    Name = local.gitlab_ci_user_name
  })
}

resource "aws_iam_user_policy" "gitlab_ci" {
  name   = "${local.name_prefix}-gitlab-ci-deploy"
  user   = aws_iam_user.gitlab_ci.name
  policy = data.aws_iam_policy_document.gitlab_ci_policy.json
}
