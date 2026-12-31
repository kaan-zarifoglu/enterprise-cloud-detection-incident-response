# ADR 0003 | Log routing for SOC investigations and scheduled detections

Status: Accepted design for Phase 02B. Azure implementation and access grants require owner approval.

## Decision

Use Security as the Sentinel incident and scheduled detection workspace. Preserve the Project 01 Activity Log routes to Management and the existing Entra export used by Project 02. Use cross-workspace KQL to investigate Management Activity Logs from Security once SOC table access is verified. For scheduled detections that require Activity Logs, prefer a scoped direct route to the Security Analytics table when those detections are approved. Preserve the existing Management route and record the intentional second copy, its scope and its owner. Coordinate ownership with Project 01 before any second diagnostic setting is declared.

For Entra detections, select one canonical copy per category before approving routing. Assess the owner, consumers, access and billing of the additional Entra destination first. Preserve the Management sign-in dependency and account for the demonstrated overlap. Prefer Security for new lab telemetry such as Key Vault audit events once its source and budget are approved. See [ADR 0001](0001-workspace.md), [ADR 0002](0002-sentinel-ownership.md) and [T-16 source inventory](../../evidence/T-16-log-source-inventory/README.md).

## Technical fit

| Option | Investigation and rule fit | Operations and scale |
|---|---|---|
| Query Management from Security | Operator query returned 442 Activity events. SOC access is pending. Scheduled Sentinel rules require Sentinel on every referenced workspace. Management currently lacks onboarding. | Preserve source retention and ownership. Each extra workspace adds RBAC and query dependencies. Use explicit workspace IDs and early time filters. |
| Enable Sentinel in Management and schedule from Security | Meets the onboarding prerequisite. Alerts and incidents remain in Security for rules defined there. Management and Security are in separate subscriptions. Microsoft documents that loss of source access by the rule creator can stop execution and eventually disable the rule in that topology. | Requires owner agreement, billing impact assessment for existing Management ingestion, stable rule-author access and monitoring for rule health. Microsoft supports 20 workspaces per rule query and recommends at most five for performance. |
| Route selected sources directly to Security | Scheduled rules and incident investigations can use local Analytics tables once ingestion and permissions are validated. One workspace for rule/data access. | Each added route needs ownership and monitoring. Parallel routes create two copies with separate retention and access. Restrict routing to the source categories and subscriptions needed by approved detections. |

