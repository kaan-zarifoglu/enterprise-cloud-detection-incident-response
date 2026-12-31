# T-05 | Private client Terraform stack

The current stack targets the existing Corp workload subnet `snet-workload` (`10.20.1.0/24`) in `vnet-alz-corp-prod-weu`. It reads the subnet, checks that its existing NSG and disabled default outbound access match the plan, and uses the existing Key Vault Private Endpoint and DNS record. The static client candidate is `10.20.1.20` until the network owner confirms its host number.

The deployment guard in [locals.tf](locals.tf) remains disabled. With network approval and a separately enabled deployment, the stack would manage five resources.

| Component | Planned configuration |
| --- | --- |
| NIC | Static private IPv4 in the existing workload subnet |
| Linux VM | SSH key login, package bootstrap through the private proxy, existing proxy exclusions for the private Vault path |
| Client NSG and association | The NSG attaches only to the client NIC. Inbound SSH uses the approved Bastion source. Outbound allows the private Vault on TCP 443 and the approved proxy listener IPs and port. |
| Bastion | Developer SKU in the existing Corp VNet without a dedicated subnet or public IP configuration |

The subnet and its shared NSG, route configuration, Private Endpoint and DNS stay under their existing owners. The shared Workload NSG must already allow the exact inbound Bastion SSH and outbound private proxy connections approved for the client. A NIC rule alone cannot provide that access. The temporary Project 01 rule at the Private Endpoint remains disabled.

## Local configuration

Use the ignored `backend.hcl` and `terraform.tfvars`. The provider uses the lab tenant and Corp subscription. Keep the existing backend container `tfstate-detection` and key `03-t05-private-client/terraform.tfstate` with Entra authentication.

### Egress input

Leave `client_egress` unset while approval is pending. After approval, supply the approval reference, the confirmed Bastion source IPv4 CIDR and the approved private proxy scheme, FQDN, listener IP addresses and port. Use `client_host_number` for the confirmed static address if it differs from the current proposal. The [input example](terraform.tfvars.example) keeps the proxy block commented out. Keep proxy credentials outside Terraform.

The proxy configuration is applied before the first APT package retrieval. The Vault hostname, Private Link alias and private IP stay in the direct-access exceptions. The managed client plan never creates a subnet or associates a route table or NSG with the existing subnet. Review the shared network's effective permissions with the network owner before lifting the deployment guard. Check Browser SSH, Entra sign-in and private Vault TLS in the separately approved preflight.

## Earlier dedicated-subnet design

An earlier design used a separate `10.20.3.0/28` client subnet with its own NAT gateway, NSG, Linux VM and Developer Bastion. Its reviewed plan contained ten additions. Corp policy rejected the public IP during the approved apply, and the design was replaced by the existing-subnet stack above.

## Partial apply on 2026-12-28

The approved saved plan exited with errors. Azure and the Detection remote state agree on three successful creations: the T-05 subnet, the client NIC with static private IPv4 `10.20.3.4`, and the Standard NAT gateway. The NIC is unattached, the subnet has no client NSG or NAT association, and the NAT gateway has no public IP. Azure returned no VM, Bastion host, client NSG or NAT public IP on readback. The Project 01 temporary rule was confirmed absent both before and after the apply.

| Rejected creation | Azure response |
| --- | --- |
| NAT public IP | `RequestDisallowedByPolicy`. Corp policy assignment `corp-deny-public-ip` blocked the resource type. |
| Client NSG | `SecurityRuleInvalidAccessType`. Azure rejected an allow rule and did not identify the rule in its response. |
| Bastion Developer | `BastionHostVirtualNetworkNotFound`. Azure reported the VNet missing or outside the succeeded state during creation. The subsequent read showed the correct West Europe VNet in `Succeeded` state. |

VM power state and browser SSH could not be tested because the resources were absent. This partial apply advanced the remote state. Review a new plan before any further deployment or cleanup. The allocated NAT gateway can accrue hourly charges until removed. [Azure NAT Gateway pricing](https://azure.microsoft.com/en-us/pricing/details/azure-nat-gateway/)

The approved rollback plan was applied on 2026-12-28. Terraform reported zero additions, zero updates and three deletions. Azure confirmed the NIC, NAT gateway and T-05 subnet were absent at 19:56 UTC. The Detection client state contains zero managed resources. The Project 01 temporary rule was confirmed absent both before and after the rollback.
