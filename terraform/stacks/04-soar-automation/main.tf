resource "azurerm_resource_group" "soar" {
  name     = local.resource_group_name
  location = local.location
  tags     = local.tags
}
