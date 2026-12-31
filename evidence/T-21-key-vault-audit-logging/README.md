# T-21 | Key Vault audit route assessment

Status: Audit logging acceptance and cleanup passed. VaultGet and both SecretGet outcomes were verified in AZKVAuditLogs. The five Terraform probe resources were removed. The dummy secret was soft-deleted through the Private Endpoint, and the temporary deletion client and access were removed.

On 2026-12-27 the operator inspected the Lab Key Vault and the Security Log Analytics workspace using Azure control-plane reads and an aggregate Log Analytics query. No diagnostic settings, role assignments, network changes or test secret operations were performed.

| Check | Observed result |
|---|---|
| Source | kv-cdir-example-weu, provisioning Succeeded |
| Vault access | Azure RBAC enabled, public network access disabled, zero private endpoint connections, seven-day soft-delete retention |
| Log category | AuditEvent, member of audit and allLogs |
| Other log category | AzurePolicyEvaluationDetails, also a member of audit and allLogs |
| Metric category | AllMetrics |
| Existing vault diagnostic settings | Zero |
| Proposed destination | law-alz-security-weu |
| AZKVAuditLogs metadata | Analytics plan, 30 days analytics retention |
| AzureDiagnostics metadata | Table was not listed in the Security workspace inventory |
| Seven-day query | Zero result rows for the vault resource ID across AZKVAuditLogs and Key Vault AuditEvent rows in AzureDiagnostics, with no partial error |

## Route to validate after approval

Use one diagnostic setting for the lab vault and explicitly select AuditEvent to avoid including policy evaluation logs. Use the existing Security workspace and request resource-specific collection (Dedicated). AzureRM 5.0.0 exposes log_analytics_destination_type and enabled_log.category. Microsoft's Key Vault guidance identifies AZKVAuditLogs as the resource-specific table and AzureDiagnostics as the legacy destination. The generic supported category list still shows AzureDiagnostics for AuditEvent, and provider documentation contains a Key Vault caveat. The reviewed portal draft for this vault showed no destination-table selector. At assessment time, the portal could not establish whether the mode would be accepted. The deployment readback below records the saved mode. Actual event delivery requires a separate ingestion check. The existence of AZKVAuditLogs is not an ingestion result.

