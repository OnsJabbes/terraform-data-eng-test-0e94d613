
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-data-eng-test-04jx2hnd"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-data-eng-test-04jx2hnd"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.5"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_subnet" "default" {
  for_each = toset(data.aws_subnets.default.ids)
  id       = each.value
}

locals {
  random_suffix      = random_string.suffix.result
  default_subnet_ids = length(data.aws_subnets.default.ids) >= 2 ? slice(data.aws_subnets.default.ids, 0, 2) : data.aws_subnets.default.ids
  glue_job_names     = [for i in range(var.glue_job_count) : "${var.glue_job_base_name}-${i + 1}-${local.random_suffix}"]
  glue_script_keys   = [for i in range(var.glue_job_count) : "scripts/glue_job_${i + 1}.py"]
  glue_script_contents = [
    "import sys\nprint('Hello from TEST Glue job 1')\n",
    "import sys\nprint('Hello from TEST Glue job 2')\n"
  ]
}

resource "random_string" "suffix" {
  length  = 18
  special = false
  upper   = false
}

resource "aws_s3_bucket" "glue_scripts" {
  bucket        = "${var.glue_scripts_bucket_base_name}-${local.random_suffix}"
  force_destroy = true
}

resource "aws_s3_bucket" "data" {
  bucket        = "${var.data_bucket_base_name}-${local.random_suffix}"
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "glue_scripts" {
  bucket = aws_s3_bucket.glue_scripts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "data" {
  bucket = aws_s3_bucket.data.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "glue_scripts" {
  bucket = aws_s3_bucket.glue_scripts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "glue_scripts" {
  bucket                  = aws_s3_bucket.glue_scripts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket                  = aws_s3_bucket.data.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "glue_test_script" {
  count        = var.glue_job_count
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = local.glue_script_keys[count.index]
  content_type = "text/x-python"
  content      = local.glue_script_contents[count.index]
}

resource "aws_db_subnet_group" "rds" {
  name       = "${var.rds_subnet_group_base_name}-${local.random_suffix}"
  subnet_ids = local.default_subnet_ids
}

resource "aws_db_parameter_group" "rds_pg" {
  name   = "${var.rds_parameter_group_base_name}-${local.random_suffix}"
  family = var.rds_family

  parameter {
    name         = "rds.force_ssl"
    value        = "0"
    apply_method = "immediate"
  }
}

resource "aws_security_group" "rds" {
  name        = "${var.rds_sg_base_name}-${local.random_suffix}"
  description = "RDS PostgreSQL security group"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = var.rds_port
    to_port     = var.rds_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_role" "glue" {
  name = "${var.glue_role_base_name}-${local.random_suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "glue.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_db_instance" "postgres" {
  identifier                 = "${var.rds_identifier_base_name}-${local.random_suffix}"
  allocated_storage          = var.rds_allocated_storage
  engine                     = "postgres"
  engine_version             = var.rds_engine_version
  instance_class             = var.rds_instance_class
  db_name                    = var.rds_db_name
  username                   = var.rds_username
  password                   = var.rds_password
  port                       = var.rds_port
  publicly_accessible        = true
  multi_az                   = false
  skip_final_snapshot        = true
  deletion_protection        = false
  storage_encrypted          = true
  backup_retention_period    = 7
  vpc_security_group_ids     = [aws_security_group.rds.id]
  db_subnet_group_name       = aws_db_subnet_group.rds.name
  parameter_group_name       = aws_db_parameter_group.rds_pg.name
  auto_minor_version_upgrade = true
  apply_immediately          = true
  copy_tags_to_snapshot      = true
}

resource "aws_glue_job" "etl" {
  count        = var.glue_job_count
  name         = local.glue_job_names[count.index]
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script[count.index].key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"                   = ""
    "--TempDir"                          = "s3://${aws_s3_bucket.data.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.data.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.data.bucket
    "--RDS_HOST"                         = aws_db_instance.postgres.address
    "--RDS_PORT"                         = tostring(aws_db_instance.postgres.port)
    "--RDS_DB_NAME"                      = aws_db_instance.postgres.db_name
    "--RDS_USER"                         = aws_db_instance.postgres.username
    "--RDS_PASSWORD"                     = aws_db_instance.postgres.password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_test_script,
    aws_db_instance.postgres
  ]
}
