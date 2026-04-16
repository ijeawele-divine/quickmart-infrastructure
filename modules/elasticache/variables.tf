variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment"
  type        = string
}

variable "data_subnet_ids" {
  description = "Data subnet IDs"
  type        = list(string)
}

variable "elasticache_sg_id" {
  description = "ElastiCache security group ID"
  type        = string
}

variable "node_type" {
  description = "ElastiCache node type"
  type        = string
  default     = "cache.r6g.large"
}
