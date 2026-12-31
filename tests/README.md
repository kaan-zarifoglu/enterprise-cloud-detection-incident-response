# Tests

Use synthetic fixtures for the [test matrix](../docs/control-mapping.md). Include mismatched principals and late arrivals. Keep live validation results separate from fixture results.

[Detection tests](detections/) start with [T-02](detections/t-02-successful-interactive-pilot-sign-in.md). Capture query, synthetic and live telemetry validation independently. For deployed rules, record runtime execution, alert creation and incident creation as separate results.

[Phase 05 offline acceptance](../docs/phase-05.md#offline-acceptance) records the T-05 exercise rerun. The [T-06 response tabletop](../reports/t-06-incident-response-tabletop.md) documents the decision exercise and live closure criteria.

The [Phase 07 offline simulator](automation/Simulate-SoarNotification.ps1) checks notification acceptance, retries, duplicate suppression and manual failure routing. See the [verified results](../docs/phase-07.md#offline-evidence).

The [Phase 09 validation report](../docs/phase-09.md#offline-rerun) lists the offline rerun commands. The [T-05 offline contract check](detections/Test-T05OfflineContract.ps1) renders synthetic inputs and runs an independent model of the twenty negative cases and three positive controls.

The [H-03 fixture](hunting/h-03-rbac-lifecycle.fixture.kql) tests grant attribution and exact assignment deletion for the [historical privilege hunt](../reports/threat-hunting/h-03-unexpected-privilege-assignments.md#execution-and-tests). The [H-04 fixture](hunting/h-04-group-membership.fixture.kql) tests Entra group and member resolution, application initiators, and separate PIM workflow handling. The [H-05 fixture](hunting/h-05-service-principal-sign-ins.fixture.kql) checks sign-in quality, deduplication, outcome normalization and successful destination comparison. The [H-06 fixture](hunting/h-06-secret-access.fixture.kql) tests versionless paths, HTTP/RBAC classification and exact-scope grants. The [H-07 fixture](hunting/h-07-monitoring-routes.fixture.kql) tests diagnostic lifecycle, copy deduplication, source-scope matching and expected destination coverage. The [H-08 fixture](hunting/h-08-identity-to-secret.fixture.kql) tests exact identity and scope, ordered interactive and workload paths, denied attempts and assignment removal.
