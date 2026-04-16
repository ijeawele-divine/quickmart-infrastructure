output "order_events_topic_arn" {
  description = "SNS topic ARN for order events"
  value       = aws_sns_topic.order_events.arn
}

output "payment_events_topic_arn" {
  description = "SNS topic ARN for payment events"
  value       = aws_sns_topic.payment_events.arn
}

output "inventory_events_topic_arn" {
  description = "SNS topic ARN for inventory events"
  value       = aws_sns_topic.inventory_events.arn
}

output "inventory_reservation_queue_url" {
  description = "SQS URL for inventory reservation"
  value       = aws_sqs_queue.inventory_reservation_queue.url
}

output "order_fulfillment_queue_url" {
  description = "SQS URL for order fulfillment"
  value       = aws_sqs_queue.order_fulfillment_queue.url
}
