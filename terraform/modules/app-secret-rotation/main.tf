resource "aws_cloudformation_stack" "this" {
  name         = var.stack_name
  capabilities = ["CAPABILITY_AUTO_EXPAND", "CAPABILITY_IAM"]

  template_body = jsonencode({
    AWSTemplateFormatVersion = "2010-09-09"
    Transform                = "AWS::SecretsManager-2024-09-16"
    Resources = {
      AppSecretRotation = {
        Type = "AWS::SecretsManager::RotationSchedule"
        Properties = {
          SecretId                  = var.secret_arn
          RotateImmediatelyOnUpdate = false
          HostedRotationLambda = {
            RotationLambdaName  = var.rotation_lambda_name
            RotationType        = "MySQLSingleUser"
            ExcludeCharacters   = var.exclude_characters
            VpcSubnetIds        = join(",", var.subnet_ids)
            VpcSecurityGroupIds = join(",", var.security_group_ids)
          }
          RotationRules = {
            AutomaticallyAfterDays = var.rotation_days
          }
        }
      }
    }
    Outputs = {
      RotationLambdaName = {
        Value = var.rotation_lambda_name
      }
    }
  })
}
