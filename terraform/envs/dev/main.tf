locals {
  name_prefix                    = "${var.project}-${var.environment}"
  cluster_name                   = "${local.name_prefix}-ecs"
  fe_service_name                = "${local.name_prefix}-fe-svc"
  be_service_name                = "${local.name_prefix}-be-svc"
  fe_task_family                 = "${local.name_prefix}-fe"
  be_task_family                 = "${local.name_prefix}-be"
  migration_task_family          = "${local.name_prefix}-migration"
  bootstrap_task_family          = "${local.name_prefix}-bootstrap"
  app_secret_name                = "${local.name_prefix}/db/app"
  app_secret_stack_name          = "${local.name_prefix}-app-secret"
  app_secret_rotation_stack_name = "${local.name_prefix}-app-secret-rotation"
  app_secret_rotation_lambda     = "${local.name_prefix}-app-secret-rotation"
  password_exclude_characters    = "\"'`\\"
}

check "distinct_db_users" {
  assert {
    condition     = var.rds.username != var.app_user.username
    error_message = "The RDS master username and app user username must be different."
  }
}

module "network" {
  source = "../../modules/network"

  project      = var.project
  environment  = var.environment
  vpc_cidr     = var.vpc_cidr
  azs          = var.azs
  subnet_cidrs = var.subnet_cidrs
  tags         = var.tags
}

module "security" {
  source = "../../modules/security"

  project     = var.project
  environment = var.environment
  vpc_id      = module.network.vpc_id
  ports       = var.ports
  tags        = var.tags
}

module "vpc_endpoints" {
  source = "../../modules/vpc-endpoints"

  region                      = var.region
  vpc_id                      = module.network.vpc_id
  private_app_subnet_ids      = module.network.private_app_subnet_ids
  private_app_route_table_ids = module.network.private_app_route_table_ids
  vpce_sg_id                  = module.security.vpce_sg_id
  tags                        = var.tags
}

module "ecr" {
  source = "../../modules/ecr"

  project     = var.project
  environment = var.environment
  tags        = var.tags
}

module "s3" {
  source = "../../modules/s3"

  project     = var.project
  environment = var.environment
  tags        = var.tags
}

module "rds" {
  source = "../../modules/rds"

  project                     = var.project
  environment                 = var.environment
  private_db_subnet_ids       = module.network.private_db_subnet_ids
  rds_sg_id                   = module.security.rds_sg_id
  engine                      = var.rds.engine
  engine_version              = var.rds.engine_version
  instance_class              = var.rds.instance_class
  allocated_storage           = var.rds.allocated_storage
  db_name                     = var.rds.db_name
  username                    = var.rds.username
  manage_master_user_password = true
  port                        = var.rds.port
  multi_az                    = var.rds.multi_az
  backup_retention            = var.rds.backup_retention
  deletion_protection         = var.rds.deletion_protection
  skip_final_snapshot         = var.rds.skip_final_snapshot
  tags                        = var.tags
}

module "app_secret" {
  source = "../../modules/app-secret"

  stack_name             = local.app_secret_stack_name
  secret_name            = local.app_secret_name
  description            = "Application database credentials for ${local.name_prefix}"
  db_name                = module.rds.db_name
  db_instance_identifier = module.rds.identifier
  app_username           = var.app_user.username
  exclude_characters     = local.password_exclude_characters
  host                   = module.rds.endpoint
  port                   = module.rds.port
}

module "iam" {
  source = "../../modules/iam"

  project      = var.project
  environment  = var.environment
  cluster_name = local.cluster_name
  execution_secret_arns = [
    for arn in [
      module.rds.master_user_secret_arn,
      module.app_secret.secret_arn
    ] : arn if arn != null
  ]
  fe_repo_arn       = module.ecr.fe_repository_arn
  be_repo_arn       = module.ecr.be_repository_arn
  upload_bucket_arn = module.s3.bucket_arn
  tags              = var.tags
}

module "alb" {
  source = "../../modules/alb"

  project                = var.project
  environment            = var.environment
  vpc_id                 = module.network.vpc_id
  public_subnet_ids      = module.network.public_subnet_ids
  private_app_subnet_ids = module.network.private_app_subnet_ids
  ealb_sg_id             = module.security.ealb_sg_id
  ialb_sg_id             = module.security.ialb_sg_id
  ealb_listener_port     = var.ports.ealb_http
  ialb_listener_port     = var.ports.ialb_http
  fe_port                = var.ports.fe_app
  be_port                = var.ports.be_app
  fe_health_path         = var.ecs.fe.health_path
  be_health_path         = var.ecs.be.health_path
  tags                   = var.tags
}

module "ecs_cluster" {
  source = "../../modules/ecs-cluster"

  cluster_name = local.cluster_name
  tags         = var.tags
}

module "ecs" {
  source = "../../modules/ecs-service"

