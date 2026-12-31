# Architecture

![Detection platform and log routing](diagrams/01-detection-platform.svg)

| View | What it shows |
| --- | --- |
| [01 Detection platform](diagrams/01-detection-platform.svg) | Log sources, three workspaces, the T-05 rule and open live acceptance |
| [02 Identity-to-secret correlation](diagrams/02-identity-to-secret-correlation.svg) | T-05 signals, join keys and validation state |
| [03 SOC access](diagrams/03-soc-access.svg) | Groups, scoped roles and table conditions |
| [04 SOAR notification](diagrams/04-soar-notification.svg) | Playbook, adapter and what was tested offline |

The landing zone owns existing subscription diagnostics. The identity project owns pilot identities. This repository owns the lab resources and detection content. Inventory existing routes before adding connectors. Keep one Terraform owner per resource.

## Phase 01 | Deployed routing and Sentinel scope

Activity Logs from four Landing Zone subscriptions reach the Landing Zone management workspace. The security workspace receives Defender for Cloud recommendations and selected storage logs. The Sentinel workspace reference is in the security subscription, and the Terraform state lives in the existing management storage account in the Detection container. Project 01 owns both workspaces and its existing routes. Project 03 manages Sentinel onboarding, the Reader and Responder groups and their four resource-scoped role assignments. The Security workspace is a connected secondary workspace in Defender. Project 02 remains the identity pilot owner. The pilot has Reader membership and the Responder group is empty after lab cleanup.

See the [completion report](../phase-01.md#completion-report) for deployed scope, evidence and the cross-workspace access work carried into Phase 02.

## Phase 02 | Log routing

Security hosts Sentinel detections and incidents. Management remains the existing Activity Log destination and can be queried from Security with approved table access. Scheduled detections that need Activity Logs use a scoped direct route after review. See [ADR 0003](../decisions/0003-log-routing.md) for rule eligibility, access and costs.
