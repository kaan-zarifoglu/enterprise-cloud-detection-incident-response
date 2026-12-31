# T-11 | Retention baseline

Captured on 2026-12-26 using the Log Analytics workspace and table ARM readbacks.

- Workspace retention was 30 days. The daily quota was `-1` (uncapped).
- The table list returned 713 Analytics definitions. Of these, 699 reported 30 days and 14 reported 90 days for both interactive and total retention. All returned rows reported both retention settings as defaults.
- `AuditLogs`, `SigninLogs`, `AZKVAuditLogs`, `SecurityRecommendation`, `SecurityAlert` and `StorageBlobLogs` reported 30 days. `AzureActivity` and `Usage` reported 90 days. A listed definition does not demonstrate data ingestion.

Post-onboarding readback at 13:43 UTC confirmed the workspace remained at 30 days with no daily cap. The tables endpoint returned 872 Analytics definitions. Of these, 858 reported 30 days and 14 reported 90 days for both interactive and total retention. All returned rows reported both retention settings as defaults.
