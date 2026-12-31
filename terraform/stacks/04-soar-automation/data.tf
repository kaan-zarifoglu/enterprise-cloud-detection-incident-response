# Resolve workspace metadata without reading shared keys.
data "azurerm_resources" "security_workspace" {
  provider            = azurerm.security
  name                = "law-alz-security-weu"
  resource_group_name = "rg-alz-security-weu"
  type                = "Microsoft.OperationalInsights/workspaces"

  lifecycle {
    postcondition {
      condition     = length(self.resources) == 1 && alltrue([for workspace in self.resources : workspace.location == local.location])
      error_message = "Expected exactly one existing Security workspace in West Europe."
    }
  }
}

data "azapi_resource" "t05" {
  provider    = azapi.security
  type        = "Microsoft.SecurityInsights/alertRules@2024-03-01"
  resource_id = "${local.security_workspace_id}/providers/Microsoft.SecurityInsights/alertRules/f047022d-c678-4aeb-ae76-7960a38c1b09"

  response_export_values = ["kind", "properties.displayName"]

  lifecycle {
    postcondition {
      condition     = self.output.kind == "Scheduled" && startswith(self.output.properties.displayName, "CDIR T-05 |")
      error_message = "The existing analytics rule must be the scheduled CDIR T-05 rule."
    }
  }
}

data "azuread_service_principal" "sentinel" {
  display_name = "Azure Security Insights"

  lifecycle {
    postcondition {
      condition     = self.application_tenant_id == "f8cdef31-a31e-4b4a-93e4-5f571e91255a"
      error_message = "The Sentinel invocation principal must be owned by Microsoft."
    }
  }
}
