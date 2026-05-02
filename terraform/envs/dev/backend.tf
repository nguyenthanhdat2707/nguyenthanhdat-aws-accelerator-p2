terraform {
  backend "s3" {
    bucket  = "xbrain-tfstate-728033416182"
    key     = "xbrain/dev/terraform.tfstate"
    region  = "ap-southeast-1"
    encrypt = true
  }
}