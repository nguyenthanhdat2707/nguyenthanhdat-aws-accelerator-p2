variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "region" {
  type = string
}

variable "task_family" {
  type = string
}

variable "bootstrap_image" {
  type = string
}

variable "bootstrap_cpu" {
  type = number
}

variable "bootstrap_memory" {
  type = number
}

variable "app_secret_arn" {
  type = string
}

variable "master_secret_arn" {
  type = string
}

variable "execution_role_arn" {
  type = string
}

variable "task_role_arn" {
  type = string
}

variable "log_retention_days" {
  type = number
}

variable "tags" {
  type = map(string)
}
