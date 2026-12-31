# Terraform stacks

Each stack is a separate root with its own state key in the `tfstate-detection` container. Shared Landing Zone resources are read through data sources. Backend configuration, variable files, plans and state stay local.

| Stack | Purpose | Status |
| --- | --- | --- |
| [`00-bootstrap`](00-bootstrap/README.md) | State container and scoped writer role | Deployed |
| [`01-monitoring-foundation`](stacks/01-monitoring-foundation/README.md) | Sentinel onboarding, SOC groups and roles | Deployed |
| [`02-log-onboarding`](stacks/02-log-onboarding/README.md) | Lab Key Vault, audit route, private access and table-scoped SOC reads | Deployed. The temporary probe was removed. |
| [`03-detection-engineering`](stacks/03-detection-engineering/README.md) | Activity route, Sentinel health and the T-05 rule | Deployed. The rule is disabled. |
| [`03-t05-private-client`](stacks/03-t05-private-client/README.md) | Test client for the live T-05 run | Disabled. A partial apply was rolled back. |
| [`03-t05-entra-proxy`](stacks/03-t05-entra-proxy/README.md) | Restricted egress for the test client | Disabled. State reconciliation is open. |
| [`04-soar-automation`](stacks/04-soar-automation/README.md) | Sentinel automation rule and notification playbook | [Deployed, verified and removed](stacks/04-soar-automation/deployment-plan.md#teardown-and-post-apply-verification) |

## Stack numbering and deployment

Stack numbers describe Azure deployment roots. Phase numbers in [docs](../docs) track project milestones, so stack 04 belongs to [Phase 07](../docs/phase-07.md). Review every plan for unexpected changes to shared resources.