  project                    = var.project
  environment                = var.environment
  region                     = var.region
  cluster_name               = module.ecs_cluster.cluster_name
  cluster_id                 = module.ecs_cluster.cluster_id
  cluster_arn                = module.ecs_cluster.cluster_arn
  fe_service_name            = local.fe_service_name
  be_service_name            = local.be_service_name
  fe_task_family             = local.fe_task_family
  be_task_family             = local.be_task_family
  private_app_subnet_ids     = module.network.private_app_subnet_ids
  fe_sg_id                   = module.security.fe_sg_id
  be_sg_id                   = module.security.be_sg_id
  fe_target_group_arn        = module.alb.fe_target_group_arn
  be_target_group_arn        = module.alb.be_target_group_arn
  internal_alb_dns_name      = module.alb.ialb_dns_name
  execution_role_arn         = module.iam.ecs_task_execution_role_arn
  task_role_arn              = module.iam.ecs_task_role_arn
  app_secret_arn             = module.app_secret.secret_arn
  need_ecs_exec              = var.need_ecs_exec
  log_retention_days         = var.log_retention_days
  fe_repository_url          = module.ecr.fe_repository_url
  be_repository_url          = module.ecr.be_repository_url
  fe_image_tag               = var.fe_image_tag
  be_image_tag               = var.be_image_tag
  upload_bucket_name         = module.s3.bucket_name
  s3_prefix_books            = "books"
  s3_prefix_authors          = "authors"
  s3_presign_expires_seconds = 900
  fe_port                    = var.ports.fe_app
  be_port                    = var.ports.be_app
  fe_config                  = var.ecs.fe
  be_config                  = var.ecs.be
  tags                       = var.tags

  depends_on = [
    module.alb,
    module.app_secret_rotation
  ]
}

module "migration_task" {
  source = "../../modules/migration-task"

  project               = var.project
  environment           = var.environment
  region                = var.region
  migration_task_family = local.migration_task_family
  migration_image       = var.migration_image
  migration_cpu         = var.migration_cpu
  migration_memory      = var.migration_memory
  db_endpoint           = module.rds.endpoint
  db_port               = module.rds.port
  db_name               = module.rds.db_name
  app_secret_arn        = module.app_secret.secret_arn
  execution_role_arn    = module.iam.ecs_task_execution_role_arn
  task_role_arn         = module.iam.ecs_task_role_arn
  log_retention_days    = var.log_retention_days
  tags                  = var.tags
}

module "bootstrap_task" {
  source = "../../modules/bootstrap-task"

  project            = var.project
  environment        = var.environment
  region             = var.region
  task_family        = local.bootstrap_task_family
  bootstrap_image    = "public.ecr.aws/docker/library/mysql:8.4"
  bootstrap_cpu      = 256
  bootstrap_memory   = 512
  app_secret_arn     = module.app_secret.secret_arn
  master_secret_arn  = module.rds.master_user_secret_arn
  execution_role_arn = module.iam.ecs_task_execution_role_arn
  task_role_arn      = module.iam.ecs_task_role_arn
  log_retention_days = var.log_retention_days
  tags               = var.tags
}

resource "terraform_data" "bootstrap_app_user" {
  triggers_replace = {
    db_endpoint        = module.rds.endpoint
    app_secret_arn     = module.app_secret.secret_arn
    master_secret_arn  = module.rds.master_user_secret_arn
    bootstrap_task_ref = module.bootstrap_task.task_definition_arn
  }

  provisioner "local-exec" {
    working_dir = "${path.root}/../../.."
    command     = "bash scripts/ci/run-bootstrap-app-user.sh"
    environment = {
      AWS_DEFAULT_REGION               = var.region
      ECS_CLUSTER_NAME                 = module.ecs_cluster.cluster_name
      BOOTSTRAP_TASK_DEFINITION_FAMILY = module.bootstrap_task.task_definition_family
      BOOTSTRAP_CONTAINER_NAME         = module.bootstrap_task.container_name
      PRIVATE_APP_SUBNET_IDS           = join(",", module.network.private_app_subnet_ids)
      BOOTSTRAP_SG_ID                  = module.security.migration_sg_id
    }
  }

  depends_on = [
    module.app_secret,
    module.bootstrap_task,
    module.ecs_cluster
  ]
}

module "app_secret_rotation" {
  source = "../../modules/app-secret-rotation"

  stack_name           = local.app_secret_rotation_stack_name
  secret_arn           = module.app_secret.secret_arn
  rotation_lambda_name = local.app_secret_rotation_lambda
  rotation_days        = var.app_user.rotation_days
  subnet_ids           = module.network.private_app_subnet_ids
  security_group_ids   = [module.security.migration_sg_id]
  exclude_characters   = local.password_exclude_characters

  depends_on = [terraform_data.bootstrap_app_user]
}

module "service_redeploy" {
  source = "../../modules/service-redeploy"

  project            = var.project
  environment        = var.environment
  region             = var.region
  cluster_name       = module.ecs_cluster.cluster_name
  service_names      = [local.be_service_name]
  target_secret_arn  = module.app_secret.secret_arn
  target_secret_name = module.app_secret.secret_name
  log_retention_days = var.log_retention_days
  tags               = var.tags
}

module "bastion" {
  count  = var.bastion.enabled ? 1 : 0
  source = "../../modules/bastion"

  project               = var.project
  environment           = var.environment
  subnet_id             = module.network.private_app_subnet_id_a
  security_group_ids    = [module.security.bastion_sg_id]
  instance_profile_name = module.iam.bastion_instance_profile_name
  instance_type         = var.bastion.instance_type
  tags                  = var.tags
}
