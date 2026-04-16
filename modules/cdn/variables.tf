variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment"
  type        = string
}

variable "alb_dns_name" {
  description = "ALB DNS name as CloudFront origin"
  type        = string
}