See [Key Vault audit destination guidance](https://learn.microsoft.com/azure/key-vault/general/migrate-api-version), [supported log categories](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-logs/microsoft-keyvault-vaults-logs) and [AZKVAuditLogs schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azkvauditlogs).

The vault has public network access disabled and no private endpoint connection. The data-plane test requires an approved network path and authorized lab identities. A network block alone cannot establish that an identity was denied by vault RBAC. Use dummy secrets only, and keep secret values out of state and evidence.

## Reviewed portal evidence

| File | Observation |
|---|---|
| 01-key-vault-diagnostic-settings-baseline.png | The lab vault shows No diagnostic settings defined. Collection options list Audit Logs, Azure Policy Evaluation Details and AllMetrics. |
| 02-key-vault-audit-destination-options.png | The unsaved draft shows law-alz-security-weu as the intended workspace. Selecting the audit group includes both Audit Logs and Azure Policy Evaluation Details. No resource-specific destination selector is visible. |

Both captures were reviewed for visible account and resource identifiers and placed directly in this evidence directory. They establish the baseline and the portal options. The saved route readback and subsequent ingestion checks are documented below.

## Terraform draft

Use azurerm_monitor_diagnostic_setting.lab_vault_audit in the Phase 02 stack with the Security provider alias. Use diag-kv-cdir-lab-audit as the Azure name, azurerm_key_vault.lab.id as the target and local.workspaces.security as the workspace. Enable only the AuditEvent log category. Set log_analytics_destination_type to Dedicated as the requested mode for testing. Terraform schema or plan acceptance does not demonstrate that Azure honors the mode for the vault. If approval is granted and Azure rejects or normalizes the mode, record that response and review the AzureDiagnostics fallback before making any additional change.

## Terraform plan verification

The Phase 02 stack defines azurerm_monitor_diagnostic_setting.lab_vault_audit in key_vault_diagnostics.tf. Formatting and validation passed. The inspected plan showed one creation and zero updates or deletions. The only planned resource targets the lab vault, routes AuditEvent to the Security workspace and requests Dedicated mode. No metrics or category groups are included. That plan did not perform an apply. See the separate approved deployment below.

## Approved deployment and Azure readback

On 2026-12-27 the owner approved the Lab Key Vault diagnostic setting. The reviewed saved plan contained one creation, zero updates and zero deletions. The apply created only azurerm_monitor_diagnostic_setting.lab_vault_audit. Azure ARM returned diag-kv-cdir-lab-audit with logAnalyticsDestinationType set to Dedicated, the Security workspace destination, AuditEvent as the only enabled category and zero enabled metrics. The post-apply plan returned no changes (exit code 0).

At 18:36:13 UTC the operator initiated a successful read-only VaultGet probe. The immediate AZKVAuditLogs query returned zero result groups without a partial error. A follow-up at 18:45:06 UTC returned zero groups across AZKVAuditLogs and Key Vault AuditEvent in AzureDiagnostics, with no partial error. ARM still reported Dedicated, AuditEvent and the correct Security workspace. Audit ingestion was pending confirmation at that point. Azure Monitor documents an initial delivery window of up to 90 minutes after diagnostic setting creation. The saved route and the configuration convergence check do not establish ingestion.

## Event validation

In the Security workspace Logs view, run this query for the control-plane probe and later approved lab operations. It shows aggregate counts and timestamps without account identifiers, resource IDs, request URIs or secret values.

~~~kusto
AZKVAuditLogs
| where TimeGenerated >= datetime(2026-12-27T18:36:13Z)
| where _ResourceId endswith "/vaults/kv-cdir-example-weu"
| summarize Events=count(), LatestUtc=max(TimeGenerated)
    by OperationName, ResultType, HttpStatusCode
| order by LatestUtc desc
~~~

A VaultGet row confirms the route for a management-plane audit event. For data-plane validation, use an approved private network path and two authorized lab identities with different secret permissions. Use a single worthless dummy secret. Record UTC times, then attempt the same SecretGet with the identity granted secret read and the identity without it. Expect 200 and an RBAC-related 403 respectively. Verify the 403 reason and the network path separately. A firewall denial is not an RBAC test. Do not output the dummy value or create it in Terraform. The vault currently has public network access disabled and no private endpoint connection, so these data-plane tests require separate networking and access approval. See [Key Vault logging](https://learn.microsoft.com/azure/key-vault/general/logging) and [AZKVAuditLogs schema](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azkvauditlogs).

| File | Show |
|---|---|
| 03-key-vault-audit-setting-saved.png | Reviewed. The saved setting shows only Audit Logs enabled and the Security workspace selected. |
| [04-key-vault-audit-dedicated-readback.txt](04-key-vault-audit-dedicated-readback.txt) | Sanitized output of the successful Azure CLI readback. Shows Dedicated, Security destination and AuditEvent. |
| 05-key-vault-audit-events.png | Reviewed. The aggregate Security Logs result shows two successful VaultGet events with HTTP 200 and UTC timestamps. |
| 06-key-vault-secret-access-results.png | Reviewed. The aggregate Security Logs result shows one successful SecretGet with HTTP 200 and one RBAC-denied SecretGet with HTTP 403. |

Keep identity claims, caller IP addresses, request URIs, secret values and Azure IDs out of the screenshots. See the event and client evidence below for the reviewed results.

### Sanitized destination readback for screenshot 04

Run the full block together in PowerShell using the authorized Azure CLI operator session.

~~~powershell
& {
  $subscription = 'sub-platform-security'
  $vaultId = az keyvault show --subscription $subscription --resource-group rg-alz-security-weu --name kv-cdir-example-weu --query id -o tsv
  if ($LASTEXITCODE -ne 0 -or -not $vaultId) { throw 'The lab vault could not be read with this Azure CLI session.' }

  $json = az monitor diagnostic-settings show --subscription $subscription --resource $vaultId --name diag-kv-cdir-lab-audit -o json
  if ($LASTEXITCODE -ne 0 -or -not $json) { throw 'The diagnostic setting could not be read. See the Azure CLI error above.' }

  $setting = $json | ConvertFrom-Json
  $p = if ($setting.properties) { $setting.properties } else { $setting }

  [pscustomobject]@{
    Name        = $setting.name
    Mode        = $p.logAnalyticsDestinationType
    Workspace   = ($p.workspaceId -split '/')[-1]
    EnabledLogs = ($p.logs | Where-Object enabled).category -join ', '
  } | Format-List
}
~~~

## Read-only ingestion recheck

At 2026-12-27 22:18:24 UTC, over three hours after the original VaultGet probe, ARM still reported diag-kv-cdir-lab-audit with Dedicated mode, AuditEvent enabled and the Security workspace destination. Separate Security Logs queries filtered to the lab vault from 2026-12-27 18:36:13 UTC returned zero result groups in AZKVAuditLogs and zero Key Vault AuditEvent groups in AzureDiagnostics, both without a partial error.

The configured mode and category are verified. No lab-vault audit event was visible in either target table for the tested interval. This does not independently establish whether the original read generated an audit record. No settings, network path, permissions or secrets were changed. T-21 remains open.

The reviewed portal recheck was moved unchanged into this evidence directory. It shows Security Logs, the lab vault filter, a window start of 2026-12-27 18:36:13 UTC and a check time of 2026-12-27 22:19:37.780 UTC. The query returned Events = 0 and no LatestUtc. This independently documents the zero-event observation in the portal and does not establish successful ingestion. If Events becomes positive, run the operation-level query above and capture actual event groups in 05-key-vault-audit-events.png.

~~~kusto
let start = datetime(2026-12-27T18:36:13Z);
AZKVAuditLogs
| where TimeGenerated >= start
| where _ResourceId endswith "/vaults/kv-cdir-example-weu"
| summarize Events = count(), LatestUtc = max(TimeGenerated)
| extend WindowStartUtc = start, CheckedAtUtc = now()
~~~

Mask account information if it appears. Keep the named lab vault, Security workspace, time window and aggregate results visible.

## Dedicated audit ingestion confirmed

A read-only check at 2026-12-27 22:24:05 UTC found one lab vault event in AZKVAuditLogs. The operation was VaultGet, ResultType Success, HTTP 200. Its event time was 22:18:20.157 UTC and its approximate ingestion time was 22:22:46.925 UTC, a difference of 266.768 seconds. No partial error was reported. AzureDiagnostics returned zero matching audit records in the separate seven-day check.

This explains the zero-event portal screenshot taken at 22:19:37.780 UTC for the later VaultGet. The record's ingestion timestamp is after that check. The original 18:36:13 UTC probe is still unobserved, and its individual delivery status remains unknown. Azure readback confirmed one diagnostic setting with Dedicated, AuditEvent and the correct workspace. The AZKVAuditLogs table reported Succeeded and Analytics. No default workspace DCR or workspace daily cap was found.

~~~kusto
let startUtc = datetime(2026-12-27T18:36:13Z);
AZKVAuditLogs
| where TimeGenerated >= startUtc
| where _ResourceId endswith "/vaults/kv-cdir-example-weu"
| summarize Events = count(), LatestEventUtc = max(TimeGenerated),
    LatestIngestedUtc = max(ingestion_time())
    by OperationName, ResultType, HttpStatusCode
| order by LatestEventUtc desc
~~~

The reviewed VaultGet portal capture was moved unchanged into this evidence directory. In Security Logs it shows two VaultGet events for the lab vault, grouped as Success and HTTP 200. The latest event time is 2026-12-27 22:23:31.736 UTC and the latest ingestion time in the group is 2026-12-27 22:25:02.737 UTC. These are separate group maxima. The earlier API snapshot reported one event, and the earlier zero-event portal screenshot is retained as a distinct observation. The portal capture contains aggregate fields and no caller or request identifiers.

T-21 remains open for data-plane acceptance. At the time of this audit recheck, the vault had public network access disabled and no private endpoint connections. The private network deployment is recorded below. Data-plane validation still needs a private client and authorized lab identities with and without secret-read access. Attempt SecretGet against the same disposable dummy secret using both identities over the same network path. Verify a successful request and an RBAC-denied request in AZKVAuditLogs. A network denial does not demonstrate the RBAC outcome. No Azure resource or configuration change was made during this follow-up.

## Terraform preparation for the private SecretGet test

Read-only network and provider inventory on 2026-12-27 found a suitable Corp spoke, but no running or deallocated VMs listed in the scoped Corp, Connectivity or Security subscriptions. Corp has vnet-alz-corp-prod-weu in West Europe with Azure-provided DNS, an empty snet-workload client subnet and snet-private-endpoints already hosting the Project 01 Blob endpoint. The Project 01 NSGs allow HTTPS from the workload subnet to the private endpoint subnet. No Key Vault private DNS zone was found in the accessible Corp and Connectivity scopes. Security has no VNet, and the vault has no private endpoint connection and disables public network access. The vault advertised the vault Private Link group.

The Phase 02 stack now includes the azurerm.corp alias and read-only data sources for the existing VNet and both subnets. The local Corp subscription input is Git-ignored. Terraform fmt, validate and the read-only plan passed against AzureRM 5.0.0. The baseline plan reported no changes. Project 01 continues to own the spoke, subnets, network security groups and Blob endpoint.

### Proposed Terraform ownership

Keep the new private endpoint, zone, VNet link and temporary test compute in Corp. Keep the existing vault and any test Key Vault role assignments scoped to the lab vault in Security. Define a new private DNS zone only for this lab, link only the Corp spoke, and let the endpoint DNS zone group create its A record. Existing Corp infrastructure is referenced through data sources.

| Resource address | Proposed configuration |
|---|---|
| azurerm_private_dns_zone.lab_vault | Corp alias, privatelink.vaultcore.azure.net, existing Corp VNet resource group |
| azurerm_private_dns_zone_virtual_network_link.lab_vault_corp | Corp alias, link-corp-cdir-keyvault, new zone ID, existing Corp VNet ID, registration disabled |
| azurerm_private_endpoint.lab_vault | Corp alias, pe-cdir-kv-lab-weu, existing Corp private endpoint subnet, lab vault ID in Security, group vault, new Key Vault private DNS zone group |

The initial managed-resource plan should contain those three creations only. Approve Terraform apply separately. For cross-subscription Private Link, Microsoft documents Microsoft.Network registration on both sides and the target provider where applicable. Microsoft.Network is registered in Corp and was NotRegistered in Security. Any required registration in Security is a separate approved Azure change. Verify the deployment principal has permission to create the endpoint and approve the connection on the lab vault. See [cross-subscription Private Link](https://learn.microsoft.com/en-us/azure/private-link/how-to-approve-private-link-cross-subscription), [Key Vault Private Link](https://learn.microsoft.com/azure/key-vault/general/private-link-service) and [AzureRM Private Endpoint](https://registry.terraform.io/providers/hashicorp/azurerm/5.0.0/docs/resources/private_endpoint).

### Test client and costs

No reusable VM was found. A later plan can add a short-lived Linux client on snet-workload without a public IP or inbound SSH, using the existing Project 01 validation pattern. Verify DNS resolves the vault to the private endpoint and HTTPS is reachable via that endpoint. Use two lab managed identities and grant Key Vault Secrets User only to the positive identity. Define and approve the disposable dummy-secret setup separately. Keep the secret value and any access token out of Terraform state, boot output and evidence. Check the same dummy secret over the same private path for HTTP 200 and a separate RBAC 403, then review cleanup of temporary access and infrastructure.

The public EUR retail lookup showed roughly EUR 0.09/hour for the previously used Linux D2ls v6 compute SKU and EUR 0.455768 for the first Private DNS zone pricing tier, which Microsoft describes as a monthly zone charge. Disk, DNS requests and Private Endpoint traffic or runtime are separate meters. The lookup did not isolate the applicable standard endpoint price. Confirm that rate in the Azure Pricing Calculator before authorizing deployment. Even a stopped test VM leaves a provisioned endpoint billable. Corp charges are outside the Security EUR 5 budget. No resources were created. See [Private Link pricing](https://azure.microsoft.com/en-us/pricing/details/private-link/), [Azure DNS pricing](https://azure.microsoft.com/en-us/pricing/details/dns/) and [T-23](../T-23-phase-02-cost-review/README.md).

No screenshot is needed for these local reference lookups. After separate approval and deployment, capture the approved private endpoint connection, the client-side private DNS resolution with addresses masked as needed, and the aggregated SecretGet outcomes. T-21 remains open for those tests.

### Private connectivity plan verification

The three resources are defined in key_vault_private_access.tf. Terraform formatting and validation passed. The saved plan showed exactly three creations and zero updates or deletions. The plan was inspected to confirm that all three resources use the Corp provider alias, the VNet link points to the existing Corp spoke, and the new endpoint uses the existing private endpoint subnet and targets the Security lab vault group vault. The private DNS zone group links the endpoint to the new Key Vault zone.

Azure was refreshed read-only. No apply or resource provider registration was executed. Deployment, connection approval and DNS validation remain pending.

### Approved Private Link deployment

The owner separately approved Microsoft.Network registration in Security and apply of the three previously reviewed Corp resources. Microsoft.Network reported Registered in both Security and Corp before apply. Formatting and validation passed. The regenerated saved plan contained exactly three additions. Apply reported three added, zero changed and zero destroyed.

| Readback | Result |
|---|---|
| Private Endpoint pe-cdir-kv-lab-weu | Provisioning Succeeded. Connection Approved for the vault subresource. |
| Security vault connection | One matching connection. Status Approved and provisioning Succeeded. Public network access remained Disabled. |
| Private DNS link link-corp-cdir-keyvault | Link state Completed and provisioning Succeeded. Automatic registration disabled. |
| Private DNS A record | The lab vault A record points to the Private Endpoint NIC private IP. |
| Remote Terraform state | All three addresses present. Post-apply plan returned no changes, exit code 0. |

This verifies the deployed configuration. DNS resolution and HTTPS from an actual private client were not exercised. No test VM, test identity, access grant or dummy secret was created. T-21 remains open for the client and SecretGet checks.

| File | Show |
|---|---|
| 07-key-vault-private-endpoint-approved.png | Reviewed. Vault Networking shows pe-cdir-kv-lab-weu, the vault subresource and connection status Approved. |
| 08-key-vault-private-dns-zone-and-link.png | Reviewed. The private DNS zone shows link-corp-cdir-keyvault in Completed state for the Corp spoke, with auto-registration and fallback to internet disabled. The A record match is covered by the Azure readback above. |

Both portal captures were already in this evidence directory and were reviewed in place. The owner-supplied mask was preserved. No additional A-record screenshot is required for the configuration check because the ARM readback verified its match with the endpoint NIC. Actual private-client DNS resolution, HTTPS and SecretGet remain open.

### Temporary private client preparation

The opt-in Terraform configuration in key_vault_probe.tf defines a short-lived Linux VM, one private NIC, two user-assigned managed identities and one Key Vault Secrets User assignment. The VM uses the existing Corp workload subnet with no public IP. The assignment is scoped to the named cdir-t21-probe dummy secret and applies only to the reader identity. The comparison identity has no Vault role in this configuration. No new network rule or provider registration is included.

The default enable_key_vault_probe value is false. The ignored .terraform/key-vault-probe.tfvars file sets the flag explicitly and uses the existing lab RSA public key. It contains no private key, secret value or token. Before applying the opt-in plan, separately approve and create the disposable dummy secret at that name. Microsoft documents deployment as a Key Vault ARM child resource. Use an authorized secure input and leave the dummy value outside Terraform files, state and evidence. See [ARM secret handling](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/scenarios-secrets) and [Key Vault RBAC scopes](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide).

On boot, the probe compares DNS resolution with the endpoint private address and verifies TLS to the vault hostname. It then requests distinct managed identity tokens and tries the same SecretGet with each. On success it discards the response body. The serial log records only UTC timestamps, status, an allowlisted error reason and the pass or fail marker. A passing run requires HTTP 200 for the reader and HTTP 403 with ForbiddenByRbac for the comparison identity. The bounded retries allow for identity and access propagation. See [Get Secret](https://learn.microsoft.com/en-us/rest/api/keyvault/secrets/get-secret/get-secret).

Formatting and Terraform validation passed. A rendered sample of the boot probe passed a Python syntax check. The live opt-in plan failed before resource evaluation. A read-only HEAD request to the existing state blob reproduced HTTP 403 AuthorizationFailure. ARM reported an IP allowlist with default Deny, and the active identity has Storage Blob Data Contributor listed at the state container scope. Network allowlist membership was not confirmed. No Azure resource or configuration change was made. The same signed blob check returned HTTP 200 on 2026-12-28 at 07:26:30 UTC. No firewall change was made by the operator during this recheck. The opt-in plan was then run with:

~~~powershell
terraform plan -input=false -var-file='.terraform/key-vault-probe.tfvars'
~~~

The inspected live plan contained five creations and zero changes or deletions. It verified the private Corp NIC, temporary VM with both managed identities, and a single Key Vault Secrets User assignment in Security for the reader identity, scoped to cdir-t21-probe. No role for the comparison identity and no other managed changes were planned. No apply was performed. After a separately approved deployment, keep using the opt-in inputs during verification until a reviewed cleanup plan removes the temporary compute and grant.

| File | Show after deployment |
|---|---|
| 09-key-vault-private-client-probe.png | Reviewed. Sanitized VM probe output shows the private DNS match, TLS verification, reader HTTP 200, comparison HTTP 403 with ForbiddenByRbac and the pass marker. |
| 06-key-vault-secret-access-results.png | Reviewed. Security Logs shows both aggregated SecretGet outcomes with UTC timestamps, HTTP status and IsRbacAuthorized. |

Capture only the sanitized probe lines and aggregate Log Analytics results. See the approved deployment and runtime evidence below.

### Approved private client deployment and runtime test

On 2026-12-28 the owner approved the disposable dummy secret and the opt-in apply. ARM verified the enabled cdir-t21-probe secret with an expiry of 2026-12-29 07:29:33 UTC. Its value was never stored in Terraform or emitted. The fresh reviewed plan contained five additions and no updates or deletions. The apply added the private NIC, VM, two identities and one secret-scoped role assignment. Azure returned VM provisioning Succeeded, both user-assigned identities and no public IP on the NIC. The opt-in post-apply plan reported no changes.

The [sanitized boot diagnostic output](09-key-vault-private-client-probe.txt) shows that the vault DNS name resolved to the expected endpoint, TLS verification succeeded, the reader received HTTP 200 and the comparison identity received HTTP 403 with ForbiddenByRbac. The SecretGet runtime test passed at 07:32:22 UTC. Firewall settings were unchanged. The VM, identities, role assignment and dummy secret remain provisioned pending approved cleanup. Do not retain paid compute simply to wait for log delivery.

### SecretGet ingestion and screenshots

The Security workspace query at 07:33:28 UTC returned no matching audit rows. At 07:35:35 UTC on 2026-12-28 it returned both expected rows for the approved dummy secret, without a partial error.

| Operation | HTTP status | IsRbacAuthorized | Event UTC | Rows |
|---|---:|---|---|---:|
| SecretGet | 200 | true | 2026-12-28 07:32:22.196 | 1 |
| SecretGet | 403 | false | 2026-12-28 07:32:22.774 | 1 |

IsAddressAuthorized was empty for both records. The private DNS and TLS checks and the explicit ForbiddenByRbac returned to the VM provide independent network and denial evidence. Neither the VM boot evidence nor the Log Analytics output includes a secret value, token or caller identifiers.

Run the following in Security Logs to capture the aggregate evidence:

~~~kusto
let startUtc = datetime(2026-12-28T07:30:26Z);
AZKVAuditLogs
| where TimeGenerated >= startUtc
| where _ResourceId endswith "/vaults/kv-cdir-example-weu"
| where OperationName =~ "SecretGet"
| where extract(@"(?i)/secrets/([^/?]+)", 1, RequestUri) =~ "cdir-t21-probe"
| summarize Events = count(), FirstEventUtc = min(TimeGenerated),
    LastEventUtc = max(TimeGenerated)
    by OperationName, HttpStatusCode, IsRbacAuthorized, IsAddressAuthorized
| order by HttpStatusCode asc
~~~

For the boot-log capture in Windows PowerShell, decode the Azure CLI JSON string before filtering. The verified text evidence above also contains these three lines.

~~~powershell
$raw = az vm boot-diagnostics get-boot-log --subscription sub-workload-corp-prod --resource-group rg-alz-corp-prod-weu --name vm-cdir-kv-probe-weu --output json
if ($LASTEXITCODE -ne 0 -or -not $raw) { throw 'Boot log could not be read.' }
$json = $raw -join [Environment]::NewLine
try { $boot = ('{"log":' + $json + '}') | ConvertFrom-Json -ErrorAction Stop }
catch { throw 'Boot log was not returned as JSON.' }
$pattern = 'CDIR_KV_PROBE [0-9T:+-]+ (?:dns_endpoint_match=true https_tls_verified=true|reader_http=\d{3} reader_reason=\w+ denied_http=\d{3} denied_reason=\w+|result=(?:pass|private_dns_or_https_failed|expected_rbac_outcomes_not_observed))'
$lines = [regex]::Matches($boot.log, $pattern) | ForEach-Object { $_.Value } | Select-Object -Unique
if (-not $lines) { throw 'No probe status lines were found.' }
$lines
~~~

The reviewed Security Logs capture shows one event for each outcome and matches the UTC timestamps, HTTP codes and RBAC flags above. The reviewed PowerShell capture shows the three lines from the sanitized text evidence, including the private DNS match, TLS verification and explicit ForbiddenByRbac response. The PowerShell prompt shows the local Windows profile name. Both images were already filed under their final names and were kept byte-for-byte, including the supplied vault-name mask. No Azure operations were performed during screenshot review.

### Approved cleanup

On 2026-12-28 the owner approved removing the five temporary Terraform resources and soft-deleting the dummy secret. The saved plan set `enable_key_vault_probe=false` and contained zero additions, zero updates and five deletions. The only deletions were the VM, NIC, two user-assigned managed identities and secret-scoped Key Vault Secrets User assignment. The vault, audit setting, Private Endpoint, DNS zone and VNet link had no planned changes.

The apply reported zero added, zero changed and five destroyed. The temporary resource addresses are absent from remote state, the VM OS disk was absent in Azure and the follow-up plan returned no changes. Azure readback confirmed Private Endpoint provisioning Succeeded, connection Approved, VNet link Completed and the private DNS A record still matching the endpoint NIC. No firewall changes were made.

Key Vault returned ForbiddenByRbac for the separate deletion of `cdir-t21-probe`. ARM metadata at 07:44:40 UTC still showed the secret enabled. The operation requires a principal with Key Vault data-plane permission to delete this secret. No access grant or purge was performed. See [Key Vault secret delete](https://learn.microsoft.com/en-us/cli/azure/keyvault/secret#az-keyvault-secret-delete).

The owner then approved a temporary deletion grant for `cdir-t21-probe`. The custom role exposed only `Microsoft.KeyVault/vaults/secrets/delete` and was assigned only at that secret scope. After RBAC propagation, Key Vault rejected the request from the operator's network path. The vault still reported public network access Disabled. Both the temporary assignment and its custom role definition were deleted and verified absent. The follow-up ARM read at 08:02:22 UTC showed the secret still enabled. The Corp lab resource group contained zero VMs. The remaining soft delete needs a client that can reach the existing private endpoint. No firewall change or purge was performed.

| File | Capture |
|---|---|
| 10-key-vault-probe-cleanup.png | Reviewed. The three lines show five planned destroys, five completed destroys and a follow-up plan with no changes. The screenshot was already filed under its final name and was kept byte-for-byte. The capture contains no profile path, resource IDs or account details. |
| 11-key-vault-probe-secret-soft-delete.png | Reviewed. The capture matches all eight lines of [sanitized evidence 11](11-key-vault-probe-secret-soft-delete.txt), including the private DNS and TLS checks, HTTP 200 with deletion time 2026-12-28 08:13:27 UTC, and the absence of the active secret and temporary resources. The image was already present under its final name and was kept byte-for-byte. |

Run this in the Phase 02 Terraform stack to retrieve the three existing cleanup summaries for capture 10:

~~~powershell
Get-Content .terraform/t21-cleanup-plan.log,
  .terraform/t21-cleanup-apply.log,
  .terraform/t21-cleanup-post-plan.log |
  Where-Object { $_ -match '^(Plan: 0 to add|Apply complete! Resources:|No changes\.)' }
~~~

### Private path for the remaining soft delete

The read-only inventory found no VMs, scale sets, Bastion hosts, VPN or ExpressRoute gateways, DNS resolvers or VNet-capable application hosts among the resource types checked in the Corp, Connectivity and Security subscriptions. The Corp-to-hub peering is connected with use of remote gateways disabled. Azure still reports the vault Private Endpoint connection as Approved and the Corp DNS link as Completed. The private DNS A record matches the endpoint NIC address.

Use an existing authorized client with a route into the Corp spoke if one becomes available. From that client, verify that the vault hostname resolves to the endpoint NIC address and that HTTPS reaches Key Vault over the private path. Then grant only the delete data action at the `cdir-t21-probe` scope, use the Key Vault data-plane Delete Secret operation and keep its recovery metadata as the soft-delete evidence. Remove and verify the removal of both the temporary assignment and its custom role definition after the attempt. A short-lived client VM on the existing Corp workload subnet can provide the same private path after separate approval. This review changed no Azure resources. See [Key Vault Private Link diagnostics](https://learn.microsoft.com/azure/key-vault/general/private-link-diagnostics) and [Delete Secret](https://learn.microsoft.com/rest/api/keyvault/secrets/delete-secret/delete-secret).

### Private soft delete completed

The owner approved a short-lived VM in the existing Corp workload subnet. A one-off ARM deployment created the VM, private NIC and OS disk without a public IP or network rule changes. Its system-assigned managed identity received a custom role with only `Microsoft.KeyVault/vaults/secrets/delete`, assigned at the `cdir-t21-probe` secret scope. The first boot script failed. The corrected script ran on the same VM using Azure Run Command. It checked the vault hostname against the Private Endpoint NIC address and verified TLS with the vault hostname before sending the delete request to that private address.

Key Vault returned HTTP 200 and recovery metadata with a deletion timestamp of 2026-12-28 08:13:27 UTC. A separate ARM read confirmed that the active secret was absent. The temporary role assignment and role definition, VM, NIC and OS disk were all verified absent. The Private Endpoint remained Approved, the DNS link remained Completed and vault public network access remained Disabled. The Terraform stack was unchanged. No purge was performed. [Sanitized soft-delete and cleanup output](11-key-vault-probe-secret-soft-delete.txt)

Two distinct identities attempted SecretGet. One succeeded and the other received HTTP 403.

![Two distinct identities attempted SecretGet. One succeeded and the other received HTTP 403.](screenshots/06-key-vault-secret-access-results.png)

Terraform removed five temporary probe resources. The follow-up plan showed no changes.

![Terraform removed five temporary probe resources. The follow-up plan showed no changes.](screenshots/10-key-vault-probe-cleanup.png)

Readback confirmed soft deletion of the dummy secret and removal of the temporary access and compute resources.

![Readback confirmed soft deletion of the dummy secret and removal of the temporary access and compute resources.](screenshots/11-key-vault-probe-secret-soft-delete.png)
