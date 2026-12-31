# Stack 04 | SOAR core deployment

**Deployed and verified on 2026-12-31 at 10:41 UTC. Cleaned up the same day.** The deployment contained ten managed resources. The Consumption Logic App and Sentinel automation rule were deployed disabled. The host and network design is an optional live-lab variant. [Phase 07](../../../docs/phase-07.md) · [Optional host network](network-access.tf)

## Deployed resources

| Scope | Count | Purpose |
| --- | ---: | --- |
| Management resource group | 1 | Isolate the Stack 04 resources and scope Sentinel's permission to invoke the playbook. |
| Logic Apps and connection | 2 | Disabled Consumption workflow with system-assigned identity and a V1 managed-identity Sentinel API connection. |
| Sentinel automation | 1 | Disabled rule scoped to incident creation for the exact existing T-05 analytics rule and the deployed playbook. |
| Entra | 4 | Single-tenant API app, Application ID URI, assignment-required enterprise application and `Notifications.Submit` for the Logic App identity. |
| Azure RBAC | 2 | Sentinel Automation Contributor on the dedicated resource group and Sentinel Reader on the existing Security workspace. |
| **Total** | **10** | **0 updates and 0 deletions.** |

The core was deployed with `host = null` and `network_access = null`. VM, NIC, managed disk, VNet, Bastion, firewall, public IPs, routing and related rules remain outside the deployed core. The workflow retains the reserved adapter URL. The SOC endpoint and certificate data remain open.

## Apply and post-apply verification

1. At **10:33 UTC**, Terraform initialized the Azure backend and saved the reviewed plan for 11 additions. The Stack 04 blob started empty.
2. At **10:37 UTC**, the first apply created nine resources. Azure rejected the planned connection access policy with HTTP 400 `InvalidApiConnectionAccessPolicy` because the Consumption connector was V1. The dependent automation rule was still absent. The Logic App was already deployed disabled. The V1 connection and its Sentinel workspace RBAC are the supported Consumption configuration. [Consumption managed identity connections](https://learn.microsoft.com/en-us/azure/logic-apps/authenticate-with-managed-identity) · [Sentinel connector authentication](https://learn.microsoft.com/en-us/azure/sentinel/automation/authenticate-playbooks-to-sentinel)
3. The Terraform configuration dropped the unsupported access-policy resource. Identifier URI management was assigned solely to the existing dedicated Terraform resource to prevent the parent application from planning to remove the URI. The checked follow-up plan contained one creation, zero updates and zero deletions. The remaining rule's planned values exactly matched its values in the original reviewed plan. [AzureAD identifier URI resource](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application_identifier_uri)
4. At **10:41 UTC**, the follow-up apply created the disabled Sentinel automation rule. ARM returned HTTP 200 for the workflow, connection, rule and both RBAC assignments. The rule references the exact existing T-05 analytics rule and deployed playbook. Microsoft Graph confirmed the tenant-scoped API, v2 tokens, registered URI, assignment requirement and the exact playbook identity's `Notifications.Submit` assignment. Terraform State contained ten managed resources. The read-only post-apply refresh plan returned **no changes**.

The saved plans and raw apply and review logs are kept outside the repository. No live incident was triggered and no SOC notification was sent.

## Teardown and post-apply verification

The reviewed Stack 04 destroy plan contained **0 additions, 0 updates and 10 deletions**. Its managed targets were the dedicated SOAR resource group, Logic App, Sentinel API connection, Sentinel automation rule, four Entra resources and two RBAC assignments. Azure inventory confirmed that the group contained only the workflow and connection before the apply. The only deletions scoped to the shared workspace were the SOAR automation rule and the playbook's Sentinel Reader assignment.

Terraform applied the saved plan on **2026-12-31** and reported **10 destroyed**. Post-apply verification at **11:04:10 UTC** found no entries in the Stack 04 state and confirmed that the dedicated SOAR group was absent. ARM returned the same shared Sentinel workspace in `Succeeded` state and the same scheduled T-05 analytics rule with `enabled=false`. The plan and raw logs are kept outside the repository.

## Before live activation

Redeploy the SOAR core in a separate approved change. Confirm the HTTPS adapter URL, certificate, approved SOC destination and credentials. During an approved window verify the real managed-identity token, one recipient receipt, replay suppression, failure monitoring and rollback. [Live acceptance runbook](live-acceptance.md)
