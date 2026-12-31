# Stack 04 | SOAR automation

**Core deployment verified and cleaned up. Live SOC delivery remains pending.** The [teardown](deployment-plan.md#teardown-and-post-apply-verification) removed ten managed resources. [Phase 07](../../../docs/phase-07.md#offline-evidence) records the offline tests. A future live run requires redeployment, adapter hosting, TLS and the approved SOC destination. The private host and network files (`host.tf`, `network-access.tf`, `firewall.tf`, `bastion.tf`) are an optional live-lab variant and stay disabled by default.

## Terraform bindings

1. Use the existing Security workspace ARM ID as the automation rule's parent. Pass the exact T-05 analytics rule ARM ID from stack 03 as `analytics_rule_id`. The template filters incident creation by that ID and invokes one playbook. Confirm order 100 against the workspace's other automation rules during live review.
2. Use [playbook.definition.json](playbook.definition.json) as the definition of a Consumption Logic App with a system-assigned managed identity. Set the workflow resource state to **Disabled** for the initial rollout. Set `securityWorkspaceId` to the Security workspace ARM ID without a trailing slash and `analyticsRuleId` to the same full ID used by the rule.
3. Bind `$connections.azuresentinel` to the managed Sentinel API connection. Supply `id` (the regional managed API ID), `connectionId`, `connectionName` and `connectionProperties.authentication.type = "ManagedServiceIdentity"` in the workflow parameter value. Give the Microsoft Sentinel service account the Microsoft Sentinel Automation Contributor role scoped to the playbook resource group. Verify the connector's required access for the incident trigger separately. The workflow has no incident write actions.
4. Render [automation-rule.properties.json.tftpl](automation-rule.properties.json.tftpl) with Terraform `templatefile`, passing `analytics_rule_id`, `playbook_resource_id` and `playbook_tenant_id`. Decode the result as the `properties` of the workspace-scoped `Microsoft.SecurityInsights/automationRules@2024-03-01` resource. Allocate a stable rule GUID and reference the Logic App resource directly when binding `playbook_resource_id`.

[Sentinel automation rule schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.securityinsights/2024-03-01/automationrules) · [Sentinel connector schema](https://learn.microsoft.com/en-us/connectors/azuresentinel/) · [Sentinel playbook permissions](https://learn.microsoft.com/en-us/azure/sentinel/automation/run-playbooks)

## Notification adapter

Set `notificationAdapterUri` to the approved HTTPS endpoint and `notificationAdapterAudience` to its Entra audience. Authorize only the playbook identity to submit notifications. The playbook validates the incident structure, exact workspace and T-05 rule membership before calling the adapter. The POST contains only `IncidentReference` (the Sentinel incident number), `Severity`, `CreatedUtc` and `Detection`. The lowercased incident ARM ID is sent separately as the `Idempotency-Key` header.

| Adapter response | Required semantics |
| --- | --- |
| HTTP 202 | The adapter durably accepted the notification for delivery. Verify recipient receipt separately. |
| HTTP 204 | The adapter has an existing durable acceptance for this key and did not enqueue a duplicate. |
| HTTP error, timeout or other acknowledgement | The playbook fails for manual review. Check delivery state before replay. |

[notification_adapter.py](notification_adapter.py) exposes a WSGI `POST /notifications` endpoint. Construct `NotificationApp(NotificationAdapter(database, security_workspace_id, deliver), playbook_identity)` in the hosting process. The host must validate the Entra token's signature, issuer, tenant and audience, then set the trusted WSGI `REMOTE_USER` to the verified playbook identity. The app ignores identity headers supplied by the caller. It can use `HttpsDelivery` with an approved HTTPS destination or an injected delivery client with the same response contract. Agree with the destination owner on what its successful acknowledgement guarantees.

Put the SQLite file on protected, persistent local storage outside the checkout. All workers must use the same file on one host. Use a single host for the lab deployment. Independent files across replicas would allow duplicate sends. Keep acceptance records for the full replay window, including workflow resubmissions. Provision and verify the persistent mount before opening the adapter. Keep database contents out of Git and public evidence.

The incident key is unique in SQLite. The adapter commits the claim before sending and records the attempt before each downstream request. An accepted replay returns HTTP 204. Pending or manual-review records return HTTP 409 with zero additional delivery attempts. A lost response, interrupted process or failed final database write can leave a claim pending. The operator should check the downstream delivery state using the same incident key before any recovery action. Pending claims never expire into automatic delivery. The database stores the incident key, incident reference, attempt count, status, sanitized reason and last update time.

The playbook makes one synchronous call with automatic retries disabled. The adapter only retries HTTP 429 when the downstream contract guarantees that the request was not accepted and `retry_confirmed_429` has explicitly been enabled. It honors valid `Retry-After` within the configured wait budget and caps total attempts at three. Other failures, ambiguous responses and delays outside the budget go to manual review.

Wire failed Logic App runs and unresolved adapter records to protected monitoring before activation. Operators can review `Pending` and `ManualReview` records in the restricted database ordered by `updated_utc`. Keep trigger data in restricted run history and use sanitized outcome codes and the run reference for operational evidence.

## Host preparation

The [host deployment guide](host/README.md) contains the Entra API registration, single-VM service, mounted disk and SOC endpoint configuration. The host-to-SOC path passed offline tests with a mocked HTTPS target. Live identity, disk and recipient checks remain pending.

## Offline and live checks

From the repository root:

```powershell
pwsh -NoProfile -File tests/automation/Test-SoarTemplates.ps1
pwsh -NoProfile -File tests/automation/Simulate-SoarNotification.ps1
python -B tests/automation/test_notification_adapter.py -v
```

The first command renders the rule with Terraform in an empty temporary directory and checks the local workflow wiring. The second runs the existing notification decision model with an in-memory adapter. The Python suite passed 11 tests using temporary SQLite files and simulated downstream responses. It verified a successful acknowledgement, replay after process exit, a concurrent claim, process interruption, a failed acknowledgement write, HTTP 403, timeout, HTTP 500, and the 429 retry policy. The Entra authentication host, Azure connector binding and real recipient receipt remain open for live acceptance.

Use the [live acceptance runbook](live-acceptance.md) for deployment, Entra token validation, SOC receipt, replay, failure handling and rollback. The live acceptance tests are pending.
