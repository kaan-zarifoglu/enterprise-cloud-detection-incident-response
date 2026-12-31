# T-10 | SOC Reader least-privilege tests

Status: Reader checks complete. Portal read access, the Management portal denial and the scoped write-permission inspection were documented. The assigned test identity is the existing Project 02 lab account, **ZT Pilot Employee 01**. [T-09](../T-09-soc-rbac/README.md#pilot-membership-verification) verifies its membership and scoped grants. Record the UTC time, test identity alias, resource, operation and observed result for each test. The tests below use read operations.

The separate [Responder test](responder-test.md) was executed. The synthetic incident was closed and the temporary membership was removed and verified.

## Reviewed evidence

| Check | Observed result | Evidence |
| --- | --- | --- |
| Defender incident view on the Security workspace | The pilot display name and the `law-alz-security-weu` workspace filter are visible. The view loaded with zero matching items. | Incident read |
| Security workspace Log Analytics query | The seven-day StorageBlobLogs aggregate returned 126 events. The screenshot confirms the workspace, query and count. The account menu is outside the capture, so the operator supplied the screenshot as a pilot test. | Log query |
| Unrelated Management workspace portal access | Azure portal displayed You don't have access and portal error code 401. The message identifies the pilot and a denied subscription resource read while opening `law-alz-management-weu`. This is a portal navigation denial. A direct ARM request to the workspace was not captured. | Portal access denied |
| Incident and RBAC write permissions | On 2026-12-27 at 11:53:15 UTC, the ARM permission listing for the Security workspace did not grant either incident write or role assignment write to the pilot. Both evaluated to False. The check used a read request. | [Sanitized result transcript](04-security-workspace-write-permissions.txt) |

The portal screenshots are operator-supplied and their capture times are not visible. The CLI screenshot shows a UTC timestamp. Its original contains the pilot sign-in name and is retained in the Git-ignored raw evidence directory.

## 1. Start a fresh pilot session

Open a private browser window and sign in to the lab tenant as ZT Pilot Employee 01. Use the account menu to confirm the pilot session before each portal test. Keep the administrator session in a separate window. Avoid capturing the sign-in flow or credentials.

## 2. Positive | Sentinel incident read

In Microsoft Defender, open **Investigation & response > Incidents & alerts > Incidents**. Filter to `law-alz-security-weu` using the Workspace filter. The assigned workspace should be available and the incident list should load successfully. A successfully loaded empty list is acceptable. A missing workspace filter or a general empty queue is inconclusive.

Capture `01-sentinel-incidents-read.png` with the workspace filter and the completed result visible. If portal discovery is ambiguous, use the ARM incident list check below and record Defender portal visibility separately.

## 3. Positive | Log query on the Security workspace

In Azure portal, open **Log Analytics workspaces > law-alz-security-weu > Logs**. Confirm that the query scope names the Security workspace. Run this aggregate:

```kusto
StorageBlobLogs
| where TimeGenerated >= ago(7d)
| summarize Events = count()
```

A successful query returning a count row passes, including a count of zero. Capture `02-security-workspace-log-query.png` with the scope, query and count visible.

## 4. Negative | Management workspace access

Start a dedicated **local** PowerShell window using the existing administrator Azure CLI session. Resolve the real resource paths, switch that terminal to a temporary CLI profile, and sign in interactively as the pilot. Complete device sign-in only on Microsoft's sign-in page. If the tenant blocks this sign-in flow, record that blocker separately.

```powershell
$security = az monitor log-analytics workspace show --subscription sub-platform-security -g rg-alz-security-weu -n law-alz-security-weu --query id -o tsv
if ($LASTEXITCODE -ne 0 -or !$security) { throw 'Security scope lookup failed.' }
$management = az monitor log-analytics workspace show --subscription sub-platform-management -g rg-alz-management-weu -n law-alz-management-weu --query id -o tsv
if ($LASTEXITCODE -ne 0 -or !$management) { throw 'Management scope lookup failed.' }
$tenant = az account show --subscription sub-platform-security --query tenantId -o tsv
if ($LASTEXITCODE -ne 0 -or !$tenant) { throw 'Lab tenant lookup failed.' }

$env:AZURE_CONFIG_DIR = Join-Path ([System.IO.Path]::GetTempPath()) ('t10-pilot-' + [guid]::NewGuid())
az login --tenant $tenant --use-device-code --allow-no-subscriptions --output none
if ($LASTEXITCODE -ne 0) { throw 'Pilot sign-in did not complete.' }
$signedIn = az account show --query user.name -o tsv
if ($LASTEXITCODE -ne 0 -or $signedIn -notlike 'zt-pilot-01@*') {
    throw 'Stop and sign in as the pilot account.'
}
```

In that terminal, run the following check. It captures the detailed response locally and prints a sanitized result. Expect an explicit authorization denial for the known Management workspace. Success is a failed negative test. Other failures are inconclusive.

```powershell
$response = az rest --method get --url "https://management.azure.com${management}?api-version=2023-09-01" --query name -o tsv 2>&1
$code = $LASTEXITCODE
"UTC: $([DateTime]::UtcNow.ToString('u'))"
'Pilot: ZT Pilot Employee 01'
'Target: law-alz-management-weu'
if ($code -eq 0) {
    'FAIL: The pilot could read the Management workspace.'
} elseif (($response | Out-String) -match 'AuthorizationFailed|Forbidden') {
    'PASS: Azure denied read access to the Management workspace.'
} else {
    'INCONCLUSIVE: The response did not confirm an authorization denial.'
}
```

Capture `03-management-workspace-read-denied.png` with the pilot alias, target and actual result visible.

## 5. Negative permission check | Incident and role assignment writes

Use the same verified pilot terminal. Query the caller's ARM permissions on the Security workspace. This checks whether these actions are granted at that scope and does not send any write requests. If the endpoint fails, keep the test inconclusive and record the reason.

```powershell
$raw = az rest --method get --url "https://management.azure.com${security}/providers/Microsoft.Authorization/permissions?api-version=2022-04-01" -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'The permission listing did not complete.' }
$permissions = $raw | Out-String | ConvertFrom-Json
if ($permissions.nextLink -or $null -eq $permissions.value) {
    throw 'The permission listing is incomplete.'
}
"UTC: $([DateTime]::UtcNow.ToString('u'))"
'Pilot: ZT Pilot Employee 01'
'Target: law-alz-security-weu'
foreach ($action in 'Microsoft.SecurityInsights/incidents/write', 'Microsoft.Authorization/roleAssignments/write') {
    $granted = $false
    foreach ($permission in $permissions.value) {
        $allowed = @($permission.actions | Where-Object { $action -like $_ }).Count -gt 0
        $excluded = @($permission.notActions | Where-Object { $action -like $_ }).Count -gt 0
        if ($allowed -and !$excluded) { $granted = $true }
    }
    "${action} granted: $granted"
}
```

Expect `False` for both actions. Capture `04-security-workspace-write-permissions.png` and record it as a permission inspection. An actual denied write request is a separate test.

## Optional | ARM incident list confirmation

If the portal test is unclear, the following read confirms whether the pilot can list incidents at the target workspace. The output shows only an incident count. Record it as ARM evidence, separately from any unverified Defender portal view.

```powershell
$r = az rest --method get --url "https://management.azure.com${security}/providers/Microsoft.SecurityInsights/incidents?api-version=2025-09-01" --query 'value[].name' -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'The pilot incident list read did not succeed.' }
$ids = $r | Out-String | ConvertFrom-Json
'Pilot: ZT Pilot Employee 01'
'Scope: law-alz-security-weu'
"Incident list read succeeded. Incidents in response: $(@($ids | Where-Object { $_ }).Count)"
```

If used, capture `05-sentinel-incidents-arm-read.png`. When finished, run `az logout` in the isolated pilot terminal and close the terminal and private browser window.

## Evidence handling

Keep original PNGs in private storage. Keep only the pilot display name, lab resource names, operation and result visible. Mask sign-in names, email addresses, tenant, subscription, object and request IDs, browser URLs containing those IDs, and any incident or raw log details. Additional permissions, failures and limitations belong in the test results. Keep unexecuted tests marked pending.

References include [Defender portal workspace access](https://learn.microsoft.com/en-us/azure/sentinel/workspaces-defender-portal), [Azure CLI configuration isolation](https://learn.microsoft.com/en-us/cli/azure/azure-cli-configuration) and [ARM caller permissions](https://learn.microsoft.com/en-us/rest/api/authorization/permissions/list-for-resource).

The seven-day StorageBlobLogs query returned 126 events.

![The seven-day StorageBlobLogs query returned 126 events.](screenshots/02-security-workspace-log-query.png)
