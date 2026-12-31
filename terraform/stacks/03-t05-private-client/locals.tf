locals {
  # Enable only after the network owner approves a path and it is wired into the stack.
  client_deployment_ready   = false
  bastion_ssh_source_cidr   = try(var.client_egress.bastion_ssh_source_cidr, null)
  client_private_ip         = cidrhost(var.client_subnet_cidr, var.client_host_number)
  lab_vault_name            = "kv-cdir-example-weu"
  vault_dns_zone_name       = "privatelink.vaultcore.azure.net"
  vault_private_endpoint_ip = one(data.azurerm_private_endpoint_connection.lab_vault.private_service_connection).private_ip_address

  https_proxy = try(var.client_egress.https_proxy, null)
  egress_destination_prefixes = toset([
    for address in try(local.https_proxy.ipv4_addresses, []) : "${address}/32"
  ])
  proxy_url = local.https_proxy == null ? null : "${local.https_proxy.scheme}://${local.https_proxy.fqdn}:${local.https_proxy.port}/"
  proxy_exclusions = join(",", [
    "localhost",
    "127.0.0.1",
    "169.254.169.254",
    "168.63.129.16",
    "${local.lab_vault_name}.vault.azure.net",
    "${local.lab_vault_name}.${local.vault_dns_zone_name}",
    local.vault_private_endpoint_ip,
  ])
}
