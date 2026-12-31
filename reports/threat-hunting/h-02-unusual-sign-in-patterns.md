# H-02 | Unusual Sign-in Patterns

**Hunt type:** Baseline analysis and anomaly identification
**Business risk:** Misuse of a cloud identity may expose resources the identity can access.
**Hypothesis:** The interactive pilot may show sign-in times, frequency, source IPs or outcomes inconsistent with its observed history.
**Objective:** Compare the same pilot and tenant across disjoint baseline and review windows.
**ATT&CK reference:** [T1078.004 · Cloud Accounts](https://attack.mitre.org/techniques/T1078/004/) is the candidate risk behavior. The observations support no technique attribution.
**Sources and permissions:** Canonical Other `SigninLogs` from Security Logs context. The operator ran the query with existing table read access. The SOC Reader pilot had previously demonstrated scoped interactive access. [Source health evidence](../../evidence/T-01-source-health/README.md#approved-deployment-and-pilot-retest)
**Expected behavior:** Sign-ins attributable to normal pilot use or approved lab exercises.
**Suspicious indicators:** Repeated off-pattern hours across a representative baseline, an unexplained successful session from an unfamiliar network, or a contextual increase in failed attempts.

## Execution

Azure Monitor Logs API returned a complete response from Security on **2026-12-30 at 13:10:55 UTC**. The [versioned KQL](../../hunting/identity/h-02-unusual-sign-in-patterns.kql) used locally supplied workspace, directory and T-02 pilot inputs.

1. Filter to interactive events for the approved pilot and directory tenant. Use UTC `CreatedDateTime` for the event window and pad the `TimeGenerated` filter by one day at each end.
2. Count the raw rows and inspect repeated native event IDs. Use the latest log time for outcome and IP. Treat conflicting outcomes at that log time as unknown and conflicting or missing IPs as unavailable for novelty checks. Exclude IDs with inconsistent sign-in initiation timestamps.
3. Reconcile UTC day, hour and window-level outcome totals. Count IPs observed in the review window and absent from the baseline. Compare the pilot's active days against aggregate interactive source activity for the same tenant.

## Observed results

| UTC window | Pilot events | Successful | Failed | Unknown | Pilot active days | Distinct IPs | Tenant active days |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline · Dec 02 00:00 to Dec 23 00:00, end excluded | 17 | 9 | 8 | 0 | 1 of 21 | 2 | 20 of 21 |
| Review · Dec 23 00:00 to Dec 30 00:00, end excluded | 53 | 30 | 23 | 0 | 4 of 7 | 7 | 7 of 7 |

- **Data quality.** The input contained 77 pilot rows, all with event IDs and initiation times. Four IDs appeared more than once, accounting for six extra rows. One of the 71 distinct IDs had conflicting initiation timestamps and was excluded, leaving 70 events. One ID across the input had multiple outcomes across its log rows. The reported windows contain zero unknown outcomes and zero missing or ambiguous IPs after deduplication.
- **Time and frequency.** The baseline had sign-ins only on December 22, during the 15:00, 17:00 and 18:00 UTC hours. Review activity occurred on December 23 (14 events), December 24 (23), December 27 (13) and December 28 (3). There were 17 review events during the 00:00 and 01:00 UTC hours, of which 11 succeeded. Volume per calendar day was 0.81 in the baseline and 7.57 in the review. Conditional on an active day, the averages were 17 and 13.25. The single active baseline day leaves both comparisons descriptive.
- **Outcomes and IPs.** The failure share was 47.1% in the baseline and 43.4% in the review. Six IPs appeared only in the review window and accounted for 49 events, including 28 successes and 21 failures. This establishes that the IPs were absent from the sampled baseline. Their authorization, ownership and usual appearance require separate context.
- **Alternative explanations.** The T-02 validation used known lab sign-ins during an overlapping window. It explains the presence of sanctioned success and failure controls in the period, without attributing individual H-02 events. Variable pilot use, different local times, VPNs and shared or rotating egress could also produce the observed pattern. [T-02 validation](../../evidence/T-02-successful-interactive-pilot-sign-in/README.md)

## Finding and follow-up

**Classification: Insufficient Telemetry.** High confidence in the counts and in the conclusion that the single-day pilot baseline is insufficient. Confidence in attributing the review events to routine or suspicious activity is low. The tenant source returned interactive rows on 20 of 21 baseline days, so the aggregate source evidence does not explain the pilot's sparse history by itself. This hunt covers the selected interactive sign-in table and fixed times. Session behavior, non-interactive sign-ins and independent network attribution were outside this query.

**Recommended actions:** Compare the review events with approved lab-session times and known egress locally if attribution is needed. Rerun with a baseline containing activity across several days and weeks for the same pilot before assessing whether the observed hours or IPs are unusual.

**Detection improvement opportunity:** Keep new-IP and off-hour checks as investigation pivots until a representative per-identity baseline and false-positive controls are available. See the [detection improvement backlog](README.md#detection-improvement-backlog).
