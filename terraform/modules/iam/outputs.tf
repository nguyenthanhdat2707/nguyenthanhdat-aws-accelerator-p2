output "ecs_task_execution_role_arn" {
  value = aws_iam_role.ecs_task_execution.arn
}

output "ecs_task_execution_role_name" {
  value = aws_iam_role.ecs_task_execution.name
}

output "ecs_task_role_arn" {
  value = aws_iam_role.ecs_task.arn
}

output "ecs_task_role_name" {
  value = aws_iam_role.ecs_task.name
}

output "bastion_instance_profile_name" {
  value = aws_iam_instance_profile.bastion.name
}

output "bastion_ssm_role_arn" {
  value = aws_iam_role.bastion_ssm.arn
}

output "gitlab_ci_user_name" {
  value = aws_iam_user.gitlab_ci.name
}

output "gitlab_ci_user_arn" {
  value = aws_iam_user.gitlab_ci.arn
}
