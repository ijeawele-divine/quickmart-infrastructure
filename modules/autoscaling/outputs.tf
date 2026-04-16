output "scaling_targets" {
  description = "Auto scaling target resource IDs"
  value       = { for k, v in aws_appautoscaling_target.ecs_services : k => v.resource_id }
}
