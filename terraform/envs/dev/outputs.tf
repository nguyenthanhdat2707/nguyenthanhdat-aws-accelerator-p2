output "ealb_dns_name" {
  value = module.alb.ealb_dns_name
}

output "ialb_dns_name" {
  value = module.alb.ialb_dns_name
}

output "fe_repository_url" {
  value = module.ecr.fe_repository_url
}

output "be_repository_url" {
  value = module.ecr.be_repository_url
}

output "ecs_cluster_name" {
  value = module.ecs.cluster_name
}

output "ecs_fe_service_name" {
  value = module.ecs.fe_service_name
}

output "ecs_be_service_name" {
  value = module.ecs.be_service_name
}

output "rds_endpoint" {
  value = module.rds.endpoint
}

output "rds_port" {
  value = module.rds.port
}

output "db_name" {
  value = module.rds.db_name
}

output "master_db_secret_arn" {
  value = module.rds.master_user_secret_arn
}

output "app_db_secret_arn" {
  value = module.app_secret.secret_arn
}

output "app_db_secret_name" {
  value = module.app_secret.secret_name
}

output "db_secret_arn" {
  value = module.app_secret.secret_arn
}

output "uploads_bucket_name" {
  value = module.s3.bucket_name
}

output "uploads_bucket_arn" {
  value = module.s3.bucket_arn
}

output "bastion_instance_id" {
  value = try(module.bastion[0].instance_id, null)
}

output "bastion_private_ip" {
  value = try(module.bastion[0].private_ip, null)
}

output "private_app_subnet_ids" {
  value = module.network.private_app_subnet_ids
}

output "bootstrap_task_definition_family" {
  value = module.bootstrap_task.task_definition_family
}

output "migration_task_definition_family" {
  value = module.migration_task.task_definition_family
}

output "gitlab_ci_user_name" {
  value = module.iam.gitlab_ci_user_name
}

output "gitlab_ci_user_arn" {
  value = module.iam.gitlab_ci_user_arn
}

output "gitlab_ci_variables" {
  value = {
    AWS_DEFAULT_REGION               = var.region
    ECR_FE_REPO                      = module.ecr.fe_repository_url
    ECR_BE_REPO                      = module.ecr.be_repository_url
    ECS_CLUSTER_NAME                 = module.ecs.cluster_name
    ECS_FE_SERVICE_NAME              = module.ecs.fe_service_name
    ECS_BE_SERVICE_NAME              = module.ecs.be_service_name
    ECS_FE_TASK_DEFINITION_ARN       = module.ecs.fe_task_definition_arn
    ECS_BE_TASK_DEFINITION_ARN       = module.ecs.be_task_definition_arn
    MIGRATION_TASK_DEFINITION_FAMILY = module.migration_task.task_definition_family
    MIGRATION_SG_ID                  = module.security.migration_sg_id
    PRIVATE_APP_SUBNET_IDS           = join(",", module.network.private_app_subnet_ids)
  }
}
