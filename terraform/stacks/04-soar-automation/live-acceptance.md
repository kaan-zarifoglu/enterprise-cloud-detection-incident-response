# Stack 04 | Live acceptance runbook

**Live acceptance is pending.** The initial core deployment was verified and [removed](deployment-plan.md#teardown-and-post-apply-verification). A future live run starts with an approved redeployment. [Phase 07](../../../docs/phase-07.md#offline-evidence) contains the offline results.

## Before the change window

- Record the change reference, UTC window, deployment operator, Sentinel operator, SOC recipient and rollback owner in the protected change record. Confirm the approved lab Security workspace, exact T-05 rule, playbook resource group, test destination and disposition of the VM, disk and logs after the window.
- Agree with the SOC recipient on the success fixture and the receipt deadline. Assign a second disposable fixture for the failure test if an approved isolated route can explicitly reject it. Record any test that lacks a safe fixture as pending.
- Verify that the [T-05 live runbook](../../../tests/detections/t-05-live-runbook.md) has its own authorization and prerequisites, including the private client path. The automatic SOAR verdict requires an incident actually attributed to the deployed T-05 analytics rule. A manually created incident can support a negative control.
- Capture the original enabled states of the T-05 analytics rule, SOAR automation rule and Logic App. Record the deployed version, connector, allowlists, role assignments, DNS records, gateway route and Terraform inventory. Record absent resources as absent. Keep actual identifiers, plans and raw records in the protected change record.

The [SOAR core plan](deployment-plan.md) is the default infrastructure review. The optional [host network](network-access.tf) is a separate choice for an end-to-end live run when an adapter endpoint and SOC destination have been approved.

## 1. Deploy with automation disabled

1. Review the owner's Terraform changes and saved plan. Confirm the intended tenant, subscription, state and exact resource scope. Keep the T-05 analytics rule at baseline, and deploy the Stack 04 automation rule and playbook disabled. Stop if the plan includes unexplained changes or deletion of shared resources or the persistent data disk. [Stack 04 templates](README.md)
2. Prepare the Entra API registration, single-tenant v2 token configuration and `Notifications.Submit` application role. Assign that role to the Logic App managed identity only. Record its client and object IDs privately. Configure the Sentinel API connection and its permissions separately from the adapter role. Verify the exact T-05 rule ARM ID in both templates. [Managed identity in Logic Apps](https://learn.microsoft.com/en-us/azure/logic-apps/authenticate-with-managed-identity) · [Sentinel connector authentication](https://learn.microsoft.com/en-us/azure/sentinel/automation/authenticate-playbooks-to-sentinel)
3. Prepare the single Linux host, attach the managed disk and mount it by UUID. Initialize only a new, verified volume. For reused volumes, confirm the expected SQLite database and restore procedure before starting the service. Check the systemd and Nginx configuration on the host. Read back the disk mount, service state, HTTPS endpoint and restricted log settings. [Host deployment guide](host/README.md)
4. Bind the approved SOC gateway and credential, confirm its durable acknowledgement semantics and leave automatic 429 retries off unless their prerequisites are approved. Configure protected monitoring of failed Logic App runs and unresolved adapter rows. Verify that Nginx and the workflow exclude tokens and credentials from retained evidence.
5. Read back the state of the installed resources. Confirm the automation rule is disabled, its scope is exact and the host reaches only the approved SOC route. The operator and recipient confirm readiness before activation.

## 2. Verify Entra and the trigger

| Check | Procedure | Pass evidence |
| --- | --- | --- |
| Missing token | Before activation, call the approved adapter URL with a harmless empty JSON request and no Authorization header. | HTTP 401 and zero SOC POSTs. |
| Wrong audience or principal | Use an approved test identity and real Entra token in an isolated negative check. Use a token for the wrong audience or from a principal outside the allowlist. Keep tokens out of the console, run exports and evidence. | HTTP 401 for each attempted variant, zero downstream POSTs. Record untested variants as pending. |
| Real positive token | Enable the playbook, then the narrow automation rule. Coordinate the separately approved T-05 run. Let the deployed Logic App HTTP action acquire its own managed-identity token using the configured API audience. Use the resulting T-05 incident to exercise the exact production action. | Sentinel links the new T-05 incident to one playbook run. The HTTP action returns 202, the adapter records one `Accepted` row, and the deployed host accepted the intended managed identity. Record the run reference and status with protected outputs. |
| Out-of-scope trigger | Update the disposable incident after initial delivery and have the Sentinel operator verify an approved unrelated incident, where available. Observe trigger and gateway counts during the agreed window. | No additional invocation from those events and no additional SOC POST. |

Keep token acquisition inside the Logic App for the positive case. A separate caller can verify negative controls. Preserve only redacted metadata and the outcome. An expired token, invalid audience, unexpected principal or unavailable signing keys leaves the live gate open until retested. [Entra access-token validation](https://learn.microsoft.com/en-us/entra/identity-platform/access-tokens)

## 3. Verify receipt, replay and failure

1. Ask the named recipient to confirm arrival in the approved destination. Record the redacted incident reference, recipient confirmation time in UTC, destination alias, protected message or ticket reference, and receipt count. Match the receipt to the Sentinel incident, Logic App run and adapter acknowledgement. HTTP 202 is the adapter acknowledgement. The recipient confirmation completes the receipt check.
2. After the adapter records `Accepted`, restart the service on the same verified volume during the window. Resubmit the original playbook run once if supported. Otherwise, manually invoke the same incident-triggered playbook on the original disposable incident. Verify the immutable incident ID stays the same. Expect a separate Logic App run, HTTP 204, a single accepted database row and the original receipt count of one. A new incident is a separate delivery test.
3. For the failure check, use a second approved eligible incident and an isolated SOC test route that explicitly rejects only that fixture. Do not change the live recipient's route to force the failure. Expect a failed Logic App run, an adapter `ManualReview` row and zero receipts for that fixture. With an explicit downstream 403, expect upstream HTTP 502 and `DownstreamRejected`. Record who saw and reconciled the failure. Leave this check pending if a scoped rejection cannot be arranged.
4. Stop further test sends on any unexpected receipt, duplicate, scope mismatch, missing evidence or ambiguous delivery. Reconcile downstream state before authorizing any replay. Never reset a pending or accepted key to make a test pass.

## 4. Roll back and verify

1. Disable the Stack 04 Sentinel automation rule to stop new invocations. Inspect and account for queued or in-flight Logic App runs. Cancel only approved disposable runs if necessary. A cancellation does not prove that the gateway did not receive a request. Disable the playbook once active work is accounted for. If delivery must stop immediately, block only the dedicated gateway route with the SOC owner and treat any in-flight sends as unresolved.
2. Coordinate restoration of the T-05 analytics rule to its captured baseline. Follow the separate T-05 cleanup for the lab role, dummy secret and temporary client. Read back rule and workflow states and verify there are no new adapter sends after the agreed cutoff. [T-05 cleanup and validation](../../../tests/detections/t-05-live-runbook.md)
3. Reconcile `Pending` and `ManualReview` rows against the gateway ledger. Preserve the SQLite database and a consistent protected backup containing the latest acceptance records. Stop the adapter before removing lab ingress or detaching its disk. Keep the disk or approved recovery artifact for the agreed replay window. Restoring an older copy requires reconciliation before the endpoint accepts requests again.
4. Restore the approved host and Terraform configuration. Revert or remove only run-owned resources and changes authorized in the original plan, including temporary DNS and credentials, connector grants and the managed identity's app-role assignment. Verify shared Sentinel resources and roles by comparing to the captured baseline. Reconcile the final Terraform inventory against Azure readback. Record remaining resources with an owner and disposition.

## Evidence record

Fill this table after the authorized window. Use sanitized references in the repository and keep originals in the protected case.

| Decision | Expected evidence | Live result |
| --- | --- | --- |
| Deployment ready | Reviewed plan, asset readback, mount identity, HTTPS and initial disabled state | Pending |
| Entra and Sentinel trigger | Eligible incident and distinct run references, positive HTTP 202, negative HTTP 401 and scope check | Pending |
| SOC receipt | Recipient confirmation, UTC receipt time, message reference and count of one | Pending |
| Replay and persistence | Same incident after service restart, HTTP 204, no second POST or receipt | Pending |
| Failure monitoring | Scoped rejection, failed run, manual-review record and zero receipt | Pending |
| Rollback | Final rule and playbook states, reconciliation, disk retention and Terraform readback | Pending |

Mark the live exercise complete only after the required evidence is recorded and outstanding checks are explicitly accounted for. No screenshots are required when the protected case already contains equivalent run, receipt and rollback records.
