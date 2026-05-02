variable "stack_name" {
  type = string
}

variable "secret_name" {
  type = string
}

variable "description" {
  type = string
}

variable "db_name" {
  type = string
}

variable "db_instance_identifier" {
  type = string
}

variable "app_username" {
  type = string
}

variable "password_length" {
  type    = number
  default = 32
}

variable "exclude_characters" {
  type = string
}

variable "host" {
  type = string
}

variable "port" {
  type = number
}
