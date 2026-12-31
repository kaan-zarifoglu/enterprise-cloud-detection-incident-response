# T-03 | Azure RBAC role assignment evidence

Status: Query and synthetic checks passed. Live validation confirmed three historical lab grants and a temporary Reader grant to the pilot in the local Security Activity table. The live lab-scoped failed-write control remains open. See the [query](../../detections/azure/t-03-lab-key-vault-role-assignment.kql) and [test contract](../../tests/detections/t-03-lab-key-vault-role-assignment.md).

| Validation layer | Status | Observation |
| --- | --- | --- |
| Query validation | Pass | The operator ran the rendered query from Security against the Management `AzureActivity` source. The Azure Monitor Logs API returned a complete result. |
| Synthetic validation | Pass | The 20-row fixture returned exactly one vault-wide and one secret-scoped match. The failed write, lookalike vault, missing and conflicting recipients, actor mismatch, reversed event order, and completion at the exclusive end produced no matches. A duplicate success produced one result for its grant. |
| Live positive, existing lab grants | Pass | All three successful lab writes matched their corresponding request rows. The independent check confirmed the recipient object ID, role definition ID, scope, actor, tenant and completion timestamp for each result. |
| Live positive, pilot recipient | Pass | Security's local `AzureActivity` returned one T-03 result for the approved pilot, the built-in Reader role and the exact lab Key Vault scope. |
| Live negative, failed write at lab scope | Open | Three failed writes were available elsewhere in the source and produced no matches. The checked lab scope had no failed write. The same-scope negative is covered by the synthetic fixture. |
| Scheduled rule execution, alerts and incidents | Outside this validation | This check used interactive queries. See [Phase 03A](../../docs/phase-03.md#rule-eligibility-and-operating-choices) for current deployment eligibility. |

## Live sample

- Window: `[2026-12-21T09:06:43Z, 2026-12-28T09:06:43Z)`. This includes the [lab vault deployment](../T-18-lab-vault-deployment/README.md). Only existing telemetry and metadata were read.
- Source: 36 role assignment write rows, including three starts and three successful completions at the lab scope. Within the six lab rows, `OperationId` was absent. The `CorrelationId`, assignment resource, actor and tenant tied each request to its completion.
- The three starts carried `Properties_d.requestbody` with recipient and role fields. The three completion rows had no request body. Their `Authorization_d.scope` matched the assignment resource ID. Removing the assignment suffix recovered the exact secret-level grant scope.
- Query file SHA-256: `812D2BF25F0A6D91DD66D071CAE666BE79ABD24D6C6C5E97346B6D63A239D4C9`.

| Completion UTC, 2026-12-28 | Scope | Recipient type | Actor and recipient | Role verification |
| --- | --- | --- | --- | --- |
| 07:30:44.774 | Lab vault secret | ServicePrincipal | Distinct object IDs | ARM resolved Key Vault Secrets User. The prior lab deployment recorded the managed identity grant. |
| 08:00:44.119 | Lab vault secret | User | Same object ID in separate actor and recipient fields | Definition ID matched the source request. ARM did not resolve the historical definition during this check. |
| 08:08:49.966 | Lab vault secret | ServicePrincipal | Distinct object IDs | Definition ID matched the source request. ARM did not resolve the historical definition during this check. |

[T-21 cleanup evidence](../T-21-key-vault-audit-logging/README.md#approved-cleanup) records historical temporary custom grants and removal of their definitions. The counts above describe successful RBAC writes. A successful assignment does not establish that the recipient used the permission. Routine deployment, maintenance and cleanup can all produce this signal. The later correlation should require matching tenant, recipient, covered vault or secret scope and event order.

## Live pilot grant through the Security Activity route

On 2026-12-28, the operator assigned the built-in `Reader` role directly to the configured T-02 pilot on the exact lab Key Vault resource. The role definition returned ARM read permissions and zero data actions. The operator and recipient were distinct Entra users. The exact pilot grant was absent before the test.

| UTC | Observation |
| --- | --- |
| 21:07:10.685 | T-03 matched the request for the newly created assignment ID. |
| 21:07:12.028 | T-03 matched the successful completion. The native Activity Log separately showed the start and success. |
| 21:13:08 | The versioned T-03 logic evaluated against local `AzureActivity` in `law-alz-security-weu` produced exactly one row. The recipient object ID, User principal type, Reader role definition ID, exact vault scope, actor and tenant matched the independent ARM readback and authorized inputs. |
| 21:13:14 | ARM GET returned HTTP 404 for the exact assignment after removal. The temporary Project 01 rule was absent on readback. |

The test replaced the Activity source in the rendered T-03 query and filtered its output to the recorded assignment. The first matching poll was about 5 minutes 56 seconds after the success event. This interval measures when polling first observed the event. The live T-05 SecretGet sequence and the scheduled Sentinel rule still require their own tests. [Security Activity route](../../terraform/stacks/03-detection-engineering/README.md#post-deployment-delivery-check)

The public record omits object IDs, tenant IDs, resource IDs, role definition IDs and raw payloads. See the [evidence policy](../../SECURITY.md).
