locals {
  fe_repo_name = "${var.project}-${var.environment}-fe"
  be_repo_name = "${var.project}-${var.environment}-be"

  lifecycle_policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep the 10 most recent tagged images"
        selection = {
          tagStatus      = "tagged"
          tagPatternList = ["*"]
          countType      = "imageCountMoreThan"
          countNumber    = 10
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Expire untagged images after 3 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 3
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

resource "aws_ecr_repository" "fe" {
  name                 = local.fe_repo_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.tags, {
    Name = local.fe_repo_name
  })
}

resource "aws_ecr_repository" "be" {
  name                 = local.be_repo_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.tags, {
    Name = local.be_repo_name
  })
}

resource "aws_ecr_lifecycle_policy" "fe" {
  repository = aws_ecr_repository.fe.name
  policy     = local.lifecycle_policy
}

resource "aws_ecr_lifecycle_policy" "be" {
  repository = aws_ecr_repository.be.name
  policy     = local.lifecycle_policy
}
