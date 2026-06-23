variable "aws_region" {
  type = string
}

variable "glue_job_count" {
  type = number
}

variable "glue_scripts_bucket_base_name" {
  type = string
}

variable "data_bucket_base_name" {
  type = string
}

variable "glue_job_base_name" {
  type = string
}

variable "glue_role_base_name" {
  type = string
}

variable "rds_identifier_base_name" {
  type = string
}

variable "rds_subnet_group_base_name" {
  type = string
}

variable "rds_parameter_group_base_name" {
  type = string
}

variable "rds_sg_base_name" {
  type = string
}

variable "rds_family" {
  type = string
}

variable "rds_allocated_storage" {
  type = number
}

variable "rds_engine_version" {
  type = string
}

variable "rds_instance_class" {
  type = string
}

variable "rds_db_name" {
  type = string
}

variable "rds_username" {
  type = string
}

variable "rds_password" {
  type      = string
  sensitive = true
}

variable "rds_port" {
  type = number
}
