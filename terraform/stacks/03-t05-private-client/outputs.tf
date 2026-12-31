output "client_private_ip" {
  description = "Candidate static IPv4 address for the client NIC."
  value       = local.client_deployment_ready ? local.client_private_ip : null
}

output "lab_vault_private_endpoint_ip" {
  description = "Existing approved Private Endpoint IPv4 address after the private DNS record check."
  value       = local.client_deployment_ready ? local.vault_private_endpoint_ip : null
  depends_on  = [data.azurerm_private_dns_a_record.lab_vault]
}

output "lab_vault_hostname" {
  description = "Key Vault service hostname to use for private DNS and TLS validation."
  value       = local.client_deployment_ready ? "${local.lab_vault_name}.vault.azure.net" : null
}
