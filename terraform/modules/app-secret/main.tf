resource "aws_cloudformation_stack" "this" {
  name = var.stack_name

  template_body = jsonencode({
    AWSTemplateFormatVersion = "2010-09-09"
    Resources = {
      AppSecret = {
        Type = "AWS::SecretsManager::Secret"
        Properties = {
          Name        = var.secret_name
          Description = var.description
          GenerateSecretString = {
            SecretStringTemplate = jsonencode({
              username = var.app_username
              engine   = "mysql"
              dbname   = var.db_name
              host     = var.host
              port     = var.port
            })
            GenerateStringKey = "password"
            PasswordLength    = var.password_length
            ExcludeCharacters = var.exclude_characters
          }
        }
      }
      AppSecretAttachment = {
        Type = "AWS::SecretsManager::SecretTargetAttachment"
        Properties = {
          SecretId   = { Ref = "AppSecret" }
          TargetId   = var.db_instance_identifier
          TargetType = "AWS::RDS::DBInstance"
        }
      }
    }
    Outputs = {
      AppSecretArn = {
        Value = { Ref = "AppSecret" }
      }
      AppSecretName = {
        Value = var.secret_name
      }
    }
  })
}
