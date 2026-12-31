# Sentinel roles on the workspace and its SecurityInsights solution.
resource "azurerm_role_assignment" "soc_sentinel_readers" {
  scope                = local.security_workspace_id
  role_definition_name = "Microsoft Sentinel Reader"
  principal_id         = azuread_group.soc_sentinel_readers.object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "soc_sentinel_readers_solution" {
  scope                = local.sentinel_solution_id
  role_definition_name = "Microsoft Sentinel Reader"
  principal_id         = azuread_group.soc_sentinel_readers.object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "soc_sentinel_responders" {
  scope                = local.security_workspace_id
  role_definition_name = "Microsoft Sentinel Responder"
  principal_id         = azuread_group.soc_sentinel_responders.object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "soc_sentinel_responders_solution" {
  scope                = local.sentinel_solution_id
  role_definition_name = "Microsoft Sentinel Responder"
  principal_id         = azuread_group.soc_sentinel_responders.object_id
  principal_type       = "Group"
}
