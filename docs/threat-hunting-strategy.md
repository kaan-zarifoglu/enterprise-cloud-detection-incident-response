# Threat hunting strategy

Investigate bounded hypotheses from the Security Logs context with the minimum source access. Prefer the canonical Entra export in Other, Management for broader Azure Activity investigations, and local Security for the lab vault. Use the existing Security Activity copy to validate coverage or support the correlation. Deduplicate overlapping Activity feeds using nonempty native event IDs and track records without keys independently. Use explicit workspace references and check each query's status and accessible scope before interpreting zero rows. [Routing decision](decisions/0003-log-routing.md) · [Cross-workspace queries](https://learn.microsoft.com/en-us/azure/azure-monitor/log-query/cross-workspace-query)

| Mode | Question | Example |
| --- | --- | --- |
| Hypothesis-driven hunting | Does the evidence support a specific risk explanation? | H-08 tests whether a grant to the same principal at the correct vault or secret scope preceded a read. |
| Baseline analysis | What activity did the identity or resource show during a defined reference window? | H-02 profiles interactive activity by UTC day and hour, IP and outcome. |
| Anomaly identification | Which observations differ from that baseline and warrant review? | H-02 investigates a newly observed IP or a volume change with lab context. |
| Historical investigation | What happened in an already-observed window? | H-01 reconstructs grants, reads and removals from retained audit data. |
| Detection engineering | Can a repeatable, testable signal safely generate a scheduled alert? | T-05 validates ordered joins, exclusions and scheduled-rule behavior. |

## Investigation workflow

1. Record the hunt ID, title, business risk, hypothesis, objective, and applicable MITRE ATT&CK mapping. Document required sources, permissions, fixed UTC bounds and expected versus suspicious behavior.
2. Check retention, available history, query errors, source gaps, principal and scope fields, and duplicate handling. Size the baseline to the telemetry. Use descriptive counts before percentiles or time-series modeling. Preserve source-specific populations and record excluded rows.
3. Save reviewed KQL in the [query catalog](../hunting/README.md). Run locally with environment-specific inputs. Capture execution UTC, context, role used, window and query revision, and retain aggregate counts and sanitized pivots in the hunt report. Keep tests and known lab actions identifiable by consistent aliases.
4. Examine timelines and alternative explanations. Keep actor, grant recipient and data-plane caller distinct. Match directory tenant, normalized principal ID and exact resource scope before checking event order. Use the exact assignment ID for later removal. A sign-in near a change establishes temporal proximity. Source-specific correlation IDs and events from other tenants, principals or resources need independent validation.
5. Record observed results, investigation steps, findings, classification, confidence with rationale, limitations, recommended actions and detection improvement opportunities. Use the severity of the evidence and its field quality to review conclusions with the owner. Escalate only via the approved incident process when the evidence warrants it.

Available classifications are **Expected Lab Activity**, **Benign Administrative Activity**, **Suspicious Activity**, **Confirmed Security Issue**, **No Matching Activity**, **Insufficient Telemetry** and **Inconclusive**. Use **No Matching Activity** only after a successful query with appropriate data and access for the hypothesis. Use **Insufficient Telemetry** when the source, sampled history or key fields cannot support the check. Record a separate classification per material observation if needed.

## Defender portal and infrastructure ownership

| Capability | Project use |
| --- | --- |
| Custom Hunting Queries | Save reviewed reusable KQL with a description, tactic where applicable and result entity mappings after owner approval. Log Analytics saved searches in category `Hunting Queries` back this feature. Microsoft documents REST management and an AzAPI resource for saved searches. Validate category, tags and portal rendering before adopting Terraform. [Hunting query REST API](https://learn.microsoft.com/en-us/azure/sentinel/hunting-with-rest-api) · [AzAPI resource reference](https://learn.microsoft.com/en-us/azure/templates/microsoft.operationalinsights/2026-03-01/workspaces/savedsearches) |
| Hunts | Use Defender's **Investigation & response > Hunts** workflow to track a hypothesis, query, bookmarks, notes and outcomes when authorized. Microsoft documents Sentinel Contributor or appropriately scoped custom Hunt permissions. Manage the investigation in the portal if approved. The live ARM provider advertises a preview `hunts` resource type and returned a readable list. Terraform case provisioning and portal behavior remain unverified. [Microsoft Sentinel Hunts](https://learn.microsoft.com/en-us/azure/sentinel/hunts) |
| Bookmarks and entity mapping | Bookmark a material result with context and query times only when approved. Validate identifier fields such as account object ID with directory tenant, IP address and vault ARM ID. Bookmarks can carry query mappings and enrich an investigation. Although an ARM/AzAPI bookmark resource is documented, bookmarks are investigation records and Git holds their sanitized summaries. [Bookmarks](https://learn.microsoft.com/en-us/azure/sentinel/bookmarks) · [Entity identifiers](https://learn.microsoft.com/en-us/azure/sentinel/entities-reference) · [Bookmark resource](https://learn.microsoft.com/en-us/azure/templates/microsoft.securityinsights/bookmarks) |

The pilot's tested Logs permissions support scoped interactive queries. Verify any native write permission separately, preserve the EUR 5 monthly budget, and get owner approval before saving Azure content, changing roles, onboarding sources, or deploying detections. Review and sanitize every publishable artifact under the [evidence policy](../SECURITY.md).

## Detection improvement intake

For each candidate, record the supporting hunt, coverage gap, data quality or missing telemetry, false-positive risks, proposed new signal or rule change, priority and rationale. Keep findings and release decisions traceable to collected evidence. Prioritize prerequisites when the source or validation path cannot yet support dependable alerting. Review scope, cost, replay controls and runtime verification before adoption.
