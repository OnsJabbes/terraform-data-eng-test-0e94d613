output "random_suffix" {
  value = random_string.suffix.result
}

output "aws_region" {
  value = data.aws_region.current.name
}

output "default_vpc_id" {
  value = data.aws_vpc.default.id
}

output "default_subnet_ids" {
  value = data.aws_subnets.default.ids
}

output "glue_scripts_bucket_name" {
  value = aws_s3_bucket.glue_scripts.id
}

output "glue_scripts_bucket_arn" {
  value = aws_s3_bucket.glue_scripts.arn
}

output "glue_scripts_bucket_region" {
  value = data.aws_region.current.name
}

output "glue_scripts_bucket_regional_domain_name" {
  value = aws_s3_bucket.glue_scripts.bucket_regional_domain_name
}

output "data_bucket_name" {
  value = aws_s3_bucket.data.id
}

output "data_bucket_arn" {
  value = aws_s3_bucket.data.arn
}

output "data_bucket_region" {
  value = data.aws_region.current.name
}

output "data_bucket_regional_domain_name" {
  value = aws_s3_bucket.data.bucket_regional_domain_name
}

output "glue_test_script_s3_uri" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script[0].key}"
}

output "glue_job_names" {
  value = [for j in aws_glue_job.etl : j.name]
}

output "glue_job_arns" {
  value = [for j in aws_glue_job.etl : j.arn]
}

output "rds_address" {
  value = aws_db_instance.postgres.address
}

output "rds_db_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_password" {
  value     = aws_db_instance.postgres.password
  sensitive = true
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "rds_port" {
  value = aws_db_instance.postgres.port
}

output "rds_arn" {
  value = aws_db_instance.postgres.arn
}

output "rds_instance_id" {
  value = aws_db_instance.postgres.id
}

output "glue_role_arn" {
  value = aws_iam_role.glue.arn
}
