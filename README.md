# QuickMart E-Commerce Platform - Infrastructure

This repository contains the Terraform configuration that provisions the core AWS infrastructure for the QuickMart e-commerce platform. The architecture is designed to handle 100x traffic spikes during Black Friday while maintaining sub-second page load times for customers across North America, Europe, and Asia.

---

## Architecture Overview

```
Customers (Global)
       |
  CloudFront CDN          <- Edge caches in NA, EU, Asia
  (Static + Catalog)
       |
API Gateway + ALB         [Public Subnets - 3 AZs]
       |
ECS Fargate Cluster       [Private Subnets - 3 AZs]
  - Catalog Service       (Aurora reader, Redis cache)
  - Cart Service          (Redis sessions)
  - Payment Service       (Aurora writer, 3rd party gateways)
  - Order Service         (Aurora writer, SNS publisher)
  - Inventory Service     (Aurora writer, SQS consumer)
  - Reviews Service       (DynamoDB)
  - Recommendations       (DynamoDB, ML workloads)
       |
Aurora Serverless v2      [Data Subnets - 3 AZs]
ElastiCache Redis (x3)
DynamoDB
```

**Key difference from a standard setup:** Aurora Serverless v2 auto-scales from 2 to 64 ACUs automatically. No manual resizing needed for Black Friday. The autoscaling module also includes a scheduled pre-warm action that scales ECS tasks up at 11:45 PM before Black Friday begins.

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5.0
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) >= 2.0
- AWS account with permissions to create VPC, ECS, RDS, ElastiCache, DynamoDB, SNS, SQS, CloudFront, S3, and IAM resources
- AWS credentials configured locally

```bash
aws configure
# Region: us-east-1
```

---

## Project Structure

```
quickmart-infra/
├── backend.tf              # Remote state - S3 + lockfile
├── main.tf                 # Root module calling all child modules
├── variables.tf            # Variable definitions
├── outputs.tf              # CloudFront domain, ALB DNS, RDS endpoint
├── terraform.tfvars        # Variable values
├── bootstrap.sh            # One-time S3 state bucket creation
├── README.md
└── modules/
    ├── vpc/                # VPC, 9 subnets across 3 AZs, NAT Gateways
    ├── security_groups/    # All SGs with separate rule resources
    ├── rds/                # Aurora Serverless v2 - writer + 2 readers
    ├── elasticache/        # Redis 3-node cluster for cart and caching
    ├── messaging/          # SNS topics + SQS queues for saga pattern
    ├── ecs/                # Fargate cluster, task definitions, ALB
    ├── autoscaling/        # CPU/memory scaling + Black Friday schedule
    └── cdn/                # CloudFront + S3 for global distribution
```

---

## Module Descriptions

### vpc
Provisions a VPC with 9 subnets across 3 Availability Zones - 3 public, 3 private, and 3 data. Three AZs are used instead of two to support the 99.99% uptime requirement. One NAT Gateway per AZ ensures private subnet internet access survives an AZ failure.

### security_groups
All four security groups are created empty first, then rules are attached separately using `aws_security_group_rule` resources. This avoids circular dependency errors when security groups reference each other. Each layer only accepts inbound traffic from the layer directly above it.

### rds
Aurora PostgreSQL with Serverless v2 scaling configuration (2-64 ACUs). One writer instance and two reader instances spread across AZs. Catalog and search queries are routed to the reader endpoint. Only transactional writes hit the writer endpoint. Deletion protection and 7-day automated backups are enabled.

### elasticache
ElastiCache Redis with 3 nodes across 3 AZs. Handles shopping cart sessions, product catalog caching, and rate limiting for third-party vendor API calls. Transit and at-rest encryption enabled.

### messaging
Three SNS topics (order events, payment events, inventory events) and three SQS queues (inventory reservation, order fulfillment, recommendations). Implements the Saga pattern for distributed transactions across Order, Inventory, and Payment services. Dead Letter Queues on all consumer queues with maxReceiveCount of 3.

### ecs
ECS Fargate cluster running all 7 microservices. Uses `for_each` over the services map so all services are provisioned from a single set of resource blocks. The `lifecycle { ignore_changes = [desired_count] }` block is set on all services so that auto scaling can manage task counts without Terraform resetting them on the next apply.

