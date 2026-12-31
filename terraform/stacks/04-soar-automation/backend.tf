terraform {
  backend "azurerm" {
    use_azuread_auth = true
    container_name   = "tfstate-detection"
    key              = "04-soar-automation/terraform.tfstate"
  }
}
