# Hunting query catalog

Use Git history to version the KQL. Each filename begins with a stable hunt ID. Use local values for workspace, tenant, principal and resource identifiers. Start from the Security Logs context and follow the [hunting strategy](../docs/threat-hunting-strategy.md).

| ID | Hunt | Evidence and status |
| --- | --- | --- |
| H-01 | Historical Key Vault Access | Reviewed · Expected Lab Activity for the observed lab read · [lifecycle KQL](key-vault/h-01-historical-key-vault-access.kql) · [run report](../reports/threat-hunting/h-01-historical-key-vault-access.md) |
| H-02 | Unusual Sign-in Patterns | Executed · Insufficient Telemetry for a representative pilot baseline · [KQL](identity/h-02-unusual-sign-in-patterns.kql) · [run report](../reports/threat-hunting/h-02-unusual-sign-in-patterns.md) |
| H-03 | Unexpected Privilege Assignments | Executed · Prioritized changes explained by infrastructure provisioning and tests · [KQL](azure/h-03-unexpected-privilege-assignments.kql) · [run report](../reports/threat-hunting/h-03-unexpected-privilege-assignments.md) |
| H-04 | Suspicious Group Membership Changes | Executed · SOC and emergency-group changes matched lab evidence. One application-initiated group change remains inconclusive. [KQL](identity/h-04-suspicious-group-membership-changes.kql) · [run report](../reports/threat-hunting/h-04-suspicious-group-membership-changes.md) |
| H-05 | Unusual Service Principal Activity | Executed as a bounded review · Insufficient Telemetry for a per-principal anomaly baseline · [KQL](identity/h-05-unusual-service-principal-activity.kql) · [run report](../reports/threat-hunting/h-05-unusual-service-principal-activity.md) |
| H-06 | Abnormal Secret Access Patterns | Executed · One authorized lab read and one denied control. Insufficient Telemetry for a representative access baseline. [KQL](key-vault/h-06-abnormal-secret-access-patterns.kql) · [run report](../reports/threat-hunting/h-06-abnormal-secret-access-patterns.md) |
| H-07 | Monitoring Configuration Changes | Executed · Confirmed historical Sentinel Audit gap at the original scope. Delivery verified after the approved correction. [KQL](azure/h-07-monitoring-configuration-changes.kql) · [run report](../reports/threat-hunting/h-07-monitoring-configuration-changes.md) |
| H-08 | Historical Identity-to-Secret Correlation | Executed · One verified managed-identity lifecycle and zero complete interactive pilot sequences. [KQL](correlation/h-08-historical-identity-to-secret.kql) · [run report](../reports/threat-hunting/h-08-historical-identity-to-secret.md) |

Add query directories when the first query in that category is ready. Keep scheduled detection KQL in [detections](../detections/README.md).
