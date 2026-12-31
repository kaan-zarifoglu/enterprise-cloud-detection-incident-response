# T-05 | Private Entra proxy

This stack defines an outbound-only proxy for the T-05 private client. It targets a dedicated `10.10.3.0/28` subnet in the existing West Europe Connectivity hub. The proxy uses a private NIC at `10.10.3.4`, a zonal Standard NAT Gateway with a static public IP, and a private DNS record for `proxy.t05.cdir.internal`. The Corp VNet is read to link the new private zone. The client continues to use its direct private Vault route.

The proxy NSG allows TCP 3128 from `10.20.1.20/32`. Squid accepts only HTTPS CONNECT to the approved Entra, ARM and package hostnames on port 443. The listener speaks HTTP on the private network and tunnels TLS to the destination. The VM waits for both the NIC NSG and explicit NAT egress before boot. No proxy credentials are supplied in Terraform.

## Deployment guard and state

The `proxy_deployment_ready` local is `false`, so the stack creates no resources by default. The proxy was deployed for the lab. The 2026-12-30 readback found its VM, NAT gateway and public IP absent, while the private DNS zone and Corp link remained. Reconcile the remote state and review the plan before enabling the stack again. See the [cleanup record](../../../docs/phase-09.md#existing-cleanup-evidence).

Use the ignored `backend.hcl` and `terraform.tfvars` to configure the approved Azure account and SSH provisioning key. The dedicated backend key is `03-t05-entra-proxy/terraform.tfstate` in the `tfstate-detection` container. The proxy stack owns the new subnet, VM, proxy NIC and NSG, NAT resources, and the private DNS zone, record and link.
