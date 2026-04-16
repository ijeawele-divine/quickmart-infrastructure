# Order placed event - triggers inventory reservation and payment
resource "aws_sns_topic" "order_events" {
  name = "${var.project_name}-order-events"

  tags = {
    Name        = "${var.project_name}-order-events"
    Environment = var.environment
  }
}

# Inventory events - stock updates after orders
resource "aws_sns_topic" "inventory_events" {
  name = "${var.project_name}-inventory-events"

  tags = {
    Name        = "${var.project_name}-inventory-events"
    Environment = var.environment
  }
}

# Payment events - triggers order fulfillment
resource "aws_sns_topic" "payment_events" {
  name = "${var.project_name}-payment-events"

  tags = {
    Name        = "${var.project_name}-payment-events"
    Environment = var.environment
  }
}

# Queue: Order Service receives payment success to trigger fulfillment
resource "aws_sqs_queue" "order_fulfillment_queue" {
  name                       = "${var.project_name}-order-fulfillment-queue"
  message_retention_seconds  = 86400
  visibility_timeout_seconds = 60

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.order_fulfillment_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Name        = "${var.project_name}-order-fulfillment-queue"
    Environment = var.environment
  }
}

resource "aws_sqs_queue" "order_fulfillment_dlq" {
  name                      = "${var.project_name}-order-fulfillment-dlq"
  message_retention_seconds = 1209600

  tags = {
    Name        = "${var.project_name}-order-fulfillment-dlq"
    Environment = var.environment
  }
}

# Queue: Inventory Service receives order events to reserve stock
resource "aws_sqs_queue" "inventory_reservation_queue" {
  name                       = "${var.project_name}-inventory-reservation-queue"
  message_retention_seconds  = 86400
  visibility_timeout_seconds = 60

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.inventory_reservation_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Name        = "${var.project_name}-inventory-reservation-queue"
    Environment = var.environment
  }
}

resource "aws_sqs_queue" "inventory_reservation_dlq" {
  name                      = "${var.project_name}-inventory-reservation-dlq"
  message_retention_seconds = 1209600

  tags = {
    Name        = "${var.project_name}-inventory-reservation-dlq"
    Environment = var.environment
  }
}

# Queue: Recommendations service receives order events to update models
resource "aws_sqs_queue" "recommendations_queue" {
  name                       = "${var.project_name}-recommendations-queue"
  message_retention_seconds  = 86400
  visibility_timeout_seconds = 30

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.recommendations_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Name        = "${var.project_name}-recommendations-queue"
    Environment = var.environment
  }
}

resource "aws_sqs_queue" "recommendations_dlq" {
  name                      = "${var.project_name}-recommendations-dlq"
  message_retention_seconds = 1209600

  tags = {
    Name        = "${var.project_name}-recommendations-dlq"
    Environment = var.environment
  }
}

# Subscribe queues to SNS topics
resource "aws_sns_topic_subscription" "inventory_to_order" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.inventory_reservation_queue.arn
}

resource "aws_sns_topic_subscription" "fulfillment_to_payment" {
  topic_arn = aws_sns_topic.payment_events.arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.order_fulfillment_queue.arn
}

resource "aws_sns_topic_subscription" "recommendations_to_order" {
  topic_arn = aws_sns_topic.order_events.arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.recommendations_queue.arn
}

# Queue policies
resource "aws_sqs_queue_policy" "inventory_reservation_policy" {
  queue_url = aws_sqs_queue.inventory_reservation_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.inventory_reservation_queue.arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_sns_topic.order_events.arn }
      }
    }]
  })
}

resource "aws_sqs_queue_policy" "order_fulfillment_policy" {
  queue_url = aws_sqs_queue.order_fulfillment_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.order_fulfillment_queue.arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_sns_topic.payment_events.arn }
      }
    }]
  })
}

resource "aws_sqs_queue_policy" "recommendations_policy" {
  queue_url = aws_sqs_queue.recommendations_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.recommendations_queue.arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_sns_topic.order_events.arn }
      }
    }]
  })
}
