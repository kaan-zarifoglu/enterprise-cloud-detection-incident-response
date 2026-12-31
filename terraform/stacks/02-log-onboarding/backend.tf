terraform {
  backend "azurerm" {
    use_azuread_auth = true
    container_name   = "tfstate-detection"
    key              = "02-log-onboarding/terraform.tfstate"
  }
}
