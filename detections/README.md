# Detection queries

Keep one versioned KQL file per signal or detection under `identity/`, `azure/`, `key-vault/` or `correlation/`. Record source dependencies, query window, entity fields, false-positive considerations and the test ID. Add severity and scheduling metadata when a query is promoted to an analytics rule.

Start with the [T-02 contract](../tests/detections/t-02-successful-interactive-pilot-sign-in.md). Use one canonical source per Entra category and follow the [routing decision](../docs/decisions/0003-log-routing.md). Keep live workspace and pilot IDs in local inputs or ephemeral query copies. Review the rendered KQL before validating an environment-specific rule.

Use the [T-05 renderer](correlation/Render-T05.ps1) to combine the three versioned signal queries with the correlation. See the [T-05 test contract](../tests/detections/t-05-identity-to-secret.md) for inputs and controls.
