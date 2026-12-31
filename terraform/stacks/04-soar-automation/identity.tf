resource "azuread_application" "adapter" {
  display_name     = local.api_manifest.displayName
  sign_in_audience = local.api_manifest.signInAudience

  lifecycle {
    # The identifier URI is managed by azuread_application_identifier_uri.adapter.
    ignore_changes = [identifier_uris]
  }

  api {
    requested_access_token_version = local.api_manifest.api.requestedAccessTokenVersion
  }

  optional_claims {
    access_token {
      name      = one(local.api_manifest.optionalClaims.accessToken).name
      essential = true
    }
  }

  app_role {
    allowed_member_types = local.submit_role.allowedMemberTypes
    description          = local.submit_role.description
    display_name         = local.submit_role.displayName
    enabled              = local.submit_role.isEnabled
    id                   = local.submit_role.id
    value                = local.submit_role.value
  }
}

resource "azuread_application_identifier_uri" "adapter" {
  application_id = azuread_application.adapter.id
  identifier_uri = local.adapter_audience
}

resource "azuread_service_principal" "adapter" {
  client_id                    = azuread_application.adapter.client_id
  app_role_assignment_required = true
}

resource "azuread_app_role_assignment" "playbook_submit" {
  app_role_id         = local.submit_role.id
  principal_object_id = local.playbook_principal_id
  resource_object_id  = azuread_service_principal.adapter.object_id
}

resource "azurerm_role_assignment" "sentinel_invoke" {
  scope                = azurerm_resource_group.soar.id
  role_definition_name = "Microsoft Sentinel Automation Contributor"
  principal_id         = data.azuread_service_principal.sentinel.object_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "playbook_read" {
  provider             = azurerm.security
  scope                = local.security_workspace_id
  role_definition_name = "Microsoft Sentinel Reader"
  principal_id         = local.playbook_principal_id
  principal_type       = "ServicePrincipal"
}
