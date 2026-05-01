variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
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

variable "tags" {
  type = map(string)
}
