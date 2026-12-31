locals {
  stack_name            = "02-log-onboarding"
  entra_subscription_id = split("/", var.entra_workspace_resource_id)[2]
  workspaces = {
    management = one(data.azurerm_resources.management.resources).id
    security   = one(data.azurerm_resources.security.resources).id
  }
}
