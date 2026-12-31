# Enterprise Cloud Detection & Incident Response

**Microsoft Sentinel · KQL · Entra ID · Azure RBAC · Key Vault · Terraform**

> Independent cloud security portfolio project | Azure lab | Status: 31 December 2026 | Not production infrastructure.

Can an analyst establish whether a newly granted Azure role was followed by a successful read of a Key Vault secret by the same principal?

This project answers that question with a correlated Sentinel detection, eight historical threat hunts, least-privilege SOC access and an incident response workflow. Every result is tied to a test record.

**Current limit:** The T-05 detection has matched synthetic data only. Three scheduled Sentinel runs completed with zero matches, and the rule is disabled. A live positive alert, incident and SOC notification remain open.

![Detection platform and log routing](docs/architecture/diagrams/01-detection-platform.svg)

## Results

| Result | Scope |
| --- | --- |
| [Historical identity-to-secret chain found](reports/threat-hunting/h-08-historical-identity-to-secret.md) | An authorized lab probe: a managed identity received a role, read a secret and later lost the role. A separate identity was denied. |
| [3 of 3 positive and 20 of 20 negative cases correct](evidence/T-05-identity-to-secret/README.md#synthetic-controls) | T-05 correlation on synthetic data |
| [8 historical hunts](reports/threat-hunting/README.md) | Identity, Azure RBAC, Key Vault and monitoring changes |
| [Table-scoped SOC access tested](evidence/T-01-source-health/README.md) | The SOC Reader can query approved Entra tables. An out-of-scope table with data returned no rows. |
| [12 table routes measured](docs/phase-08.md) | Ingestion latency, volume and coverage across three workspaces |
| [SOAR core deployed, verified and removed](terraform/stacks/04-soar-automation/deployment-plan.md) | Ten resources, deployed disabled. Delivery logic was tested offline. |

## How the detection works

T-05 joins three signals for the same principal, tenant and vault within 30 minutes: an interactive sign-in, a Key Vault Secrets User grant and a successful `SecretGet`.

![Identity-to-secret correlation](docs/architecture/diagrams/02-identity-to-secret-correlation.svg)

## Where to look

| Topic | Start here |
| --- | --- |
| Architecture | [Four diagrams and data ownership](docs/architecture/README.md) |
| Detection engineering | [T-05 KQL](detections/correlation/t-05-identity-to-secret.kql) · [Detection and validation matrix](docs/control-mapping.md) |
| Threat hunting | [Hunt reports](reports/threat-hunting/README.md) · [Query catalog](hunting/README.md) |
| Incident response | [Response tabletop](reports/t-06-incident-response-tabletop.md) · [SOAR automation](docs/phase-07.md) |
| Infrastructure | [Terraform stacks](terraform/README.md) · [Design decisions](docs/decisions) |
| Evidence | [Evidence index](evidence/README.md) · [Validation report](docs/phase-09.md) |

## Open items

- Run the full T-05 chain live, including the alert, the incident and cleanup.
- Verify that the original reader is denied after its role is removed.
- Test SOAR delivery with a real recipient.
- Reconcile the Terraform state of the retired [test proxy](terraform/stacks/03-t05-entra-proxy/README.md).

The [validation report](docs/phase-09.md#open-live-acceptance) lists the evidence each item needs.

## Run the checks

The offline checks need PowerShell 7, Python and Terraform. They need no Azure credentials.

```powershell
pwsh -NoProfile -File scripts/Test-Foundation.ps1
pwsh -NoProfile -File tests/detections/Test-T05OfflineContract.ps1
pwsh -NoProfile -File tests/detections/Simulate-T05Response.ps1
pwsh -NoProfile -File tests/automation/Simulate-SoarNotification.ps1
pwsh -NoProfile -File tests/automation/Test-SoarTemplates.ps1
python -m unittest discover -s tests/automation -p "test_notification*.py"
```

The [CI workflow](.github/workflows/ci.yml) runs these checks and validates all seven Terraform roots.

To deploy the lab, replace the example vault name `kv-cdir-example-weu` in the Terraform, ARM and test files. Review the network ranges and resource names for your environment.

## Project phases

| Phase | Record |
| --- | --- |
| 00 | [Foundation and state isolation](docs/phase-00.md) |
| 01 | [Sentinel onboarding and SOC roles](docs/phase-01.md#completion-report) |
| 02 | [Log sources and table access](docs/phase-02.md#completion-report) |
| 03 | [Detection engineering](docs/phase-03.md#portfolio-closeout) |
| 04 | [Hunting readiness](docs/phase-04.md) |
| 05 | [Controlled attack simulation](docs/phase-05.md) |
| 06 | [Incident response tabletop](reports/t-06-incident-response-tabletop.md) |
| 07 | [SOAR automation](docs/phase-07.md) |
| 08 | [Monitoring measurements](docs/phase-08.md) |
| 09 | [Validation](docs/phase-09.md) |

This lab builds on the [Azure Secure Landing Zone](https://github.com/kaan-zarifoglu/enterprise-azure-secure-landing-zone) and the [Zero Trust Identity Architecture](https://github.com/kaan-zarifoglu/enterprise-zero-trust-identity-architecture).

See [evidence handling](SECURITY.md) and the [MIT License](LICENSE).
