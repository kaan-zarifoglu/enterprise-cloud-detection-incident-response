data "azurerm_virtual_network" "hub" {
  name                = "vnet-alz-hub-weu"
  resource_group_name = "rg-alz-connectivity-weu"

  lifecycle {
    postcondition {
      condition     = self.location == "westeurope" && contains(self.address_space, "10.10.0.0/16")
      error_message = "Expected the existing West Europe Connectivity hub covering the approved proxy subnet."
    }
  }
}

data "azurerm_virtual_network" "corp" {
  provider            = azurerm.corp
  name                = "vnet-alz-corp-prod-weu"
  resource_group_name = "rg-alz-corp-prod-weu"

  lifecycle {
    postcondition {
      condition     = self.location == "westeurope" && contains(self.address_space, "10.20.0.0/16")
      error_message = "Expected the existing West Europe Corp spoke for the private DNS link."
    }
  }
}
