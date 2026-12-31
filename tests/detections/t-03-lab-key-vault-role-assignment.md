# T-03 | Azure RBAC role assignment at the lab Key Vault

The [versioned query](../../detections/azure/t-03-lab-key-vault-role-assignment.kql) identifies successful role assignment writes on the lab vault or a specific secret under that vault. A grant changes access and can be part of approved operations. The query supplies a signal for the later correlation.

## Run from Security Logs

Render a local copy with the Management workspace customer ID, the full lab vault ARM resource ID and ISO 8601 UTC bounds. Use a start-inclusive, end-exclusive interval that contains both the request and its completion. Keep the rendered identifiers outside version control.

The observed `Start` row carries `Properties_d.requestbody`. Its `properties.principalId` identifies the recipient and its `properties.roleDefinitionId` identifies the role. `Claims_d` provides the actor's object and tenant IDs. The query pairs the request with a successful completion using `CorrelationId`, the role assignment resource and scope, and the actor and tenant. It returns the earliest successful completion per matched operation. [Microsoft Activity Log evidence for role changes](https://learn.microsoft.com/en-us/azure/role-based-access-control/change-history-report)

The output contains the exact grant scope and the parent vault ID. Use the exact scope to distinguish vault-wide access from access to one secret. A secret-scoped grant should cover only the same secret in later correlation. Keep the recipient separate from the actor. The query expects the observed payload and claim shapes, and requires an unambiguous request in the same interval. Inherited grants are outside this signal's scope.

## Controls

| Case | Expected result |
| --- | --- |
| Approved pilot grant | A known successful grant to the pilot at the lab vault resolves to the expected actor, recipient, role and scope, with the completion timestamp. |
| Existing lab grant | Compare each result with independent source inspection of the request and completion and verify its role definition when the definition is still available. |
| Failed lab write | Verify a known lab-scoped failure in source telemetry and check that its operation produces no match. |
| Synthetic scope, order and identity checks | The [fixture](t-03-role-assignment-fixture.kql) verifies vault and secret scopes, failed writes, a lookalike vault, missing and conflicting recipients, actor mismatch, reversed event order, the exclusive end bound and duplicate completion. |

For the fixture, substitute the source expression with its parenthesized `datatable` and use the exact bounds and vault in its comments. Check that the result has one row each for `vault-grant` and `secret-grant`. Record query, fixture and live outcomes independently in [T-03 evidence](../../evidence/T-03-lab-key-vault-role-assignment/README.md).
