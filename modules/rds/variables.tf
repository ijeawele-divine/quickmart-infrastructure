variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment"
  type        = string
}

variable "data_subnet_ids" {
  description = "Subnet IDs for RDS"
  type        = list(string)
}

variable "rds_sg_id" {
  description = "Security group ID for RDS"
  type        = string
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
}

variable "database_name" {
  description = "Database name"
  type        = string
}

variable "database_username" {
  description = "Master username"
  type        = string
  sensitive   = true
}

variable "database_password" {
  description = "Master password"
  type        = string
  sensitive   = true
}
