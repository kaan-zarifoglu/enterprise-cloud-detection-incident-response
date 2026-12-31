terraform {
  backend "azurerm" {
    use_azuread_auth = true
    container_name   = "tfstate-detection"
    key              = "03-t05-private-client/terraform.tfstate"
  }
}
