# ADR 0002 | Sentinel onboarding and access ownership

Status: Implemented and verified for the Phase 01 lab on 2026-12-27.

Project 03 owns the Microsoft Sentinel onboarding state, the two SOC groups and the four scoped Reader and Responder assignments in the Phase 01 state. The workspace and Sentinel-associated SecurityInsights solution are resolved using data sources. Project 01 continues to own the workspace, retention, existing diagnostics, Defender for Cloud solution, legacy SOC query grant and state storage account. Project 02 owns the pilot identity. Its membership in the Project 03 Reader group is managed by this stack. The Responder group is empty after test cleanup.

A workspace-scoped onboarding resource limits the Terraform change to the selected workspace. Detect existing ownership before imports or creation. Protect the onboarding state against accidental destruction and require separate review for offboarding and Defender portal integration.

Preserve the Landing Zone Activity Log pipeline to Management. Evaluate authorized cross-workspace access before considering more routing. A second destination creates additional support obligations and potential duplicate ingestion or billing. Cross-workspace access needs a separate least-privilege review.

See the [Phase 01 completion report](../phase-01.md#completion-report) and the [final state readback](../../evidence/T-15-terraform-idempotency/README.md#phase-01-closeout).
