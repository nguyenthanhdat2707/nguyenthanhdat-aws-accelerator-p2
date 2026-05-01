output "fe_repository_url" {
  value = aws_ecr_repository.fe.repository_url
}

output "be_repository_url" {
  value = aws_ecr_repository.be.repository_url
}

output "fe_repository_arn" {
  value = aws_ecr_repository.fe.arn
}

output "be_repository_arn" {
  value = aws_ecr_repository.be.arn
}
