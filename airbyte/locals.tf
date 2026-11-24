locals {
  schedule_config = var.is_schedule_enabled ? {
    schedule_type   = "cron"
    cron_expression = var.schedule_cron_string
    cron_time_zone  = var.schedule_time_zone
    } : {
    schedule_type = "manual"
  }
}
