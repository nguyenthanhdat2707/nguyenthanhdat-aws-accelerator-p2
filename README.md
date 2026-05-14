# XBrain Journey

Dev-grade AWS Terraform stack and GitLab CI/CD for a frontend and backend running on ECS Fargate.

## What is included

- VPC with 2 AZs, public/private-app/private-db subnets, IGW, per-AZ NAT gateways, and route tables.
- External ALB for FE, internal ALB for BE, ECS cluster, FE/BE services, CloudWatch log groups, ECS Exec support.
- Private RDS MySQL with an AWS-managed master secret, a separate app-user secret in Secrets Manager, VPC endpoints for ECR/Logs/Secrets/SSM, and a private SSM-only bastion.
- Private S3 uploads bucket for book and author images, with public access blocked and server-side encryption enabled.
- One-off ECS bootstrap task that creates or repairs the database app user before services are deployed.
- Flyway migrations packaged as a dedicated container image and executed as a one-off ECS task to create tables and load test data into RDS.
- Secrets Manager single-user rotation for the app-user secret, plus EventBridge-triggered ECS redeploys after rotation succeeds.
- GitLab CI/CD pipeline to validate Terraform, run FE/BE tests, build and push images to ECR, then deploy BE and FE.

## Terraform layout

```text
terraform/
├── envs/dev
└── modules/
    ├── app-secret
    ├── app-secret-rotation
    ├── alb
    ├── bastion
    ├── bootstrap-task
    ├── ecr
    ├── ecs-cluster
    ├── ecs-service
    ├── iam
    ├── migration-task
    ├── network
    ├── rds
    ├── secrets
    ├── security
    ├── s3
    ├── service-redeploy
    └── vpc-endpoints
```

## Apply the infrastructure

```bash
cd terraform/envs/dev
terraform init
terraform plan
terraform apply
```

Notes:

- The RDS master password is managed by AWS Secrets Manager through Amazon RDS, not stored in `terraform.tfvars`.
- `terraform apply` now runs an idempotent ECS bootstrap task to create or repair the app DB user before the FE/BE services are created. The machine running Terraform needs `aws` and `jq` installed and valid AWS credentials.
- The app-user secret uses single-user rotation. On the first apply Terraform only configures the rotation function and runs the `testSecret` step; it does not force an immediate password rotation during provisioning.
- The migration task is active in the current `dev` environment. Terraform provisions the task definition, and CI runs it with the Flyway image after the infrastructure apply finishes.
- ECS services intentionally ignore task definition drift in Terraform. After infra changes that alter task definitions, deploy through the CI deploy jobs or pass the Terraform task definition output as the fourth argument to `scripts/ci/deploy-service.sh` so the new environment variables are included in the registered deployment task definition.

## GitLab CI/CD variables

Required AWS credentials on the self-managed runner:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_DEFAULT_REGION`

The stack creates a dev IAM user for GitLab deploys. Create access keys for that user separately and store them in GitLab CI/CD variables.

Deploy metadata is derived automatically from Terraform outputs after `terraform_apply`, so the pipeline no longer needs manual GitLab variables for ECR repos or ECS names.

Terraform still exposes the values below in case you want to inspect them or run the scripts manually:

- `ECR_FE_REPO`
- `ECR_BE_REPO`
- `ECS_CLUSTER_NAME`
- `ECS_FE_SERVICE_NAME`
- `ECS_BE_SERVICE_NAME`
- `MIGRATION_TASK_DEFINITION_FAMILY`
- `MIGRATION_SG_ID`
- `PRIVATE_APP_SUBNET_IDS`

Populate them directly from Terraform outputs:

```bash
terraform -chdir=terraform/envs/dev output -json gitlab_ci_variables
```

Backend tasks consume the app-user secret via ECS secret injection, EventBridge forces a new backend deployment after each successful secret rotation, and the CI pipeline runs Flyway migrations against RDS before the backend deploy begins.

Cloud database migrations live under `database/flyway/sql`. The legacy `backend/db.sql` file remains for local Docker-based MySQL initialization only.