Microsoft documents cross-workspace scheduled rule support separately from interactive Log Analytics and from Defender portal workspace capabilities. Evidence of a successful Logs query proves API access for that caller. Validate scheduled rule execution and alert creation in the detection phase. See [Sentinel cross-workspace requirements](https://learn.microsoft.com/en-us/azure/sentinel/extend-sentinel-across-workspaces-tenants), [rule permissions and failures](https://learn.microsoft.com/en-us/azure/sentinel/troubleshoot-analytics-rules), [Defender portal workspace behavior](https://learn.microsoft.com/en-us/azure/sentinel/workspaces-defender-portal) and [T-17 query evidence](../../evidence/T-17-cross-workspace-query/README.md).

## Least privilege

- Keep the existing Security Sentinel Reader and Responder assignments. Reader can inspect incidents. Responder can manage incidents. Grant only the approved Management tables for investigation, starting with AzureActivity. A table-scoped custom role or conditional data access at Management workspace scope is the preferred design. Review effective grants because a broader assignment can defeat table restrictions. The built-in Log Analytics Data Reader covers general tables and by itself does not restrict access to AzureActivity.
- Verify workspace query permission and table read separately from incident permissions. Test each intended identity in the Defender portal and in Logs. Include a negative test for an unrelated Management table. Grant Entra tables separately only after ownership and data access are approved.
- Keep rule authoring separate from analyst and responder access. A future author requires Sentinel Contributor or equivalent rule-management permissions on Security and query access to any referenced tables. If a cross-subscription rule is later approved, verify the permissions of its actual deployment identity and monitor failures after access or identity changes.

See [Sentinel roles](https://learn.microsoft.com/en-us/azure/sentinel/roles) and [Log Analytics granular RBAC](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/granular-rbac-log-analytics).

## Incremental cost estimate

Use the seven-day T-16 sample scaled by 30/7 and decimal GB. The public Azure Retail Prices API returned EUR 5.0955/GB for the West Europe Sentinel Pay-as-you-go Analysis meter on 2026-12-27. The Entra examples assume that meter applies to the destination and volume. Confirm the effective subscription offer, billing model, retention and any benefits in Cost Management. Estimates exclude charges at existing destinations, tax and new services.

| Option | Estimated 30-day increment |
|---|---|
| Query existing Analytics tables across workspaces | EUR 0 in standard Analytics query and incremental ingestion charges. Existing source ingestion and retention continue. Basic and Auxiliary queries have separate scan pricing. |
| Copy Activity Logs to Security | EUR 0 in AzureActivity ingestion charges for roughly 0.0177 GB of additional event volume at the observed rate. Check retention and route constraints before deployment. |
| Copy interactive sign-in and audit to Security | Roughly 0.0100 billable GB and EUR 0.05 using the broader existing destination as the sample. This would add copies while the existing routes remain. |
| Copy all five priority Entra categories to Security | Roughly 0.0978 billable GB and EUR 0.50. Non-interactive sign-ins account for about 84 percent of this volume. |
| Enable Sentinel in Management | Requires a workspace-wide billing assessment. The observed week had 0.184739 MB billable across the existing Management workspace per Usage. Future ingestion, benefits, retention and billing configuration determine the actual delta. No onboarding is proposed. |

The EUR 5 Security budget applies to total evaluated subscription spend and does not cover charges at other destinations. Reconcile Cost Management with the post-onboarding Usage baseline before authorizing paid routes. Source volumes can fluctuate. See [T-12 budget evidence](../../evidence/T-12-cost-governance/README.md), [Sentinel billing](https://learn.microsoft.com/en-us/azure/sentinel/billing), [Azure Monitor pricing](https://azure.microsoft.com/en-us/pricing/details/monitor/) and [Retail Prices API](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices).

## Revisit criteria

Reassess if SOC cannot obtain scoped source access, local rule coverage requires more categories, ownership prevents a safe route, or forecast spend exceeds the approved budget. Close T-01 only after actual data, freshness and SOC access are verified. No routes, grants or analytics rules were deployed for this ADR.

## Phase 02D follow-up

The existing second Entra destination is the proposed Project 03 source for sign-in and audit. Security-context operator queries verified both tables, and the source has Sentinel onboarded in another subscription. Preserve the Management sign-in export for the Project 02 emergency alert. Validate SOC access and cross-subscription rule execution before relying on the second destination operationally. See [T-19](../../evidence/T-19-entra-log-ingestion/README.md).

## Phase 02I follow-up

A month-to-date readback showed EUR 0.00 for the Security and Management workspaces and EUR 0.240965 in Sentinel charges for the other Entra destination. The EUR 5 budget covers the Security subscription only. Refreshed Entra Usage and duplicate-volume measurements are recorded in [T-23](../../evidence/T-23-phase-02-cost-review/README.md).

## Phase 02 closeout

The SOC Reader pilot verified the Management AzureActivity grant and the Entra grants for SigninLogs and AuditLogs. Both positive and negative controls are recorded in [T-20](../../evidence/T-20-azure-activity-access/README.md) and [T-01](../../evidence/T-01-source-health/README.md). The lab vault uses Dedicated AuditEvent delivery to Security, as verified in [T-21](../../evidence/T-21-key-vault-audit-logging/README.md). Phase 03 carries the scheduled-rule execution checks. See the [completion report](../phase-02.md#completion-report).

## Phase 03A readiness recheck

The live inventory confirmed Sentinel onboarding in Security and Other. Management provided interactive Activity data and returned no onboarding resource. Security returned zero Activity rows in the checked seven days. Treat the current Activity path as ineligible for a Security scheduled rule. Use Other for interactive T-02, and require separate deployment principal and scheduled runtime evidence before promoting any cross-subscription Entra query to a rule. The direct Activity route remains the preferred option for later approval. Record the approved category scope, ownership and incremental volume before deployment. See the [Phase 03A assessment](../phase-03.md#rule-eligibility-and-operating-choices).
