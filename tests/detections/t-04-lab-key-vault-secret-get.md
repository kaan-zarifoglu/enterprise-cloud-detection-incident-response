# T-04 | Successful SecretGet at the lab Key Vault

The [versioned query](../../detections/key-vault/t-04-lab-key-vault-secret-get.kql) identifies an HTTP 200 `SecretGet` for the approved dummy secret and emits a caller and scope that can be used in correlation. A successful read can be legitimate lab or operational activity.

## Run from Security Logs

Render a local copy with the lab vault ARM resource ID, the dummy secret name, the directory tenant ID and ISO 8601 UTC bounds. Run it against the local `AZKVAuditLogs` table in `law-alz-security-weu`. The start is inclusive and the end is exclusive.

- Use `HttpStatusCode` to determine HTTP outcome. Retain `ResultType` and `IsRbacAuthorized` as context. Treat 403 as an RBAC denial only when supported by the audit flag or independent client evidence.
- Read the caller object ID from the observed `Identity.claim.oid` and recover the tenant from the observed Azure public-cloud issuer form in `Identity.claim.iss`. Require the lab tenant and a valid nonzero object ID. Application ID and Log Analytics `TenantId` do not identify the calling principal and its directory.
- Match the vault by `_ResourceId` and the dummy secret by the parsed request path. Keep the parent vault ID and versionless secret scope. The query projects neither the raw URI nor the full identity bag.

See the [AZKVAuditLogs table reference](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azkvauditlogs) and [Key Vault audit logging](https://learn.microsoft.com/en-us/azure/key-vault/general/logging).

## Controls

| Case | Expected result |
| --- | --- |
| Positive HTTP 200 | The independently observed successful read for the dummy secret is returned with matching event time, caller, directory and vault and secret scopes. |
| Negative HTTP 403 | The independently observed denied read for the same dummy secret is present in the source and absent from the success signal. Retain its audit and client evidence in the validation record. |
| Caller and scope checks | Reject invalid or missing caller IDs, a different directory or unsupported issuer, another vault or secret, and operations other than `SecretGet`. |
| Secret path handling | Versioned and unversioned paths resolve to the same versionless ARM secret scope. |

For the [synthetic test](t-04-secret-get-fixture.kql), substitute the source line with the fixture's parenthesized `datatable` and use the exact inputs in its comments. Verify the two expected correlation labels, object ID, tenant and matching versionless scope. For live validation, run a separate source query over both HTTP outcomes, then compare event time and correlation ID. Compare the successful caller to a prior verified grant where available. Record results in [T-04 evidence](../../evidence/T-04-lab-key-vault-secret-get/README.md).
