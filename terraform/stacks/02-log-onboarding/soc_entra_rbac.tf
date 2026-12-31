resource "azurerm_role_assignment" "soc_readers_entra" {
  provider = azurerm.entra

  scope                = var.entra_workspace_resource_id
  role_definition_name = "Log Analytics Data Reader"
  principal_id         = var.soc_reader_group_object_id
  principal_type       = "Group"
  description          = "Read SigninLogs and AuditLogs for Project 03 SOC Readers in the Entra workspace."
  condition_version    = "2.0"
  condition            = <<-CONDITION
    (
      (!(ActionMatches{'Microsoft.OperationalInsights/workspaces/tables/data/read'}))
      OR
      (@Resource[Microsoft.OperationalInsights/workspaces/tables:name] ForAllOfAnyValues:StringEquals {'SigninLogs', 'AuditLogs'})
    )
  CONDITION

  lifecycle {
    precondition {
      condition = !contains(
        [lower(local.workspaces.management), lower(local.workspaces.security)],
        lower(var.entra_workspace_resource_id)
      )
      error_message = "The Entra access assignment requires the separate Entra source workspace."
    }
  }
}
