# Render .terraform/t05-scheduled.kql before planning this disabled rule.
resource "azurerm_sentinel_alert_rule_scheduled" "t05_identity_to_secret" {
  name                       = "f047022d-c678-4aeb-ae76-7960a38c1b09"
  log_analytics_workspace_id = local.security_workspace_id
  display_name               = "CDIR T-05 | Role grant followed by a lab Key Vault secret read"
  description                = "Matches an interactive pilot sign-in, a Key Vault Secrets User grant and a successful lab secret read within 30 minutes."
  severity                   = "Medium"
  enabled                    = false
  query                      = file("${path.module}/.terraform/t05-scheduled.kql")
  query_frequency            = "PT5M"
  query_period               = "PT1H10M"
  trigger_operator           = "GreaterThan"
  trigger_threshold          = 0

  event_grouping {
    aggregation_method = "AlertPerResult"
  }

  incident {
    create_incident_enabled = true

    grouping {
      enabled = false
    }
  }

  entity_mapping {
    entity_type = "Account"

    field_mapping {
      identifier  = "AadUserId"
      column_name = "PrincipalObjectId"
    }

    field_mapping {
      identifier  = "AadTenantId"
      column_name = "DirectoryTenantId"
    }
  }

  entity_mapping {
    entity_type = "AzureResource"

    field_mapping {
      identifier  = "ResourceId"
      column_name = "VaultResourceId"
    }
  }

  custom_details = {
    GrantScope          = "GrantScope"
    GrantingActor       = "GrantingActorObjectId"
    RoleAssignment      = "RoleAssignmentResourceId"
    SecretReadReference = "ReadCorrelationId"
  }
}
