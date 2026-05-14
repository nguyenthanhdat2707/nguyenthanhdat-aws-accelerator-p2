variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "execution_secret_arns" {
  type = list(string)
}

variable "fe_repo_arn" {
  type = string
}

variable "be_repo_arn" {
  type = string
}

variable "upload_bucket_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}
