output "action_group_quiet_id" {
  description = "ID of the quiet action group (Teams only, no email)."
  value       = azurerm_monitor_action_group.quiet.id
}

output "action_group_paging_id" {
  description = "ID of the paging action group (Teams + email). Null when paging_email_recipients is empty."
  value       = local.enable_paging ? azurerm_monitor_action_group.paging[0].id : null
}

