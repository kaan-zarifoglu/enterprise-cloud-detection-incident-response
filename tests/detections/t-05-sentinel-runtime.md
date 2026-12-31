# T-05 | Sentinel runtime verification

**Status:** T-05 is disabled. Both rule changes reached Sentinel Audit. The 2026-12-29 investigation below records two late T-05 Health entries. The 2026-12-30 follow-up recorded three successful scheduled no-match runs, zero alerts and zero linked incidents. The positive scheduled run, alert and incident remain open. See the [Phase 03 follow-up](../../docs/phase-03.md#readiness-assessment).

## Initial diagnostic deployment

The plan at 10:15 UTC adds only `diag-cdir-sentinel-health`. It sends the supported `allLogs` category group from `Microsoft.SecurityInsights/settings/EyesOn` to `law-alz-security-weu`. Azure reports `EyesOn` enabled. The `Analytics` category belongs to this group, along with Automation, DataConnectors and CustomDetections. Sentinel Audit ingestion can incur charges. [Enable Sentinel health monitoring](https://learn.microsoft.com/en-us/azure/sentinel/enable-monitoring) · [Sentinel health and audit data](https://learn.microsoft.com/en-us/azure/sentinel/health-audit)

The reviewed plan on the real Phase 03 remote backend proposed **1 add, 0 change, 0 destroy**. At **10:18:09 UTC** the approved saved plan applied exactly those changes. The active [Terraform resource](../../terraform/stacks/03-detection-engineering/sentinel_health_diagnostics.tf) matches Azure readback on the `EyesOn` scope, the `allLogs` group and the `law-alz-security-weu` destination. T-05 remains disabled, both Activity routes are unchanged, and the temporary Project 01 rule is absent. The Phase 03 state has three managed resources and the post-apply plan returned no changes.

## Scheduled execution check after approval

1. After the approved forwarding correction, verify that `settings/SentinelHealth` has the diagnostic setting with `allLogs` and the Security destination. Keep the existing Activity routes in place.
2. Before activating T-05, agree on the UTC test window and the exact dummy-secret filter for that run. Confirm that the rule operator can query Other `SigninLogs`, Security `AzureActivity` and `AZKVAuditLogs`. A separately approved no-match run can verify scheduled execution before private client Egress is available.
3. Capture a successful **scheduled** run for the exact rule ID in `SentinelHealth`. For a no-match run, confirm zero query results and zero alerts. Zero health records leave the check open. Record errors or skipped windows and their reasons. Disable the rule again at the end of the temporary activation window. [Scheduled run monitoring](https://learn.microsoft.com/en-us/azure/sentinel/monitor-optimize-analytics-rule-execution) · [SentinelHealth fields](https://learn.microsoft.com/en-us/azure/sentinel/health-table-reference)

Render the placeholders locally and run the query in Security Logs. A preflight at 10:16 UTC executed this query successfully and returned zero runs while the rule was disabled:

```kql
let FromUtc = datetime(__RUN_START_UTC__);
let UntilUtc = datetime(__RUN_END_UTC__);
let RuleArmId = '__RULE_ARM_ID__';
SentinelHealth
| where TimeGenerated >= FromUtc and TimeGenerated < UntilUtc
| where SentinelResourceId =~ RuleArmId
| where OperationName =~ 'Scheduled analytics rule run'
| project TimeGenerated, Status, Reason,
          TriggerType = tostring(ExtendedProperties.TriggerType),
          QueryResults = tolong(ExtendedProperties.QueryResultAmount),
          AlertsGenerated = tolong(ExtendedProperties.AlertsGeneratedAmount)
| order by TimeGenerated asc
```

## Alert and incident verification

Use the separately approved [T-05 live run](t-05-live-runbook.md) after the private client is ready. Record the successful rule run in `SentinelHealth`, then verify the alert against the exact rule ID and the incident against that alert ID in Microsoft Defender. Record the timestamps, expected pilot and vault entities, the three-event timing and cleanup. The rule's scheduled execution, alert and incident are three independent checks.

## Timed runtime test on 2026-12-29

| UTC | Observation |
| --- | --- |
| Before 10:28:52 | The deployed rule query ran interactively in Security and returned zero matches. Azure showed the rule disabled before the test. |
| 10:28:52 | ARM confirmed the rule was enabled for the timed test. |
| 10:43:50 | The test reached its 15-minute limit. ARM confirmed `enabled = false` after the cleanup. |
| 10:45:05 | The post-test Terraform plan reported zero changes. Azure readback confirmed the Project 01 rule was absent, the Management route retained eight categories, Security retained `Administrative`, and the Health diagnostic retained `allLogs`. |
| 10:50:37 | The native Azure Activity Log showed both successful T-05 writes and zero diagnostic-setting write or delete records in the test window. |
| 10:51:49 | The final read-only follow-up returned zero `SentinelHealth` run records for T-05 in the active window. A successful scheduled zero-match run could not be verified. |

The test toggled only the existing rule's enabled flag. The final rule configuration matched its original properties, and the Terraform configuration stayed disabled. The initial raw diagnostic response comparison was inconclusive; the independent readback, Activity Log and zero-change plan verified the requested settings. The interactive query result is the preflight control. Scheduled execution, alert creation and incident creation remain open.

The read-only follow-up at **11:48:10 UTC**, 90 minutes after the Health diagnostic setting was deployed, still returned zero run records. At **14:52:57 UTC**, a fresh check for the original activation window again returned zero. At that later check, Security also returned zero Sentinel-related rows in `SentinelHealth`, `SentinelAudit` and `AzureDiagnostics` since the diagnostic deployment. Azure ARM confirmed that `EyesOn` was enabled, the setting still used `allLogs` and targeted Security, T-05 was disabled, and the Project 01 temporary rule was absent.

Treat the missing record as an unverified runtime result. Sentinel's **View runs** action opens a Logs query powered by the health and audit data, so an empty result there cannot settle execution. Resolve the diagnostic delivery or obtain confirmed run evidence before scheduling another activation. [Sentinel execution insights and View runs](https://learn.microsoft.com/en-us/azure/sentinel/monitor-optimize-analytics-rule-execution) · [Expected diagnostic startup latency](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/diagnostic-settings#expected-latency-after-creating-a-diagnostic-setting)

## Health and Audit forwarding diagnosis

Read-only checks on **2026-12-29 at 14:55–14:58 UTC** found a source-scope mismatch. ARM returned both settings under the Security workspace. The existing diagnostic setting sits on the health monitoring enablement resource. Sentinel exports Health and Audit from the separate `SentinelHealth` resource. [Microsoft Sentinel monitoring setup](https://learn.microsoft.com/en-us/azure/sentinel/enable-monitoring) · [Microsoft Q&A deployment example for the SentinelHealth scope](https://learn.microsoft.com/en-us/answers/questions/1406157/how-do-you-deploy-diagnostic-settings-to-sentinel)

| Diagnostic source | ARM and Azure Monitor readback |
| --- | --- |
| `Microsoft.SecurityInsights/settings/EyesOn` | `kind=EyesOn`, `isEnabled=true`. `diag-cdir-sentinel-health` sends `allLogs` to `law-alz-security-weu`. |
| `Microsoft.SecurityInsights/settings/SentinelHealth` | `kind=SentinelHealth`. The diagnostic-settings list was empty. |

Azure Monitor advertises the `Analytics` log category in `allLogs` at both scopes. That explains why the original setting passed category validation. [Supported Sentinel settings log categories](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-logs/microsoft-securityinsights-settings-logs)

Security returned no `SentinelHealth` or `SentinelAudit` records since the initial deployment. The two Analytics tables reported `Succeeded`, and the workspace reported enabled ingestion, no daily quota limit and four `AzureActivity` records over the same period. The two T-05 writes from the timed test were independently visible in the native Activity Log.

An isolated Terraform plan against the Phase 03 remote backend proposed **one replacement** of `diag-cdir-sentinel-health` (**1 add, 0 change, 1 destroy**). It would create the setting at `settings/SentinelHealth` before removing the one at `settings/EyesOn`, retaining `allLogs` and the Security destination. The plan contained no Activity route or T-05 changes. The active Terraform configuration and Azure stayed unchanged. Readback confirmed T-05 disabled and the temporary Project 01 rule absent.

See the following section for the approved correction and delivery checks.

## Forwarding correction and post-apply verification

On **2026-12-29 at 15:02:25 UTC**, Terraform completed the approved saved plan on the Phase 03 remote backend (**1 added, 0 changed, 1 destroyed**). It created `diag-cdir-sentinel-health` at `settings/SentinelHealth` before removing the old diagnostic setting at `settings/EyesOn`. ARM confirmed `allLogs` and the `law-alz-security-weu` destination on the corrected scope. The EyesOn feature itself is enabled. T-05 remained disabled, both Activity routes matched their preflight readback, and the temporary Project 01 rule was absent. The local definition was synchronized from the reviewed plan, and a fresh Terraform plan returned no changes.

The Security query at **15:03:02 UTC** checked for events generated or ingested since Apply began at **15:01:05 UTC**. Both `SentinelHealth` and `SentinelAudit` returned zero. At that time, Security had zero enabled scheduled analytic rules, zero Sentinel data connectors and zero enabled automation rules. The native Activity Log returned no analytics rule writes or deletes in the window. An analytics-rule change would supply a Sentinel Audit source event, and a verified scheduled run would supply a Sentinel Health source event. The diagnostic replacement itself did not produce either type of event. The route is verified, and event delivery remains open until an eligible source event can be observed at the destination. [Sentinel event types](https://learn.microsoft.com/en-us/azure/sentinel/monitor-analytics-rule-integrity) · [Diagnostic setting startup latency](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/diagnostic-settings#expected-latency-after-creating-a-diagnostic-setting)

## Verification window after forwarding correction

At **2026-12-29 15:04:45 UTC**, the deployed query matched the local rendered KQL and ran interactively in Security with **zero matches**. ARM confirmed a five-minute schedule, a 70-minute query period and the disabled state. Both destination table schemas were available. At **15:04:58 UTC**, the rule-specific Health and Audit queries both returned **zero records** since the correction started at 15:01:05 UTC. The corrected diagnostic setting, Activity routes and absent Project 01 rule were verified by readback.

For an approved no-match window:

1. Record the UTC start and the UTC stop deadline before any rule change. Recheck that the deployed query returns zero matches. Verify that forwarding still targets Security from `settings/SentinelHealth`.
2. Enable the existing rule temporarily within the approved window and confirm the flag by readback. Record the first successful scheduled run for the exact rule ID using the Health query above. Require both the query result count and the generated alert count to be present and equal to zero.
3. Disable at the deadline even if evidence is delayed. Confirm the disabled flag in ARM and that the Phase 03 plan reports no changes. Preserve the Activity routes and keep the Project 01 rule off.
4. Use the same rule ID and UTC window to match the successful enable and disable operations in the native Activity Log with their corresponding `SentinelAudit` records in Security. Allow time for ingestion after cleanup. Report Health, Audit and disabled-state evidence separately. Missing telemetry leaves the corresponding check open.

Render the exact rule ARM ID and UTC window locally. This Audit query was validated against Security:

```kql
let FromUtc = datetime(__RUN_START_UTC__);
let UntilUtc = datetime(__RUN_END_UTC__);
let RuleArmId = '__RULE_ARM_ID__';
let RuleId = extract(@'([^/]+)$', 1, RuleArmId);
SentinelAudit
| where TimeGenerated >= FromUtc and TimeGenerated < UntilUtc
| where OperationName =~ 'Microsoft.SecurityInsights/alertRules/Write'
| extend Before = parse_json(tostring(ExtendedProperties.OriginalResourceState)),
         After = parse_json(tostring(ExtendedProperties.UpdatedResourceState))
| where SentinelResourceId =~ RuleArmId
    or tostring(Before.id) =~ RuleArmId
    or tostring(After.id) =~ RuleArmId
    or tostring(split(tostring(ExtendedProperties.Uri), '?')[0]) endswith RuleArmId
    or tostring(Before.name) =~ RuleId or tostring(After.name) =~ RuleId
    or extract(@'(?i)/alertrules/([0-9a-f-]{36})(?:[/?&#]|$)', 1, url_decode(tostring(ExtendedProperties.Uri))) =~ RuleId
| project TimeGenerated, OperationName, Status, CorrelationId,
          BeforeEnabled = tobool(Before.properties.enabled),
          AfterEnabled = tobool(After.properties.enabled)
| order by TimeGenerated asc
```

## Repeat runtime test after forwarding correction

The approved test on **2026-12-29** used the existing five-minute T-05 schedule and unchanged 70-minute query period. The deployed KQL returned zero rows in the interactive preflight.

| UTC | Evidence |
| --- | --- |
| 15:10:53 | ARM confirmed the rule was enabled. |
| 15:25:35 | ARM confirmed the rule was disabled again. The active window stayed below 15 minutes. |
| 15:25:50 | Readback confirmed both Activity routes matched preflight, the SentinelHealth diagnostic setting remained in place, and the temporary Project 01 rule was absent. |
| 15:26:01 | A fresh Phase 03 Terraform plan found no changes. |
| 15:27:53 | Security returned both successful `SentinelAudit` writes, at 15:10:52 UTC and 15:25:35 UTC. Their saved rule state showed `false → true` and `true → false`, respectively. Both matched their native Azure Activity event by correlation ID. |
| 15:31:13 | The delayed-delivery check found two successful connector fetch-status records in `SentinelHealth`, generated at 15:22:14 UTC and 15:25:12 UTC. Both were classified as data connector events. The table had no scheduled-run record for T-05 in the active window. |

The initial rule-ID filter missed the Audit writes because `SentinelResourceId` differed from the rule ARM ID. The verified lookup also uses the saved rule state and request URI, then matches the native Activity correlation ID. The two connector Health records prove delivery to that table. The interactive zero result and the two Audit writes establish the preflight and rule changes. Scheduled T-05 execution still needs its own Health record with result and alert counts.

## Local scheduled-rule control

A temporary Scheduled rule in Security on **2026-12-29** used the same five-minute cadence and 70-minute query period as T-05. Its query was `AzureActivity | where false | project TimeGenerated`. The interactive execution returned zero rows. The rule had incident creation disabled.

| UTC | Evidence |
| --- | --- |
| 15:34:30 | Azure confirmed the control rule was enabled with the expected query, schedule and incident setting. |
| 15:52:11 | Azure confirmed deletion of the temporary control rule. No scheduled-run record was observed during the control window. |
| 15:52:36 | Readback confirmed T-05 disabled, both Activity routes unchanged, and the temporary Project 01 rule absent. A fresh Phase 03 plan reported no changes. |
| 15:55:38 | The delayed-delivery check showed successful creation and deletion of the control rule in SentinelAudit and in the native Azure Activity Log. The workspace returned no SentinelHealth events since the start of the control window, including zero scheduled-run records for the control. |

The missing scheduled-run evidence also occurred with a rule that uses only Security data. That result leaves the workspace's scheduled-rule execution or reporting unresolved. The Other workspace was Sentinel-onboarded, the deployed T-05 query referenced its configured ID, and the operator read its `SigninLogs` from Security. That was an interactive access check. The scheduled T-05 runtime remains unverified.

## Security scheduler diagnosis

The read-only investigation on **2026-12-29 at 16:13–16:15 UTC** verified the following in Security.

| Check | Observation |
| --- | --- |
| Rule registration | The archived Audit state shows the local control enabled with a five-minute cadence, a 70-minute query period and no deferred start time. Its query uses only local `AzureActivity` and returns zero rows. The create and delete operations succeeded. ARM now returns HTTP 404 for the removed control and shows T-05 disabled. |
| Health collection | Sentinel onboarding and EyesOn were enabled. The diagnostic setting on `settings/SentinelHealth` targets Security with `allLogs`. Azure explicitly returned `Analytics` as a member of that group. The `SentinelHealth` Analytics table and its workspace reported `Succeeded`. |
| Ingestion configuration | Workspace ingestion was enabled with no daily cap. The workspace had no default transformation rule or associated data collection rules. |
| Health history | The direct table and `_SentinelHealth()` each returned two records over the preceding 30 days. Both were connector events. Neither query found an Analytics rule event at any status. The SecurityAlert check found zero matching alerts in the test interval. |
| Query audit | `LAQueryLogs` exists but had zero rows since the start of the first test window. The workspace diagnostic-settings list contained no enabled query-audit category. This did not provide an independent record of a scheduler query. |
| Azure service visibility | Subscription Service Health returned zero visible events. Resource Health returned HTTP 409 for the workspace status query and provided no availability verdict. |
| Separate run API | The documented preview GET for triggered runs returned HTTP 200 and zero records. That API records manual triggers and does not provide the system-triggered schedule history. The documented analytics-rule execution view uses Health and Audit data. [Triggered runs API](https://learn.microsoft.com/en-us/rest/api/securityinsights/get-triggered-analytics-rule-runs/list?view=rest-securityinsights-2025-07-01-preview) · [Rule execution insights](https://learn.microsoft.com/en-us/azure/sentinel/monitor-optimize-analytics-rule-execution) |

The two tests leave the failure point between Sentinel's scheduling and its emission of Analytics rule health events. The control reproduced the missing record using local Security data, so its result needs no cross-workspace dependency. Audit and connector Health events prove the destination receives Sentinel data. The workspace-visible sources cannot establish whether the scheduler skipped the queries or ran them without producing Analytics Health events. An empty table is also insufficient to prove a successful zero-match run.

For a service-side investigation, provide the Security workspace resource ID, the exact T-05 and control rule IDs from the local deployment and Audit records, the native operation correlation IDs, and the UTC windows **15:10:52–15:25:35** for T-05 and **15:34:30–15:52:11** for the control. Ask for the scheduler's dispatch and execution outcome and whether the corresponding Analytics Health events were generated and handed to the diagnostic route. Keep raw IDs in the authorized service case or local evidence.

The read-only follow-up at **2026-12-29 16:33:03 UTC**, just over 90 minutes after the diagnostic correction completed, found four connector Health events and zero Analytics-rule Health events since the initial test window began. The direct table and `_SentinelHealth()` agreed. The latest connector event was generated at 16:25:14 UTC and ingested at 16:27:02 UTC. T-05 was still disabled. The documented 90-minute interval concerns startup of the diagnostic route. In this case the connector events verify an active route, and neither scheduled-run record was present at the follow-up. [Azure Monitor startup guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/diagnostic-settings#expected-latency-after-creating-a-diagnostic-setting)

## Late T-05 scheduled-run evidence

During support preparation on **2026-12-29**, the rule-specific query returned two `Scheduled analytics rule run` records for T-05. Both have observed trigger type `ScheduledRun`, status `Success`, zero query results and zero alerts. The query-window end of the second record falls within the T-05 enablement window.

| Recorded query-window end UTC | Health event UTC | Ingestion UTC |
| --- | --- | --- |
| 15:06:00.852 | 16:36:01.856 | 16:37:07.556 |
| 15:11:00.852 | 16:41:01.388 | 16:41:37.065 |

In both cases, the Health event time was approximately 90 minutes after the recorded query-window end. Log Analytics ingested the events within roughly 36–66 seconds of their Health event times. Those timestamps alone do not identify the actual dispatch time or the cause of the gap. The private evidence capture found no local-control run record. The no-match T-05 runtime criterion is now supported. Live correlation, alert and incident verification remain open. Service-side timing remains open.

## Local control follow-up after 17:22 UTC

At 17:24:30 UTC, SentinelHealth returned four successful scheduled runs for the exact local control rule. All four recorded zero query results and zero alerts.
