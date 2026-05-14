variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "region" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "cluster_id" {
  type = string
}

variable "cluster_arn" {
  type = string
}

variable "fe_service_name" {
  type = string
}

variable "be_service_name" {
  type = string
}

variable "fe_task_family" {
  type = string
}

variable "be_task_family" {
  type = string
}

variable "private_app_subnet_ids" {
  type = list(string)
}

variable "fe_sg_id" {
  type = string
}

variable "be_sg_id" {
  type = string
}

variable "fe_target_group_arn" {
  type = string
}

variable "be_target_group_arn" {
  type = string
}

variable "internal_alb_dns_name" {
  type = string
}

variable "execution_role_arn" {
  type = string
}

variable "task_role_arn" {
  type = string
}

variable "app_secret_arn" {
  type = string
}

variable "need_ecs_exec" {
  type = bool
}

variable "log_retention_days" {
  type = number
}

variable "fe_repository_url" {
  type = string
}

variable "be_repository_url" {
  type = string
}

variable "fe_image_tag" {
  type = string
}

variable "be_image_tag" {
  type = string
}

variable "upload_bucket_name" {
  type = string
}

variable "s3_prefix_books" {
  type    = string
  default = "books"
}

variable "s3_prefix_authors" {
  type    = string
  default = "authors"
}

variable "s3_presign_expires_seconds" {
  type    = number
  default = 900
}

variable "fe_port" {
  type = number
}

variable "be_port" {
  type = number
}

variable "fe_config" {
  type = object({
    cpu           = number
    memory        = number
    desired_count = number
    health_path   = string
  })
}

variable "be_config" {
  type = object({
    cpu           = number
    memory        = number
    desired_count = number
    health_path   = string
  })
}

variable "tags" {
  type = map(string)
}
