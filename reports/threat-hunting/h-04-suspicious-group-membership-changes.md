# H-04 | Suspicious Group Membership Changes

**Hunt type:** Historical investigation and hypothesis-driven hunting
**Business risk:** Group membership can indirectly grant access to Azure resources, incident response, applications, or exceptions to access policies.
**Hypothesis:** Historical Entra audit events may show unexpected additions, removals or ownership changes affecting groups that grant sensitive access.
**Objective:** Resolve the target group, target member and initiating user or application. Determine the group's current security significance and look for related administrative activity and documented change intent.
**ATT&CK reference:** [T1098.003 · Additional Cloud Roles](https://attack.mitre.org/techniques/T1098/003/) is relevant when group membership confers privileged cloud access. The reviewed observations do not establish use of this technique.
**Sources and permissions:** Canonical Other `AuditLogs` through Security Logs, existing Entra Graph reads for groups, current roles, members and selected service principal metadata, and ARM Azure RBAC read access.
**Expected behavior:** Approved workload reader and SOC onboarding, bounded responder membership, and documented emergency account setup.
**Suspicious indicators:** Unexplained additions to role-assignable groups, privileged responders or emergency exclusions, and application-initiated owner grants without traceable approval.

## Execution and tests

The Azure Monitor Logs API returned a complete Security-context result on **2026-12-30 at 13:30:17 UTC**. The [versioned KQL](../../hunting/identity/h-04-suspicious-group-membership-changes.kql) used the approved tenant and canonical workspace. The event window was **2026-12-01 00:00 UTC** inclusive through **2026-12-30 00:00 UTC** exclusive. The direct changes occurred December 19–27 UTC.

1. Count exact `Add member to group` and `Remove member from group` operations under `GroupManagement`. Deduplicate by the native audit event ID. Preserve recorded outcomes independently from membership and actor attribution.
2. Use `TargetResources` types and historical `Group.ObjectID` values to distinguish the group from the member. Use the populated old or new value for removals and additions, and retain conflicting or missing references as unresolved. Keep user object ID, service principal object ID and application registration ID as separate fields.
3. Pivot selected owner, creation, update, app-role and license events by exact group object ID or audit correlation. Track PIM workflow rows separately. Use the same emergency member object IDs for a separate, tenant-scoped `RoleManagement` pivot.
4. Validate current directory role assignability and active direct role bindings via Graph. Check Azure RBAC, including inherited assignments, in the five accessible lab subscriptions. Read current group membership, and use approved lab documentation to assess intent. Current state supports the assessment and can differ from historical state. [Entra audit query guidance](https://learn.microsoft.com/en-us/powershell/module/microsoft.entra.reports/get-entraauditdirectorylog) · [Entra group role assignments](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/groups-assign-role)

**Synthetic control passed.** The [13-row fixture](../../tests/hunting/h-04-group-membership.fixture.kql) returned eight matching raw rows, including one missing audit ID, six unique membership events, four resolved group/member pairs and two context rows. Assertions checked duplicate IDs, wrong tenant, exclusive end time, old-value removal, retained failed outcome, service principal actor, nested group member, conflicting target group, multiple target members and separate PIM workflow.

## Observed results

| Measure | Result |
| --- | ---: |
| Direct membership rows / unique native IDs | 15 / 15 |
| Successful additions / removals / failed operations | 13 / 2 / 0 |
| Target group and member both resolved | 15 of 15 |
| User-initiated / service-principal-initiated events | 12 / 3 |
| Distinct target groups | 10 |
| Events on four groups with Azure RBAC assignments | 6 |
| Events on the emergency-access group | 2 |
| Events on the two currently role-assignable Entra groups | 0 |
| Separate related administration / PIM workflow records | 41 / 3 |

The 41 administration records included nine group creates, ten owner additions, 18 updates, three license changes and one app role assignment. Group links were established by group object ID. No direct membership event shared an audit correlation ID with those context records. The three PIM records shared one correlation ID with each other.

### Prioritized changes

| Group and security context | Audit evidence and current readback | Assessment |
| --- | --- | --- |
| Sentinel Responders · Microsoft Sentinel Responder on the Security workspace and SecurityInsights solution | P-1 added pilot P-3 on Dec 27 at 16:24:42 UTC and removed the same member at 16:50:14 UTC, about 25 minutes 32 seconds later. The group currently has zero direct members. The group creation and initial owner event were also observed. [Responder enrollment](../../evidence/T-09-soc-rbac/README.md#responder-pilot-membership-verification) · [Responder removal](../../evidence/T-09-soc-rbac/README.md#responder-pilot-removal-verification) | Expected Lab Activity |
| Sentinel Readers · Sentinel Reader on the workspace and solution, plus scoped Management and canonical Entra log access | P-1 added P-3 on Dec 26 at 14:10:25 UTC. The current direct membership matches the audited pilot. [SOC Reader membership evidence](../../evidence/T-09-soc-rbac/README.md#pilot-membership-verification) | Expected Lab Activity |
| Emergency access group | Two additions matched the documented emergency access setup. A separate role pivot covered the same identities. Their role assignments and current status are withheld from this public report. | Expected Lab Activity |
| Corp Readers and legacy SOC Log Readers | Corp Readers showed one addition on Dec 19. Its Reader role is scoped to the Corp management group and inherited by the workload subscription. The legacy SOC group showed an addition on Dec 20 and removal of the same member on Dec 21. It has Log Analytics Data Reader at the Security workspace and zero current direct members. Both sequences fit the documented reader provisioning and access checks. [Corp RBAC evidence](https://github.com/kaan-zarifoglu/enterprise-azure-secure-landing-zone/blob/main/evidence/T-03-group-based-rbac/README.md) · [Legacy SOC RBAC evidence](https://github.com/kaan-zarifoglu/enterprise-azure-secure-landing-zone/blob/main/evidence/T-13-security-workspace-rbac/README.md) | Administrative activity consistent with the lab |
| G-5 · Microsoft 365 group provisioned as a Team | One service principal initiated three member additions and a related owner addition. The checked inventories showed no active Entra role or Azure RBAC grant for this group. The approval for the automation was not established. Identity details are withheld and the follow-up is tracked privately. | Inconclusive |
| Deleted group's PIM cleanup | Exact references in the three Dec 24 PIM workflow records matched one deleted Entra group. Its deleted-object readback and successful `Delete group` event both dated deletion to Dec 22 at 13:51:52 UTC. PIM subsequently removed a policy and a time-bound eligible membership, then offboarded the group. These records had no correlation overlap with the direct membership events. | Administrative cleanup observed, approval and historical entitlement not independently established |

The remaining direct additions affected license, pilot and collaboration groups. These groups had no current direct Entra role or Azure RBAC binding in the checked inventory. Current group roles and membership at readback may differ from their state at event time.

## Confidence, limits and follow-up

**Overall classification:** Expected Lab Activity for the documented privileged-group changes, with one **Inconclusive** application-initiated group change. Confidence is high in the direct audit counts, group/member attribution, validated SOC and emergency membership changes and deleted-group reference. Confidence in the business purpose of that automation is low. The readbacks support group sensitivity and current assignment status without attributing policy use or resource access to group members.

Neither of the two role-assignable groups in the tenant appeared among the direct membership events. The directory-role eligibility list and the PIM-for-Groups endpoints returned HTTP 403 under the existing identity, so eligibility remains unverified. The scope was the observed Azure subscriptions, audit operations and UTC window. The hunt did not reconstruct nested effective access for every group or a complete historical privilege inventory.

**Recommended actions:** Confirm the owner and approved purpose of application-initiated group changes. Preserve the separate evidence for direct roles and group membership. If a PIM eligibility inventory is available in an approved operator context, use it to complete the remaining coverage review.

**Detection improvement opportunity:** Join direct group membership and ownership operations to a reviewed privileged-group and policy-exclusion inventory using object IDs. Keep Entra roles, Azure RBAC, emergency exclusions and PIM workflows identifiable in triage. Track application-initiated owner grants and distinguish the expected responder enrollment/removal sequence from unexplained additions. See the [detection improvement backlog](README.md#detection-improvement-backlog).
