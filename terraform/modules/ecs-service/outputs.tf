output "cluster_name" {
  value = var.cluster_name
}

output "cluster_arn" {
  value = var.cluster_arn
}

output "fe_service_name" {
  value = aws_ecs_service.fe.name
}

output "be_service_name" {
  value = aws_ecs_service.be.name
}

output "fe_task_definition_arn" {
  value = aws_ecs_task_definition.fe.arn
}

output "be_task_definition_arn" {
  value = aws_ecs_task_definition.be.arn
}

output "fe_task_family" {
  value = aws_ecs_task_definition.fe.family
}

output "be_task_family" {
  value = aws_ecs_task_definition.be.family
}
