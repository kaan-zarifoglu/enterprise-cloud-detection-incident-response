locals {
  resource_group_name     = "rg-cdir-soar-weu"
  playbook_name           = "la-cdir-t05-notify-weu"
  playbook_arm_id         = "/subscriptions/${var.subscription_id}/resourceGroups/${local.resource_group_name}/providers/Microsoft.Logic/workflows/${local.playbook_name}"
  location                = "westeurope"
  security_workspace_id   = one(data.azurerm_resources.security_workspace.resources).id
  sentinel_managed_api_id = "/subscriptions/${var.subscription_id}/providers/Microsoft.Web/locations/${local.location}/managedApis/azuresentinel"
  api_manifest            = jsondecode(file("${path.module}/host/entra-application.example.json"))
  submit_role             = one(local.api_manifest.appRoles)
  adapter_audience        = "api://${azuread_application.adapter.client_id}"
  playbook_principal_id   = one(azapi_resource.playbook.identity).principal_id
  tags = {
    project = "enterprise-cloud-detection-incident-response"
    stack   = "04-soar-automation"
  }
}
