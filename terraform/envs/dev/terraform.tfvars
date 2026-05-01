project     = "xbrain"
environment = "dev"
region      = "ap-southeast-1"

azs = [
  "ap-southeast-1a",
  "ap-southeast-1b"
]

vpc_cidr = "10.0.0.0/16"

subnet_cidrs = {
  public = {
    a = "10.0.0.0/24"
    b = "10.0.1.0/24"
  }

  private_app = {
    a = "10.0.10.0/24"
    b = "10.0.11.0/24"
  }

  private_db = {
    a = "10.0.20.0/24"
    b = "10.0.21.0/24"
  }
}

ports = {
  ealb_http = 80
  fe_app    = 80
  ialb_http = 80
  be_app    = 8080
  db        = 3306
  https     = 443
}

fe_image_tag = "latest"
be_image_tag = "latest"

ecs = {
  fe = {
    cpu           = 256
    memory        = 512
    desired_count = 2
    health_path   = "/"
  }

  be = {
    cpu           = 256
    memory        = 512
    desired_count = 2
    health_path   = "/health"
  }
}

rds = {
  engine              = "mysql"
  engine_version      = "8.0"
  instance_class      = "db.t3.micro"
  allocated_storage   = 20
  db_name             = "appdb"
  username            = "db_admin"
  port                = 3306
  multi_az            = false
  backup_retention    = 7
  deletion_protection = false
  skip_final_snapshot = true
}

app_user = {
  username      = "app_user"
  rotation_days = 30
}

bastion = {
  enabled       = true
  instance_type = "t3.micro"
}

need_ecs_exec      = true
log_retention_days = 14

tags = {
  Owner     = "tdat"
  ManagedBy = "terraform"
}
