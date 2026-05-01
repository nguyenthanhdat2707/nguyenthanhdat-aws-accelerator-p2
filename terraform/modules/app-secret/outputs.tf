output "secret_arn" {
  value = aws_cloudformation_stack.this.outputs["AppSecretArn"]
}

output "secret_name" {
  value = aws_cloudformation_stack.this.outputs["AppSecretName"]
}
