locals {
  # Keep disabled. Enabling this creates billable VM, NAT gateway and public IP resources.
  proxy_deployment_ready = false

  proxy_subnet_name = "snet-cdir-t05-proxy"
  proxy_subnet_cidr = "10.10.3.0/28"
  proxy_ipv4        = cidrhost(local.proxy_subnet_cidr, 4)
  proxy_port        = 3128
  proxy_zone        = "1"
  proxy_dns_zone    = "t05.cdir.internal"
  proxy_record_name = "proxy"
  t05_client_cidr   = "10.20.1.20/32"
  allowed_https_fqdns = [
    "login.microsoftonline.com",
    "management.azure.com",
    "packages.microsoft.com",
    "archive.ubuntu.com",
    "security.ubuntu.com",
  ]
}
