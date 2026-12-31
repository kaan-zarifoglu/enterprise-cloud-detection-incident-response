# Phase 07 | SOAR notification automation

**Stack 04 core was deployed, verified and removed. Offline tests passed. Live SOC delivery remains pending.**

## Notification workflow

| Step | Design |
| --- | --- |
| Trigger | Use the Microsoft Sentinel incident-created trigger through an automation rule in the Security workspace. Limit the rule to incidents from the approved T-05 analytics rule. The offline fixture represents one eligible incident. |
| Validate | Resolve the originating workspace, analytics-rule identity and immutable incident ID from trusted trigger metadata. Reject malformed input before sending. Route invalid events to workflow monitoring for triage. |
| Claim | Combine the workspace identity and immutable incident ID as the deduplication key. Atomically claim that key in SQLite before sending. Suppress duplicate deliveries and require reconciliation for records left in an unresolved state. |
| Notify | Use a single approved SOC destination. Send the incident reference, severity, UTC creation time and detection label. Keep application details and investigation artifacts in the access-controlled case. |
| Acknowledge | Record the adapter acknowledgement and attempt count with the case reference. Treat acknowledgement and recipient receipt as separate live acceptance checks. |
| Handle failures | Retry an explicit, confirmed non-acceptance such as the modeled HTTP 429 at most twice, preserving the key. Use a bounded delay that respects the endpoint's retry instructions. Permanent rejection, exhausted retries and uncertain delivery, including a timeout, go to manual review. Preserve only outcome, attempt count, reference and a sanitized reason. |
| Escalate | Surface unresolved delivery in a protected failure record and workflow monitoring. The SOC operator checks the original case, reconciles potential delivery, then uses the approved manual communication path. Review the delivery record before authorizing a replay. |

The intended path is **Sentinel automation rule → incident-triggered Logic Apps playbook → approved notification adapter**. The rule starts on incident creation. Validate the workspace and T-05 rule reference again in the playbook. Use explicit failure and timeout predecessors for the error branch. Review connector defaults before enabling retries on a send action, and only retry automatically where the adapter proves non-acceptance or enforces the same key. [Sentinel automation rules](https://learn.microsoft.com/en-us/azure/sentinel/automate-incident-handling-with-automation-rules) · [Logic Apps error handling](https://learn.microsoft.com/en-us/azure/logic-apps/logic-apps-exception-handling?tabs=consumption)

The eventual playbook identity should have only the permissions needed for the approved destination and delivery state. Scope Sentinel's invocation permission to the approved playbook resource group, and confirm who owns the connector and failure queue. Agree on the destination and a cost envelope before live activation. [Sentinel playbook permissions](https://learn.microsoft.com/en-us/azure/sentinel/automation/run-playbooks)

## Offline evidence

Run the [PowerShell simulation](../tests/automation/Simulate-SoarNotification.ps1) from the repository root:

```powershell
pwsh -NoProfile -File tests/automation/Simulate-SoarNotification.ps1
```

| Case | Expected | Observed |
| --- | --- | --- |
| Adapter accepts | One attempt and one acknowledgement | Pass · HTTP 202, `Accepted`, one attempt |
| Replayed acceptance | Suppress duplicate notification | Pass · zero additional attempts |
| First attempt throttled | Retry using the same incident key | Pass · HTTP 429 then 202, `Accepted` on attempt two |
| Permission failure | Record manual review and suppress automatic repeat | Pass · HTTP 403, one attempt, `ManualReview` with incident reference and `Rejected403`. Replay made zero attempts. |
| Persistent throttling | Stop within the retry budget | Pass · three attempts, then `ManualReview` with `RetryLimitReached` |
| Timeout with uncertain delivery | Record for manual reconciliation | Pass · one attempt, `ManualReview` with `DeliveryUncertain` |
| Incident update and malformed identifier | Zero sends | Pass · `Skipped` and `InvalidEvent` respectively |
| Payload minimization | Only the four approved fields reach the mock adapter | Pass · `CreatedUtc`, `Detection`, `IncidentReference` and `Severity` |

The runner exited with code 0 using synthetic incidents, an in-memory ledger and a mock adapter. The [template checks](../tests/automation/Test-SoarTemplates.ps1) passed local Terraform rendering and workflow contract validation. The [adapter suite](../tests/automation/test_notification_adapter.py) passed eleven tests, including cross-process replay, concurrent claims, a timeout and an interrupted write. The [host suite](../tests/automation/test_notification_host.py) passed seven tests using a mock SOC gateway.

```powershell
pwsh -NoProfile -File tests/automation/Test-SoarTemplates.ps1
python -B -m unittest discover -s tests/automation -p 'test_notification*.py'
```

## Deployment evidence

Azure readback on **2026-12-31 at 10:41 UTC** verified the [ten-resource SOAR core](../terraform/stacks/04-soar-automation/deployment-plan.md#apply-and-post-apply-verification). The Logic App, Sentinel automation rule and T-05 analytics rule were disabled. ARM and Microsoft Graph verified the rule binding, connection, RBAC and Entra assignments. The Terraform refresh plan showed no changes.

## Cleanup evidence

The approved [Stack 04 teardown](../terraform/stacks/04-soar-automation/deployment-plan.md#teardown-and-post-apply-verification) removed all ten managed resources. Azure readback confirmed the same shared Sentinel workspace and the same disabled T-05 analytics rule. The Stack 04 state inventory was empty after the apply.

## Live acceptance

A future acceptance run requires redeploying the core and provisioning a hosted HTTPS adapter with TLS and persistent storage, plus an approved SOC destination. The [Stack 04 live acceptance runbook](../terraform/stacks/04-soar-automation/live-acceptance.md) covers the Sentinel trigger, real managed-identity token, one SOC recipient receipt, replay suppression, failure monitoring and rollback. No live incident was triggered and no SOC notification was sent.
