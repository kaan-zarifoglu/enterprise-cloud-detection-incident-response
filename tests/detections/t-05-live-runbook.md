# T-05 | Live validation runbook

**Status:** Live execution is blocked on an approved private client path. The current network and client state were verified on 2026-12-29.

See the private client deployment requirements for the network ownership boundary, Entra eligibility checks, exact secret permissions and current cost estimate.

The [dummy-secret and RBAC procedure](t-05-dummy-secret-and-rbac.md) records the proposed custodian, the exact grant commands and the secret-specific cleanup checks for an approved live run.

The final preflight records the joint Terraform review and the execution order across both stacks.

## Readiness and approval

The 2026-12-28 12:36 UTC readback confirmed the lab vault is in the expected tenant, uses Azure RBAC, has public access disabled, has one approved Private Endpoint and retains soft-deleted objects for seven days. The Corp workload subnet reported default outbound access disabled, with no NAT gateway or route table attached. The inventory found no VM or scale set in Corp and no Bastion or private-access gateway of the checked types in Corp or Connectivity. The queried operator had allow patterns for role assignment write and delete at the vault. The response showed no allow pattern for the operator's secret set or secret delete data actions. Verify the effective access of the actual execution identities at the approved scope.

| Before the timed run | Required decision or check |
| --- | --- |
| Client access | Prefer an existing approved client with a route into Corp and interactive authentication. If none is available, review a temporary Linux VM with no public IP, an isolated test subnet, same-VNet Azure Bastion Developer access in West Europe, and explicit outbound connectivity for Entra sign-in. Bastion supplies the interactive SSH path. The VM also needs authorized egress. Approve and cost the VM, storage and egress for the proposed lifetime before provisioning. |
| Private connectivity | From the chosen client, verify the vault's normal hostname resolves to the existing Private Endpoint address and that TLS validates on port 443. Verify outbound Entra sign-in and the Azure CLI dependencies. Keep the existing vault firewall and private route in service. |
| Identities | The T-02 pilot is the interactive user, grant recipient and secret caller. Use a separate approved administrator to grant and revoke. Assign secret preparation and deletion to an authorized custodian with a private network path. Verify all necessary permissions and the ability to revoke or delete before starting. |
| Authentication | Use an isolated CLI profile and a fresh interactive pilot sign-in with MFA as required. Prefer the normal browser flow where the client supports it. A headless client's device-code flow requires explicit tenant policy allowance. Stop if Conditional Access or client egress prevents an approved sign-in. |
| Dummy secret | Use a unique, disposable name such as `cdir-t05-<utc-run-id>`, an inert value and a short expiry. Create it before the timed window through the approved custodian path. Verify its active metadata without exporting the value. The T-21 dummy name was soft-deleted and can remain reserved through its retention period. |
| Grant | Plan a direct `Key Vault Secrets User` assignment to the pilot object ID at the **exact versionless dummy secret ARM scope**. Record the unique assignment resource ID for cleanup. Verify the intended grant is absent and review inherited and group access first. Use the same secret name in the grant, read and renderer. |

