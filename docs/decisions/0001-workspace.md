# ADR 0001 | Sentinel workspace

Status: Accepted for the lab design. Enablement requires separate approval.

## Decision

Reuse the Landing Zone security workspace, law-alz-security-weu, in West Europe. Project 01 retains ownership of the workspace, retention settings and existing diagnostic routes. Project 03 references the workspace by ID and owns its Sentinel content. Agree on Terraform ownership for Sentinel enablement before deployment.

A dedicated workspace would separate access, retention and cost ownership, but would require additional routing and could duplicate ingestion. Revisit this decision if analyst separation, retention or incremental costs cannot be accommodated on the shared workspace. See [Microsoft workspace design guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/workspace-design).

## Read-only verification

| Check | Observation |
| --- | --- |
| Workspace | West Europe, PerGB2018, 30 days of workspace-level retention, no daily ingestion cap. Table-level retention was outside this check. |
| Access | A group has Log Analytics Data Reader at workspace scope. Inherited administrative assignments also exist. Effective access using the intended analyst identity and access to Sentinel incidents remain to be tested. |
| Ingestion baseline | The Usage query returned approximately 0.29 MB of billable volume over 30 days across StorageBlobLogs and SecurityRecommendation. This is a volume observation. Azure contract rates and future connector volume determine the budget. |
| Activity Logs | AzureActivity returned zero rows for the last seven days. The readable subscription diagnostic settings returned no direct routes to this workspace, and one subscription listing was unavailable. Project 01 historical evidence establishes earlier coverage. Current routing and duplicates remain unverified. |

## Phase 01 deployment gates

- Confirm Sentinel onboarding status and validate the analyst's intended read and incident-management permissions.
- Inventory destination routes for Entra, Activity Logs and Key Vault before configuring connectors. Verify a recent sample per source and reconcile the Activity Log gap.
- Confirm retention by table and approve a monthly ceiling using the applicable West Europe rates, connector forecasts and playbook charges. See [Microsoft Sentinel cost guidance](https://learn.microsoft.com/en-us/azure/sentinel/billing).

The workspace checks and decision were completed without Azure configuration changes.

## Phase 01 follow-up

See the [current assessment](../phase-01.md) for the confirmed split between Management Activity Log ingestion and the selected Security workspace. [ADR 0002](0002-sentinel-ownership.md) proposes Terraform ownership for onboarding.
