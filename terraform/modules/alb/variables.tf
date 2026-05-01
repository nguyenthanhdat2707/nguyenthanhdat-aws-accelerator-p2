variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_app_subnet_ids" {
  type = list(string)
}

variable "ealb_sg_id" {
  type = string
}

variable "ialb_sg_id" {
  type = string
}

variable "ealb_listener_port" {
  type = number
}

variable "ialb_listener_port" {
  type = number
}

variable "fe_port" {
  type = number
}

variable "be_port" {
  type = number
}

variable "fe_health_path" {
  type = string
}

variable "be_health_path" {
  type = string
}

variable "tags" {
  type = map(string)
}
