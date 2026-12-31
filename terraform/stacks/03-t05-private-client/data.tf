data "azurerm_client_config" "current" {}

data "azurerm_virtual_network" "corp" {
  name                = "vnet-alz-corp-prod-weu"
  resource_group_name = "rg-alz-corp-prod-weu"

  lifecycle {
    precondition {
      condition = (
        lower(data.azurerm_client_config.current.tenant_id) == lower(var.tenant_id) &&
        lower(data.azurerm_client_config.current.subscription_id) == lower(var.corp_subscription_id)
      )
      error_message = "The AzureRM context must match the configured lab tenant and Corp subscription."
    }

    postcondition {
      condition     = self.location == "westeurope"
      error_message = "Expected the existing Corp spoke in West Europe."
    }
  }
}

data "azurerm_subnet" "corp_workload" {
  name                 = "snet-workload"
  resource_group_name  = data.azurerm_virtual_network.corp.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.corp.name

  lifecycle {
    postcondition {
      condition     = toset(self.address_prefixes) == toset([var.client_subnet_cidr])
      error_message = "Expected the existing Corp workload subnet with the confirmed address prefix."
    }

    postcondition {
      condition     = self.default_outbound_access_enabled == false
      error_message = "Expected default outbound access to remain disabled on the Corp workload subnet."
    }

    postcondition {
      condition     = endswith(lower(coalesce(self.network_security_group_id, "missing")), "/networksecuritygroups/nsg-alz-corp-workload-weu")
      error_message = "Expected the existing Corp workload subnet NSG assignment."
    }
  }
}

data "azurerm_private_endpoint_connection" "lab_vault" {
  name                = "pe-cdir-kv-lab-weu"
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name

  lifecycle {
    postcondition {
      condition = length(self.private_service_connection) == 1 && alltrue([
        for connection in self.private_service_connection :
        connection.status == "Approved" && can(cidrnetmask("${connection.private_ip_address}/32"))
      ])
      error_message = "Expected one approved lab vault Private Endpoint connection with an IPv4 address."
    }
  }
}

data "azurerm_private_dns_a_record" "lab_vault" {
  name                = local.lab_vault_name
  zone_name           = local.vault_dns_zone_name
  resource_group_name = data.azurerm_virtual_network.corp.resource_group_name

  lifecycle {
    postcondition {
      condition     = self.records == toset([local.vault_private_endpoint_ip])
      error_message = "The lab vault's private DNS record must match the approved Private Endpoint IPv4 address."
    }
  }
}
