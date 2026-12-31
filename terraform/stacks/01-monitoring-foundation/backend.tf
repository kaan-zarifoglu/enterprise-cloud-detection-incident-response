terraform {
  backend "azurerm" {
    use_azuread_auth = true
    container_name   = "tfstate-detection"
    key              = "01-monitoring-foundation/terraform.tfstate"
  }
}
