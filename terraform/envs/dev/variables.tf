variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "region" {
  type = string
}

variable "azs" {
  type = list(string)

  validation {
    condition     = length(var.azs) == 2
    error_message = "The dev environment expects exactly two availability zones."
  }
}

variable "vpc_cidr" {
  type = string
}

variable "subnet_cidrs" {
  type = object({
    public = object({
      a = string
      b = string
    })
    private_app = object({
      a = string
      b = string
    })
    private_db = object({
      a = string
      b = string
    })
  })
}

variable "ports" {
  type = object({
    ealb_http = number
    fe_app    = number
    ialb_http = number
    be_app    = number
    db        = number
    https     = number
  })
}

variable "fe_image_tag" {
  type = string
}

variable "be_image_tag" {
  type = string
}

variable "ecs" {
  type = object({
    fe = object({
      cpu           = number
      memory        = number
      desired_count = number
      health_path   = string
    })
    be = object({
      cpu           = number
      memory        = number
      desired_count = number
      health_path   = string
    })
  })
}

variable "rds" {
  type = object({
    engine              = string
    engine_version      = string
    instance_class      = string
    allocated_storage   = number
    db_name             = string
    username            = string
    port                = number
    multi_az            = bool
    backup_retention    = number
    deletion_protection = bool
    skip_final_snapshot = bool
  })
}

variable "app_user" {
  type = object({
    username      = string
    rotation_days = number
  })

  validation {
    condition     = can(regex("^[0-9A-Za-z_]+$", var.app_user.username))
    error_message = "The app user name may contain only letters, numbers, and underscores."
  }
}

variable "bastion" {
  type = object({
    enabled       = bool
    instance_type = string
  })
}

variable "need_ecs_exec" {
  type = bool
}

variable "log_retention_days" {
  type = number
}

/*
variable "migration_image" {
  type    = string
  default = "flyway/flyway:10-alpine"
}

variable "migration_cpu" {
  type    = number
  default = 256
}

variable "migration_memory" {
  type    = number
  default = 512
}
*/

variable "tags" {
  type = map(string)
}
