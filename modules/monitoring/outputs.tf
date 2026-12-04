output "action_group_quiet_id" {
  description = "ID of the quiet action group (Teams only, no email)."
  value       = azurerm_monitor_action_group.quiet.id
}

output "action_group_paging_id" {
  description = "ID of the paging action group (Teams + email). Null when paging_email_recipients is empty."
  value       = local.enable_paging ? azurerm_monitor_action_group.paging[0].id : null
}

output "logic_app_trigger_callback_url" {
  description = "HTTP trigger callback URL of the Teams-notifier Logic App."
  value       = azurerm_logic_app_trigger_http_request.alert_in.callback_url
  sensitive   = true
}
