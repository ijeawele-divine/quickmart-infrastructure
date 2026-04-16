# Application Auto Scaling for ECS services
# This is what allows QuickMart to handle 100x Black Friday traffic
# by automatically adding more ECS tasks when CPU or request count spikes

resource "aws_appautoscaling_target" "ecs_services" {
  for_each = var.ecs_services

  max_capacity       = each.value.max_count
  min_capacity       = each.value.min_count
  resource_id        = "service/${var.cluster_name}/${var.project_name}-${each.key}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Scale UP when CPU exceeds 60% - aggressive threshold for e-commerce
# because we want to scale before customers feel slowness, not after
resource "aws_appautoscaling_policy" "cpu_scale_up" {
  for_each = var.ecs_services

  name               = "${var.project_name}-${each.key}-cpu-scale-up"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs_services[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.ecs_services[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs_services[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = 60.0
    scale_in_cooldown  = 300
    scale_out_cooldown = 60
  }
}

# Scale on memory too - catalog and recommendation services are memory-heavy
resource "aws_appautoscaling_policy" "memory_scale_up" {
  for_each = var.ecs_services

  name               = "${var.project_name}-${each.key}-memory-scale-up"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs_services[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.ecs_services[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs_services[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
    target_value       = 70.0
    scale_in_cooldown  = 300
    scale_out_cooldown = 60
  }
}

# Scheduled scaling - pre-warm before Black Friday at midnight
# This avoids cold-start lag while scaling catches up to sudden traffic
resource "aws_appautoscaling_scheduled_action" "black_friday_scale_up" {
  for_each = var.ecs_services

  name               = "${var.project_name}-${each.key}-black-friday-scale-up"
  service_namespace  = "ecs"
  resource_id        = aws_appautoscaling_target.ecs_services[each.key].resource_id
  scalable_dimension = "ecs:service:DesiredCount"

  # Run at 11:45 PM EST on Black Friday eve (04:45 UTC)
  schedule = "cron(45 4 ? 11 5#4 *)"

  scalable_target_action {
    min_capacity = each.value.max_count / 2
    max_capacity = each.value.max_count
  }
}

resource "aws_appautoscaling_scheduled_action" "black_friday_scale_down" {
  for_each = var.ecs_services

  name               = "${var.project_name}-${each.key}-black-friday-scale-down"
  service_namespace  = "ecs"
  resource_id        = aws_appautoscaling_target.ecs_services[each.key].resource_id
  scalable_dimension = "ecs:service:DesiredCount"

  # Scale back down Saturday evening (00:00 UTC Sunday)
  schedule = "cron(0 0 ? 12 7 *)"

  scalable_target_action {
    min_capacity = each.value.min_count
    max_capacity = each.value.max_count
  }
}
