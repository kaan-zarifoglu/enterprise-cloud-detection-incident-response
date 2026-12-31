output "https_proxy" {
  description = "Connection parameters for the client after proxy deployment and validation."
  value = local.proxy_deployment_ready ? {
    scheme         = "http"
    fqdn           = "${local.proxy_record_name}.${local.proxy_dns_zone}"
    port           = local.proxy_port
    ipv4_addresses = [local.proxy_ipv4]
  } : null
}
