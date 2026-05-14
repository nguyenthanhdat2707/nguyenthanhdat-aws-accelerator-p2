terraform {
  backend "s3" {
    bucket  = "tdat-be-terraform-bookproject"
    key     = "xbrain/dev/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
    # Lưu ý: Do không dùng DynamoDB nên sẽ không có tính năng Locking
  }
}