### autoscaling
Application Auto Scaling targets and policies for all 7 ECS services. CPU threshold of 60% and memory threshold of 70% trigger scale-out with a 60-second cooldown. Two scheduled actions handle Black Friday: a scale-up to 50% of max capacity at 11:45 PM before Black Friday, and a scale-down back to normal on Saturday evening.

### cdn
CloudFront distribution with two origins - S3 for static assets and ALB for API traffic. Three cache behaviors: static assets cached up to 24 hours, catalog API cached for 5 minutes, all other API traffic uncached. `PriceClass_All` ensures edge locations in North America, Europe, and Asia are active. Origin Access Control restricts S3 access to CloudFront only.

---

## How to Deploy

### Step 1 - Bootstrap state bucket

```bash
chmod +x bootstrap.sh
./bootstrap.sh
```

### Step 2 - Initialise

```bash
terraform init
```

### Step 3 - Plan

```bash
terraform plan
```

Review the output. You should see approximately 80+ resources planned including VPC, subnets, security groups, Aurora cluster, Redis cluster, SNS topics, SQS queues, ECS cluster and services, auto scaling policies, and CloudFront distribution.

### Step 4 - Apply

```bash
terraform apply
```

Type `yes` when prompted. Full provisioning takes 20-30 minutes. CloudFront distribution deployment takes the longest at 10-15 minutes.

---

## Configuration

Key variables in `terraform.tfvars`:

| Variable | Description | Default |
|---|---|---|
| `project_name` | Used in all resource names | `quickmart` |
| `environment` | Deployment environment | `prod` |
| `aws_region` | Primary region | `us-east-1` |
| `availability_zones` | Three AZs for HA | `us-east-1a/b/c` |
| `services` | Service map with CPU, memory, min/max counts | See tfvars |

### Sensitive Variables
Database credentials should be passed at apply time or via environment variables rather than committed to git:

```bash
terraform apply \
  -var="database_password=YourSecurePassword" \
  -var="database_username=YourUsername"
```

---

## Black Friday Runbook

The infrastructure handles most of the scaling automatically, but these manual steps are recommended before Black Friday:

1. **Two weeks before** - run `terraform plan` to confirm no pending infrastructure changes
2. **One week before** - verify CloudFront cache hit rates in CloudWatch are healthy
3. **Day before** - confirm the scheduled scaling action is active in the AWS console under Application Auto Scaling
4. **Morning of** - monitor ECS service desired count and CloudFront request metrics in CloudWatch
5. **Code freeze** - no deployments from October 15 through December 1

---

## State Management

Remote state is stored in S3 at `quickmart-terraform-state/prod/terraform.tfstate`. Locking uses S3 native lockfile (`use_lockfile = true`). Bucket versioning is enabled for state recovery. Use separate state keys for different environments:

```
prod/terraform.tfstate
staging/terraform.tfstate
dev/terraform.tfstate
```

---

## Tagging Convention

All resources are tagged:

```hcl
tags = {
  Name        = "quickmart-resource-name"
  Environment = "prod"
  Project     = "quickmart"
}
```

---

## How to Destroy

```bash
terraform destroy
```

Note: Aurora has `deletion_protection = true`. This must be set to `false` and applied before destroy will succeed. This is intentional to prevent accidental data loss.

---

## Estimated Monthly Cost (Normal Load)

| Resource | Approx Monthly Cost |
|---|---|
| Aurora Serverless v2 (minimum ACUs) | ~$100 |
| ElastiCache Redis (3 x cache.r6g.large) | ~$180 |
| ECS Fargate (7 services, 2-3 tasks each) | ~$120 |
| NAT Gateways (3) | ~$100 |
| CloudFront (PriceClass_All) | ~$50 |
| ALB | ~$25 |
| S3 + SQS + SNS | ~$15 |
| **Total estimate (normal)** | **~$590/month** |

During Black Friday with maximum auto scaling active, costs will be significantly higher for 48-72 hours. Aurora Serverless v2 scaling to 64 ACUs and ECS scaling to maximum task counts are the primary cost drivers during peak.
