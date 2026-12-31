locals {
  expected_workspace_location = "westeurope"
  security_workspace_id       = one(data.azurerm_resources.security_workspace.resources).id
  sentinel_solution_id        = one(data.azurerm_resources.sentinel_solution.resources).id
}
