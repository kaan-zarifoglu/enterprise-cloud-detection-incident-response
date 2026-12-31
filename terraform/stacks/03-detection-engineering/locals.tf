locals {
  security_workspace_id = one(data.azurerm_resources.security_workspace.resources).id
}
