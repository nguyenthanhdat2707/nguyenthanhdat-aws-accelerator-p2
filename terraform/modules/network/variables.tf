variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "azs" {
  type = list(string)

  validation {
    condition     = length(var.azs) == 2
    error_message = "Exactly two availability zones are required."
  }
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

variable "tags" {
  type = map(string)
}
