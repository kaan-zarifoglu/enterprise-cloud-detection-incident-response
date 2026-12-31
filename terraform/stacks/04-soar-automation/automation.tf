resource "azapi_resource" "sentinel_connection" {
  type      = "Microsoft.Web/connections@2016-06-01"
  parent_id = azurerm_resource_group.soar.id
  # Microsoft Sentinel's managed identity connection requires parameterValueType.
  # The embedded Microsoft.Web/connections schema does not expose that property.
  schema_validation_enabled = false

  name     = "azuresentinel-cdir-t05"
  location = local.location
  tags     = local.tags

  body = {
    properties = {
      displayName        = "CDIR T-05 Sentinel connection"
      api                = { id = local.sentinel_managed_api_id }
      parameterValueType = "Alternative"
    }
  }
}

resource "azapi_resource" "playbook" {
  type      = "Microsoft.Logic/workflows@2019-05-01"
  parent_id = azurerm_resource_group.soar.id
  name      = local.playbook_name
  location  = local.location
  tags      = local.tags

  identity {
    type = "SystemAssigned"
  }

  body = {
    properties = {
      state      = "Disabled"
      definition = jsondecode(file("${path.module}/playbook.definition.json"))
      parameters = {
        "$connections" = {
          value = {
            azuresentinel = {
              id                   = local.sentinel_managed_api_id
              connectionId         = azapi_resource.sentinel_connection.id
              connectionName       = azapi_resource.sentinel_connection.name
              connectionProperties = { authentication = { type = "ManagedServiceIdentity" } }
            }
          }
        }
        securityWorkspaceId         = { value = local.security_workspace_id }
        analyticsRuleId             = { value = data.azapi_resource.t05.id }
        notificationAdapterUri      = { value = coalesce(var.notification_adapter_uri, "https://soar.example.invalid/notifications") }
        notificationAdapterAudience = { value = azuread_application_identifier_uri.adapter.identifier_uri }
      }
    }
  }
}

resource "azapi_resource" "notify_soc" {
  provider  = azapi.security
  type      = "Microsoft.SecurityInsights/automationRules@2024-03-01"
  parent_id = local.security_workspace_id
  name      = "974f6465-a4b2-48a5-b252-a80517714182"

  body = {
    properties = jsondecode(templatefile("${path.module}/automation-rule.properties.json.tftpl", {
      analytics_rule_id    = data.azapi_resource.t05.id
      playbook_resource_id = local.playbook_arm_id
      playbook_tenant_id   = var.tenant_id
    }))
  }

  depends_on = [
    azuread_app_role_assignment.playbook_submit,
    azurerm_role_assignment.sentinel_invoke,
    azurerm_role_assignment.playbook_read,
  ]
}