Use the existing T-05 KQL, state and routing boundaries. If Terraform is used for temporary infrastructure, review creation and cleanup plans before execution. Agree on a hard lifetime for temporary compute, connectivity and access. The Security EUR 5 budget covers Security subscription spend, so include any Corp client or egress charges in the separate lab cost check. [Bastion SKU availability](https://learn.microsoft.com/en-us/azure/bastion/bastion-sku-comparison), [Azure outbound connectivity](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access), [Azure CLI interactive sign-in](https://learn.microsoft.com/en-us/cli/azure/authenticate-azure-cli-interactively), [Key Vault RBAC](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide), [soft-delete and name reuse](https://learn.microsoft.com/en-us/azure/key-vault/general/key-vault-recovery)

### Current private path check

On **2026-12-29 at 15:35–15:39 UTC**, the approved Private Endpoint and linked private DNS record matched at `10.20.2.5`. Vault public access was disabled. The endpoint NSG permitted TCP 443 from the existing Corp workload subnet `10.20.1.0/24`. Azure showed no NIC in that subnet, disabled default outbound access, and no associated NAT gateway or route table. The scoped Hub inventory showed no existing firewall, NAT gateway, route table or VM candidate. The current workstation did not resolve the public vault hostname to the approved Private Endpoint IP.

The dedicated T-05 client remote state contained zero managed instances. The deployment guard kept provisioning disabled, the reserved `10.20.3.0/28` test subnet was absent and the temporary Project 01 rule was absent. The preferred path is an existing approved client or owner-provided managed Egress. Before opening the lab run, verify the client identifier, approved Entra and HTTPS reachability, private DNS and TCP 443 to the Vault, pilot and custodian sign-in, and authority to clean up. A new paid Hub deployment requires its own approved scope and budget.

### Client selection with the existing endpoint policy

The read-only refresh on **2026-12-29 at 17:35 UTC** confirmed that the approved private endpoint still resolves inside Corp to `10.20.2.5`. The current workstation did not resolve the vault hostname to that address. The existing inbound TCP 443 allowance covers the Corp workload subnet `10.20.1.0/24`. Azure still showed zero NICs in that subnet, disabled default outbound access, no associated NAT gateway or route table, and no existing egress candidate of the checked types in the Connectivity Hub. The separate planned T-05 client subnet was absent. T-05 remained disabled and the temporary Project 01 rule remained absent.

With that rule off, use an approved client whose effective source is covered by the existing Vault allowance and whose outbound HTTPS to Microsoft Entra is approved. A client on `10.20.1.0/24` is the documented network candidate. A client in the planned `10.20.3.0/28` needs a separately approved private Vault path even if its Entra egress is resolved. Before provisioning or starting the timed test, establish the exact client or source subnet, the authorized HTTPS egress method, and the owner for access and cleanup. From that client, confirm Entra sign-in and private DNS and TLS to the Vault.

The [private client stack](../../terraform/stacks/03-t05-private-client/README.md) documents the Bastion and HTTPS rules required at the shared workload NSG and the proxy inputs.

## Timed execution after approval

Use UTC on both consoles. A run observer records time, alias, operation, status and sanitized outcome. Start the operator timer when the pilot successfully signs in. Existing log ingestion can lag, so execute in order and verify the authoritative event timestamps afterward. The 30-minute threshold applies from the successful interactive sign-in event to the successful `SecretGet` event.

| Target | Owner | Step and expected observation |
| --- | --- | --- |
| T+00 | Pilot | Start a fresh interactive Azure CLI sign-in to the lab tenant from the approved client. Complete MFA if prompted. Verify the session is the approved pilot user and tenant. Record sign-in time and keep this user session for both reads. |
| T+00–03 | Pilot | Attempt `SecretGet` on the active dummy secret through the private endpoint. Expect HTTP 403 with `ForbiddenByRbac`. Verify private DNS and TLS independently. Stop before granting if the read succeeds, the identity is wrong, or the denial reason is inconclusive. |
| T+03–05 | Granting administrator | Assign built-in `Key Vault Secrets User` at the single dummy secret scope. Use the approved pilot's object ID and principal type `User`. Record the assignment ID, scope and UTC completion and confirm the exact assignment in ARM. |
| By T+25 | Pilot | Retry the same `SecretGet` at a bounded interval, such as once per minute, until the first HTTP 200. Preserve only status, UTC time and a narrowly scoped error code for failures. Keep secret payloads, tokens and raw request data out of output. Start revocation immediately after the first success. |
| At T+25 if no HTTP 200 | Granting administrator | Revoke the grant and mark the attempt inconclusive. Start a new run only after successful cleanup and approval. The five-minute buffer allows for clock differences and avoids extending privileged access just to reach the detection threshold. |

Use the same pilot's CLI session for the data-plane read. An approved client can request the Key Vault token in memory and discard the response body. If using `az keyvault secret show`, set `--output none --only-show-errors`, keep diagnostics off, and verify HTTP status and denial reason against audit and client evidence. RBAC changes can take up to 10 minutes to take effect. Any extra interactive authentication produces another event to account for in validation. [Key Vault secret CLI](https://learn.microsoft.com/en-us/cli/azure/keyvault/secret#az-keyvault-secret-show), [RBAC change propagation](https://learn.microsoft.com/en-us/azure/role-based-access-control/troubleshooting)

## Negative controls and acceptance

| Control | Expected evidence |
| --- | --- |
| Pre-grant read by the same pilot | HTTP 403 with `ForbiddenByRbac` while the dummy secret is active and the private path works. The early read is absent from the success signal. The pre-grant slice contains no complete sequence. |
| Post-revocation read by the same pilot | Before deleting the dummy secret, repeat the read after revocation propagates. Verify HTTP 403 with `ForbiddenByRbac` and that the specific denied event does not enter the success set. An earlier valid chain can remain visible in historical queries. |
| Identity, vault, order, time and failure isolation | Reuse the versioned T-05 fixture for independently varied recipient, caller, tenant, vault, secret, order, 30-minute boundary, failed operations and missing fields. These controls need no extra live role grants, vaults or intentional failed sign-ins. |

After ingestion, run T-02, T-03 and T-04 individually for the run, then render T-05 from Security Logs using an interval that includes the initial sign-in, grant request and completion, and the reads. Verify the precise event references and timestamps. A live positive requires `SignInUtc < GrantUtc < ReadUtc`, elapsed time `<= 30m`, same tenant, same pilot object ID across sign-in, recipient and caller, separate administrator actor, exact secret scope and HTTP 200. The independent T-04 source check must show both denied events for their controls to pass. Timeouts, missing rows, ambiguous identity or missing audit fields leave the affected checks open. Wait for delayed ingestion after revocation and cleanup.

## Scheduled alert and incident evidence

Before activating T-05 for an approved live run, render the scheduled query with the unique dummy-secret name and verify a zero-match interactive preflight. Confirm the five-minute cadence, 70-minute query period and incident creation setting. Record the UTC deadline for deactivation separately from the grant deadline.

For a successful read at time `ReadUtc`, calculate `bin(ReadUtc, 5m) + 25m`. The current renderer selects that read slice when the query's clock enters this five-minute bucket. For example, a read at 15:07:12 UTC belongs to the 15:05–15:10 slice selected at the 15:30 boundary. Allow for scheduler dispatch and telemetry delay in the approved observation window. Revoke the grant immediately after the HTTP 200, even though the rule will evaluate the read later. The 30-minute detection threshold still ends at the read.

Record each item independently:

| Evidence | Acceptance |
| --- | --- |
| Source chain | The actual T-02 sign-in, T-03 grant and T-04 HTTP 200 satisfy the identity, tenant, scope, order and 30-minute contract. The two HTTP 403 events stay outside the success set. |
| Scheduled run | In `SentinelHealth`, identify the scheduled T-05 run that evaluated the expected read slice. Record the status, UTC time, query result count and alert count. For the one-run test, expect one matching sequence and one alert. Review any duplicate or extra result against the underlying event references. |
| Alert | Record the alert time and retain its ID privately for correlation. Verify that it belongs to T-05 and contains the pilot Account and lab Vault AzureResource entities. |
| Incident | Verify that the Sentinel incident contains that exact alert. Record its creation time, severity and published evidence alias. |
| Cleanup | Confirm the rule returns to disabled, the temporary pilot and custodian grants are absent, the dummy secret is soft-deleted, and any test infrastructure is removed according to its authorized plan. |

Run, alert and incident evidence are distinct from the interactive query result. Use the [Sentinel runtime queries](t-05-sentinel-runtime.md) and record delayed or missing evidence explicitly.

## Cleanup

1. Revoke the test-created role assignment by its recorded resource ID on success, failure, cancellation or timeout. Verify absence by ARM readback and check there are no other test-created assignments. Leave pre-existing role assignments in place.
2. While the dummy secret is active, wait a bounded time for the post-revocation read to return RBAC 403. If it stays readable or the client is unavailable, record the control as unresolved and have the custodian soft-delete the dummy secret immediately. Keep any unrelated secret untouched.
3. Use the custodian's approved private path to soft-delete the dummy secret and verify that the active secret is gone and the recovery record exists. Preserve the recovery record through retention. Remove any run-specific custodian grants or custom definitions authorized solely for this test.
4. Close the pilot session and remove its isolated local token cache. Remove any temporary VM, NIC, disk, access host, subnet, NAT or other resources created solely for the test. Verify deletion and the original Private Endpoint, DNS link, vault configuration and diagnostic route. If a rollback step fails, record the exact resource and have the authorized owner resolve it before closing the run.
5. Add aggregate counts, UTC times, consistent actor and caller aliases, role name, scope type, outcome and cleanup verification to the [evidence record](../../evidence/T-05-identity-to-secret/README.md). Keep raw identity and resource IDs, event references, tokens, URIs and values outside the published record. T-06 remains reserved for the later incident-response exercise.
