# T-05 | Identity-to-secret correlation evidence

Status: Query and end-to-end synthetic validation passed on 2026-12-28. The read-only live run confirmed source access and one grant-to-read pair. Live acceptance of the full three-stage sequence remains open.

| Validation layer | Status | Observation |
| --- | --- | --- |
| Interactive query execution | Pass | The operator ran the full rendered query through Azure Monitor Logs from Security. It accessed the Other Entra and Management Activity sources plus the local vault audit table, returned the 16 expected columns and reported no partial error. |
| Synthetic end-to-end validation | Pass | Three positive scenarios returned one chain each. All 20 negative scenarios returned no chain. The test ran the actual T-02, T-03 and T-04 KQL with synthetic source rows. |
| Live component and pair checks | Pass | The run found successful pilot sign-ins, lab grants, a successful secret read and one matching grant-to-read pair. |
| Live full sequence | Open | Zero results. The historical reader and matching grant recipient belonged to a managed identity. The available interactive events belonged to the pilot user. |
| Scheduled no-match execution | Pass | The 2026-12-30 follow-up recorded three successful scheduled no-match runs. The Scheduled rule is deployed in Security with `enabled = false`. [Phase 03 handoff](../../docs/phase-03.md#readiness-assessment) |
| Positive scheduled run, alert and linked incident | Open | The no-match runs produced zero alerts and zero linked incidents. A live matching chain and its alert and incident still need independent verification. |

## Synthetic controls

The [source fixture](../../tests/detections/t-05-sequence-fixture.kql) isolates 23 scenarios in hour-long slots. The test compared exact read labels, duration, grant scope, actor and principal.

| Expected read label | Observed duration | Grant scope | Result |
| --- | --- | --- | --- |
| `positive-secret` | 20 min | Exact secret | One chain |
| `positive-vault-at-30m` | 30 min | Vault | One chain |
| `positive-repeated-signin` | 19 min | Exact secret | One chain using the latest eligible observation of the repeated sign-in ID |

The excluded scenarios covered a different recipient even when the actor was the pilot, a different caller and a different tenant, wrong vault at either Azure stage, wrong secret grant scope, wrong role, grant before sign-in, read before grant, equal grant and read timestamps, a 30-minute-and-one-second duration, three missing-stage cases, failed sign-in, failed grant, denied read, missing recipient, missing caller and missing read event reference.

## Live replay

Window: `[2026-12-21T12:33:19.4993164Z, 2026-12-28T12:33:19.4993164Z)`. Counts are from the same fixed event-time bounds.

| Stage | Rows | Distinct event references |
| --- | ---: | ---: |
| T-02 successful interactive pilot sign-in | 44 | 39 |
| T-03 successful lab grant | 3 | 3 |
| T-04 successful dummy-secret read | 1 | 1 |
| Key Vault Secrets User grant to interactive pilot | 0 | 0 |
| Grant-to-read pair with tenant, principal, scope and order match | 1 | 1 |
| Sign-in matches a grant-to-read pair on tenant and object ID | 0 | 0 |
| Complete sequence within 30 minutes | 0 | 0 |

The matching grant and read are the historical T-21 reader grant and HTTP 200 read already verified in [T-03](../T-03-lab-key-vault-role-assignment/README.md) and [T-04](../T-04-lab-key-vault-secret-get/README.md). Their exact secret, recipient and caller, and directory matched. The grant completed at 07:30:44.774 UTC and the read followed at 07:32:22.196 UTC on December 28. No new Azure events, configuration changes or rule deployments were needed for this replay.

### Query revisions

| File | SHA-256 |
| --- | --- |
| T-02 signal | `6255CC296B946A52EDAA9D45B5CAAD7BB097C7A23703CB5586A3C3749D314746` |
| T-03 signal | `812D2BF25F0A6D91DD66D071CAE666BE79ABD24D6C6C5E97346B6D63A239D4C9` |
| T-04 signal | `02260067104E2639DB37535DD2AC671294494CB3466E92C9E3B73331E9CCF18C` |
| [T-05 correlation](../../detections/correlation/t-05-identity-to-secret.kql) | `093367DB5F0C6E20C7B9B9BA2ACA45E0BA6E8132AD5CAC6E48DD0E50236DE40E` |
| [Renderer](../../detections/correlation/Render-T05.ps1) | `E6AE1FCF147E6D921A34816085177C8C12577614DECE99FF9AA4D2852E4EA44D` |
| [Synthetic fixture](../../tests/detections/t-05-sequence-fixture.kql) | `0177A9C1165E5E8BFBAD0A75A0085EF86026F1F907ECB1C77C19B288CBCF0D02` |

This record contains synthetic labels, aggregates and event timestamps. See the [evidence policy](../../SECURITY.md).

## Security-local Activity replay and scheduled review

The renderer now reads `AzureActivity` and `AZKVAuditLogs` in the Security workspace and `SigninLogs` from Other. The strict 30-minute sequence and the built-in Key Vault Secrets User filter are unchanged. The replay on 2026-12-28 used a seven-day interval ending at 21:20:13 UTC and the historical lab probe secret name.

| Validation | Result |
| --- | --- |
| End-to-end synthetic rerun | Three expected chains at 1,200, 1,800 and 1,140 seconds. All 20 negative scenarios produced zero chains. |
| Scheduled read slices | Four frozen-clock checks passed, including adjacent-window exclusion and the 30-minute boundary. |
| Existing telemetry | 44 sign-in rows, one local lab grant, one historical HTTP 200 read, zero matching grant-to-read pairs and zero complete sequences. |
| Local grant exclusion | T-03 returned the temporary Reader grant. T-05 excluded it because the role was outside the Key Vault Secrets User match. |
| Scheduled-form Logs API run | The rendered scheduled query ran in Security without a partial error and returned zero sequences in its active slice. Azure ARM confirmed that Security and Other are Sentinel-onboarded. |

The earlier Management-source replay remains historical evidence. The [scheduled rule review](../../terraform/stacks/03-detection-engineering/README.md#t-05-scheduled-rule-review) records the current Terraform and backend status.

## Offline alert, incident and cleanup simulation

The [PowerShell simulation](../../tests/detections/Simulate-T05Response.ps1) uses the prepared normalized result from the synthetic [`positive-secret` fixture](../../tests/detections/t-05-sequence-fixture.kql). It checks the local rule settings and rendered time-slice expressions, models the alert and incident, and verifies cleanup in memory. Run it from the Detection repository root:

```powershell
& ./tests/detections/Simulate-T05Response.ps1
```

| Check | Observed simulation result |
| --- | --- |
| Event sequence | At 00:00 UTC on 2026-01-15 the pilot signs in. At 00:10 the separate grantor assigns access at the exact dummy-secret scope. At 00:20 the same pilot reads the dummy secret with HTTP 200. The sign-in-to-read interval is 20 minutes. |
| Denied reads | The simulated reads at 00:02 before the grant and at 00:22 after its revocation both return HTTP 403 while the dummy secret is active. Neither adds a match. |
| Scheduled slices | Simulated clocks 00:40, 00:45 and 00:50 UTC select adjacent five-minute slices with 0, 1 and 0 matches. The 00:45 slice covers `[00:20, 00:25)` UTC and includes both the successful read and the post-revocation control. |
| Alert | One Medium alert, `sim-alert-1`, includes the pilot Account, the vault AzureResource, the secret grant scope, grantor, role assignment and synthetic read reference. |
| Incident | One Medium incident, `sim-incident-1`, references exactly `sim-alert-1`. |
| Cleanup | The pilot grant is revoked immediately after the HTTP 200. Final cleanup soft-deletes the dummy secret and retains its recovery record, removes the custodian grant and test-only client and proxy, and returns the simulated rule to disabled. The unrelated grant, vault, Private Endpoint, DNS and diagnostic route remain in the model. A second cleanup changes nothing. |

This run used local files and synthetic objects only. It did not execute KQL, run the Sentinel scheduler or create Azure alerts or incidents. The [live pilot run](../../tests/detections/t-05-live-runbook.md#scheduled-alert-and-incident-evidence) remains open, including its positive scheduled execution, alert, incident and cleanup evidence.

## Planned pilot live run

The [live runbook](../../tests/detections/t-05-live-runbook.md) and private client requirements are prepared. The client and its temporary Landing Zone NSG rule require approval. A pilot preflight from the VM and effective custodian access remain open. No new pilot authentication, grant, secret read or cleanup was executed for this preparation.

The [dummy-secret and RBAC procedure](../../tests/detections/t-05-dummy-secret-and-rbac.md) records the read-only permission check and proposes the existing Security operator as the custodian. That identity is distinct from the pilot and requires a temporary, exact-scope delete assignment for the live run. The verified built-in pilot role is Key Vault Secrets User. No secret or role was created.

The historical ten-resource client plan included a NAT gateway and a public IP. Corp policy rejected the public IP during the approved partial deployment. An approved rollback removed the subnet, NIC and NAT gateway. The current private client remote plan shows zero changes with the deployment guard disabled. Azure readback confirmed the Project 01 temporary rule is absent. Client deployment and the live pilot sequence remain pending. The new hub egress proposal describes the remaining dependencies.

| Observation | Result |
| --- | --- |
| Private client, DNS, TLS and approved sign-in path | Pending |
| Pilot interactive sign-in and pre-grant RBAC denial | Pending |
| Administrator's exact-scope grant and pilot HTTP 200 | Pending |
| Three-stage sequence and denied-event exclusions | Pending |
| Revocation, post-revocation denial, secret soft delete and client cleanup | Pending |

## Scheduled-rule preflight after forwarding correction

At **2026-12-29 15:04 UTC**, the deployed T-05 KQL matched the local render and returned zero matches when executed interactively in Security. The rule remained disabled. The exact-rule Health and Audit queries both returned zero records since the forwarding correction. The temporary Project 01 rule was absent, and both Activity routes were verified. The [runtime procedure](../../tests/detections/t-05-sentinel-runtime.md#verification-window-after-forwarding-correction) records how to capture the scheduled no-match run and both rule changes during an approved window.
