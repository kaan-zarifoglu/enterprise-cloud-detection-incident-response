# T-00 | State backend isolation

Status: Operator reported apply. [State and ARM readback](02-bootstrap-apply.txt) confirm both resources. The [repeat plan](05-idempotency-check.txt) returned exit code 0. The container screenshot confirms private access. The RBAC screenshot shows Storage Blob Data Contributor at This resource on tfstate-detection.

| Artifact | Acceptance criterion |
| --- | --- |
| 01-bootstrap-plan.txt | Reviewed plan adds only the container and scoped role assignment. |
| 02-bootstrap-apply.txt | Approved saved plan succeeds with two additions. |
| 03-private-state-container.png | Container properties show private access. |
| 04-container-scoped-rbac.png | Role and exact container scope visible.  |
| 05-idempotency-check.txt | Repeat plan reports no changes and exit code 0. |

Keep originals private. Record UTC time, command or portal view and observed result. Remove tokens, tenant and subscription IDs, principal identifiers and unrelated portal details before staging. Record inherited permissions as a limitation.

See [backup and migration verification](remote-backend/README.md) for the local backup and remote backend status.
