# T-04 | Lab Key Vault SecretGet evidence

Status: Query, synthetic controls and live operator validation passed on 2026-12-28. See the [query](../../detections/key-vault/t-04-lab-key-vault-secret-get.kql) and [test contract](../../tests/detections/t-04-lab-key-vault-secret-get.md).

| Validation layer | Status | Observation |
| --- | --- | --- |
| Query validation | Pass | The operator ran the rendered query against the local Security `AZKVAuditLogs` table. Azure Monitor returned the nine expected output columns without partial errors. |
| Synthetic validation | Pass | The 11-row fixture produced exactly the expected versioned and unversioned successes with the same versionless secret scope. It excluded the HTTP 403 with `ResultType=Success`, wrong vault, wrong secret, wrong operation, missing or zero caller IDs, wrong tenant, unsupported issuer and the end-boundary row. |
| Live HTTP controls | Pass | The independent source read returned one HTTP 200 and one HTTP 403 for the same dummy secret. The success signal returned the exact 200 event and excluded the 403. |
| Caller identity and scope | Pass | Both source rows carried a valid, distinct `Identity.claim.oid` and the issuer tenant matched the lab directory. The HTTP 200 caller and directory matched the recipient of the prior Key Vault Secrets User assignment for the exact secret in [T-03](../T-03-lab-key-vault-role-assignment/README.md). |
| Scheduled execution, alerts and incidents | Outside this validation | T-04 was run as a standalone query. |

## Live sample

The operator queried `[2026-12-27T00:00:00Z, 2026-12-28T12:26:51Z)` from the Security workspace. The lab vault had two `SecretGet` rows in this window. Both paths resolved to the approved dummy secret and the vault ARM ID matched the lab vault. The control comparison used event timestamp and correlation ID. Query SHA-256: `02260067104E2639DB37535DD2AC671294494CB3466E92C9E3B73331E9CCF18C`.

| Event UTC, 2026-12-28 | Caller alias | HTTP status | ResultType | ResultSignature | IsRbacAuthorized | Signal |
| --- | --- | ---: | --- | --- | --- | --- |
| 07:32:22.196 | Reader | 200 | Success | OK | true | Matched |
| 07:32:22.774 | Denied caller | 403 | Success | Forbidden | false | Excluded |

The 403 audit row and the [earlier client-side probe](../T-21-key-vault-audit-logging/09-key-vault-private-client-probe.txt) independently support RBAC denial. Its object ID came from the audit claim and differed from the reader's. The earlier redacted probe does not supply an independent object-ID value for the denied principal. `IsAddressAuthorized` was empty on both rows. Both rows shared `ResultType=Success`, so the signal relies on `HttpStatusCode` for the HTTP outcome.

The observed managed-identity claims were `oid` and `iss`. The latter used the Azure public-cloud `https://sts.windows.net/<tenant>/` form. The query requires this observed issuer form and excludes events with missing or unsupported identity fields. Successful reads can be normal activity. The tested reader is a managed identity from the earlier probe, so this check establishes the T-03-to-T-04 link for that identity. T-05 still requires a matching interactive sign-in, recipient, caller and scope in the required order and time window.

Only existing logs were queried. The public evidence excludes raw request URIs, identifiers and secret values. See the [evidence policy](../../SECURITY.md).
