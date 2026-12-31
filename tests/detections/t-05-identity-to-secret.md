# T-05 | Sign-in, role assignment and secret read

The [correlation query](../../detections/correlation/t-05-identity-to-secret.kql) reuses the versioned T-02, T-03 and T-04 queries. The [local renderer](../../detections/correlation/Render-T05.ps1) combines the four files and supplies the authorized lab inputs. Run the rendered KQL from Security Logs.

## Render the query

Run the following from the repository root in PowerShell with a local input map.

```powershell
$query = & ./detections/correlation/Render-T05.ps1 @t05Inputs
```

| Input | Value |
| --- | --- |
| `StartUtc`, `EndUtc` | UTC bounds for the source interval, including the T-03 request and completion. The start is inclusive and the end is exclusive. |
| `EntraWorkspaceId` | Customer ID of the Other Entra workspace. T-05 reads `AzureActivity` and `AZKVAuditLogs` locally in Security. |
| `DirectoryTenantId`, `PilotObjectId` | IDs for the approved lab directory and interactive pilot. |
| `LabVaultResourceId`, `LabSecretName` | Full lab vault ARM resource ID and approved dummy secret name. |

Keep the input map and any rendered query containing real identifiers outside version control.

Use `-Scheduled` in place of the fixed `StartUtc` and `EndUtc` inputs for the rule candidate. The renderer selects one five-minute read slice ending 20 minutes behind the latest five-minute boundary. It reads the 40 preceding minutes before that slice to retain sign-in and grant request context. The case acceptance window stays at 30 minutes. At regular five-minute execution, adjacent read slices share no timestamps. Delivery later than the selected slice's buffer and skipped rule runs require separate runtime validation.

## Match contract

1. Match the sign-in object ID to the grant recipient and secret caller within the same Entra tenant. The granting actor remains a separate field and can be the same principal on documented self-grants.
2. Require the built-in Key Vault Secrets User assignment and the same vault. A vault-wide grant covers the dummy secret. A secret-scoped grant must equal the exact versionless secret resource ID.
3. Use event time from the successful sign-in, successful role write completion and HTTP 200 secret read. Require `SignInUtc < GrantUtc < ReadUtc` and `ReadUtc - SignInUtc <= 30m`. The time interval passed to the renderer controls the source scan.
4. Require source event references for the chain. For repeated sign-in rows with the same event ID, keep the latest eligible sign-in observation per chain. Distinct qualified grants or reads can produce separate sequences.

The output preserves all three timestamps and references, the principal, granting actor, role and both scopes. A match establishes temporal and identity agreement. Approved deployment or break-glass activity can also form this sequence. The query does not infer a shared session or prove that the matched grant was the sole source of access. Custom roles, group expansion, inherited scopes and unsupported source field shapes are outside this lab query's coverage.

## Validate

| Case | Expected result |
| --- | --- |
| Complete sequence | Same tenant, recipient and caller, matching scope, strict order and duration at or within 30 minutes. Test both direct vault and exact secret grants. |
| Identity and tenant | Reject a different recipient even when the actor is the pilot, a different caller and a different grant tenant. |
| Scope and role | Reject a different vault at either Azure stage, a different granted secret and an unrelated role. |
| Time | Reject reversed order, a grant and read at the same timestamp and a sequence exceeding 30 minutes. |
| Missing data or failed steps | Reject an absent stage, missing recipient or caller, missing read reference, failed sign-in, failed grant and HTTP 403 read. |
| Repeated observations | Return one chain for repeated observations with the same sign-in ID, using its latest eligible timestamp. |

Run the [end-to-end synthetic fixture](t-05-sequence-fixture.kql) with the inputs in its comments. Replace the three source table expressions in the rendered query and prepend the fixture declarations. Verify the three expected read labels and their durations. The actual T-02, T-03 and T-04 filters run in this test.

For live validation, record all three signal counts, the grant-to-read pair count and the complete sequence count. A missing live positive leaves end-to-end live acceptance open. Capture query validation, synthetic tests and live observations in the [evidence record](../../evidence/T-05-identity-to-secret/README.md).

Use the [live runbook](t-05-live-runbook.md) for private-client prerequisites, the timed pilot sequence, negative controls and cleanup.
