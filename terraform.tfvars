project_name  = "quickmart"
environment   = "prod"
aws_region    = "us-east-1"

availability_zones = [
  "us-east-1a",
  "us-east-1b",
  "us-east-1c"
]

public_subnet_cidrs = [
  "10.0.1.0/24",
  "10.0.2.0/24",
  "10.0.3.0/24"
]

private_subnet_cidrs = [
  "10.0.4.0/24",
  "10.0.5.0/24",
  "10.0.6.0/24"
]

data_subnet_cidrs = [
  "10.0.7.0/24",
  "10.0.8.0/24",
  "10.0.9.0/24"
]

database_name     = "quickmart"
database_username = "quickmart_admin"
database_password = "ChangeMe123!"

# Services include min/max counts for auto-scaling during Black Friday spikes
services = {
  catalog = {
    image         = "quickmart/catalog-service:latest"
    cpu           = 1024
    memory        = 2048
    desired_count = 3
    min_count     = 3
    max_count     = 50
  }
  cart = {
    image         = "quickmart/cart-service:latest"
    cpu           = 512
    memory        = 1024
    desired_count = 3
    min_count     = 3
    max_count     = 50
  }
  payment = {
    image         = "quickmart/payment-service:latest"
    cpu           = 1024
    memory        = 2048
    desired_count = 3
    min_count     = 3
    max_count     = 30
  }
  order = {
    image         = "quickmart/order-service:latest"
    cpu           = 1024
    memory        = 2048
    desired_count = 3
    min_count     = 3
    max_count     = 50
  }
  inventory = {
    image         = "quickmart/inventory-service:latest"
    cpu           = 512
    memory        = 1024
    desired_count = 3
    min_count     = 3
    max_count     = 30
  }
  reviews = {
    image         = "quickmart/reviews-service:latest"
    cpu           = 256
    memory        = 512
    desired_count = 2
    min_count     = 2
    max_count     = 20
  }
  recommendations = {
    image         = "quickmart/recommendations-service:latest"
    cpu           = 2048
    memory        = 4096
    desired_count = 2
    min_count     = 2
    max_count     = 20
  }
}
