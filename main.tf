terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.5.0"
}

provider "aws" {
  region = var.aws_region
  alias  = "primary"
}

# CloudFront and WAF must be provisioned in us-east-1
provider "aws" {
  region = "us-east-1"
  alias  = "us_east_1"
}

module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  environment          = var.environment
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  data_subnet_cidrs    = var.data_subnet_cidrs
}

module "security_groups" {
  source = "./modules/security_groups"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
}

module "messaging" {
  source = "./modules/messaging"

  project_name = var.project_name
  environment  = var.environment
}

module "rds" {
  source = "./modules/rds"

  project_name       = var.project_name
  environment        = var.environment
  data_subnet_ids    = module.vpc.data_subnet_ids
  rds_sg_id          = module.security_groups.rds_sg_id
  availability_zones = var.availability_zones
  database_name      = var.database_name
  database_username  = var.database_username
  database_password  = var.database_password
}

module "elasticache" {
  source = "./modules/elasticache"

  project_name      = var.project_name
  environment       = var.environment
  data_subnet_ids   = module.vpc.data_subnet_ids
  elasticache_sg_id = module.security_groups.elasticache_sg_id
}

module "ecs" {
  source = "./modules/ecs"

  project_name       = var.project_name
  environment        = var.environment
  aws_region         = var.aws_region
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids
  alb_sg_id          = module.security_groups.alb_sg_id
  ecs_sg_id          = module.security_groups.ecs_sg_id
  db_endpoint        = module.rds.cluster_endpoint
  redis_endpoint     = module.elasticache.redis_endpoint
  sns_topic_arn      = module.messaging.order_events_topic_arn
  services           = var.services
}

module "autoscaling" {
  source = "./modules/autoscaling"

  project_name = var.project_name
  environment  = var.environment
  ecs_services = var.services
  cluster_name = module.ecs.cluster_name
}

module "cdn" {
  source = "./modules/cdn"

  project_name    = var.project_name
  environment     = var.environment
  alb_dns_name    = module.ecs.alb_dns_name
}
