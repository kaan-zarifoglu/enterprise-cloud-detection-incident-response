resource "azurerm_role_definition" "management_azureactivity_reader" {
  provider = azurerm

  name               = "CDIR Management AzureActivity Reader"
  role_definition_id = "c5740315-e0d6-4d2a-beee-671187387569"
  scope              = "/subscriptions/${var.subscription_id}"
  assignable_scopes  = [data.azurerm_resource_group.management.id]
  description        = "Grants workspace query and data read permissions for a table-conditioned role assignment."

  permissions {
    actions = [
      "Microsoft.OperationalInsights/workspaces/read",
      "Microsoft.OperationalInsights/workspaces/query/read",
    ]
    data_actions = [
      "Microsoft.OperationalInsights/workspaces/tables/data/read",
    ]
    not_actions      = []
    not_data_actions = []
  }
}

resource "azurerm_role_assignment" "soc_readers_management_azureactivity" {
  provider = azurerm

  name               = "3a414c97-ed4b-49dd-a410-41f52757eba4"
  scope              = local.workspaces.management
  role_definition_id = azurerm_role_definition.management_azureactivity_reader.role_definition_resource_id
  principal_id       = var.soc_reader_group_object_id
  principal_type     = "Group"
  description        = "Read AzureActivity only for Project 03 SOC Readers in the Management workspace."

  condition_version = "2.0"
  condition         = "((!(ActionMatches{'Microsoft.OperationalInsights/workspaces/tables/data/read'})) OR (@Resource[Microsoft.OperationalInsights/workspaces/tables:name] StringEquals 'AzureActivity'))"
}
