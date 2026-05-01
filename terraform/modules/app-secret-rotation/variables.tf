variable "stack_name" {
  type = string
}

variable "secret_arn" {
  type = string
}

variable "rotation_lambda_name" {
  type = string
}

variable "rotation_days" {
  type = number
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "exclude_characters" {
  type = string
}
