# T-10 | Responder access test

Status: Responder access test and cleanup verified. The pilot changed the synthetic incident from New to Active, and the operator closed it. The temporary Responder membership was removed and the Reader membership was retained. [T-09](../T-09-soc-rbac/README.md#responder-pilot-removal-verification) records the final directory membership check. Use the [Reader result](04-security-workspace-write-permissions.txt) as the prior baseline for the same identity and workspace.

## 1. Prepare one synthetic incident as the lab administrator

Use the Sentinel incident API in a new local PowerShell window using the existing administrator Azure CLI session. This tests the Sentinel workspace directly. Incidents manually created through Sentinel Azure or ARM may be absent from the Defender incident queue. Use a single approved test incident in `law-alz-security-weu`. Confirm that the workspace has no automation rules before creating it.

```powershell
$workspace = az monitor log-analytics workspace show --subscription sub-platform-security -g rg-alz-security-weu -n law-alz-security-weu --query id -o tsv
if ($LASTEXITCODE -ne 0 -or !$workspace) { throw 'Security workspace lookup failed.' }
$tenant = az account show --subscription sub-platform-security --query tenantId -o tsv
if ($LASTEXITCODE -ne 0 -or !$tenant) { throw 'Lab tenant lookup failed.' }
$actor = az account show --query user.name -o tsv
if ($LASTEXITCODE -ne 0 -or !$actor -or $actor -like 'zt-pilot-01@*') {
    throw 'Create the synthetic incident from the administrator session.'
}

$base = "https://management.azure.com${workspace}/providers/Microsoft.SecurityInsights"
$raw = az rest --method get --url "$base/automationRules?api-version=2025-09-01" -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'Could not verify automation rules.' }
$rules = $raw | Out-String | ConvertFrom-Json
if ($null -eq $rules.value -or $rules.nextLink -or @($rules.value).Count -gt 0) {
    throw 'Review the automation rules before creating the test incident.'
}

$incidentId = [guid]::NewGuid().ToString()
$testTitle = "T-10 SOC Responder RBAC Test $([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss'))"
$incidentUrl = "$base/incidents/${incidentId}?api-version=2025-09-01"

function Write-TestIncident($uri, $body) {
    $payload = Join-Path $env:TEMP ("t10-incident-" + [guid]::NewGuid() + ".json")
    try {
        $json = $body | ConvertTo-Json -Depth 8
        [IO.File]::WriteAllText($payload, $json, [Text.UTF8Encoding]::new($false))
        $response = az rest --method put --url $uri --body "@$payload" -o json 2>&1
        if ($LASTEXITCODE -ne 0) { throw 'Incident write failed. Inspect the error privately.' }
        $response | Out-String | ConvertFrom-Json
    } finally {
        if (Test-Path -LiteralPath $payload -PathType Leaf) { Remove-Item -LiteralPath $payload }
    }
}

$created = Write-TestIncident $incidentUrl @{
    properties = @{
        title = $testTitle
        description = 'Synthetic SOC Responder role validation. No real security incident.'
        severity = 'Low'
        status = 'New'
    }
}
if ($created.properties.title -ne $testTitle -or $created.properties.status -ne 'New') {
    throw 'The expected synthetic incident was not verified.'
}
"Lab incident: $testTitle"
"Initial status: $($created.properties.status)"
```

Keep these variables and the function in the same PowerShell window. Leave the regular administrator session open separately.

The operator reported creating `T-10 SOC Responder RBAC Test 20261227-163150`. Independent ARM readback on 2026-12-27 at 16:32:31 UTC confirmed one matching incident in `law-alz-security-weu` with severity Low and status New.

## 2. Sign in as the pilot in the temporary CLI profile

In the PowerShell window containing the test variables, switch to a new temporary profile and use the fresh pilot sign-in. Complete the Microsoft device sign-in in a private browser window as **ZT Pilot Employee 01**. Avoid screenshots of the device code and sign-in name.

```powershell
$env:AZURE_CONFIG_DIR = Join-Path ([System.IO.Path]::GetTempPath()) ('t10-responder-' + [guid]::NewGuid())
az login --tenant $tenant --use-device-code --allow-no-subscriptions --output none
if ($LASTEXITCODE -ne 0) { throw 'Pilot sign-in did not complete.' }
$signedIn = az account show --query user.name -o tsv
if ($LASTEXITCODE -ne 0 -or $signedIn -notlike 'zt-pilot-01@*') {
    throw 'Stop and sign in as the pilot account.'
}
```

## 3. Inspect the pilot permissions

Run this read-only check in the pilot terminal. Compare its outputs with the expected results below.

```powershell
$raw = az rest --method get --url "https://management.azure.com${workspace}/providers/Microsoft.Authorization/permissions?api-version=2022-04-01" -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'The permission listing did not complete.' }
$permissions = $raw | Out-String | ConvertFrom-Json
if (!$permissions.value -or $permissions.nextLink) {
    throw 'The permission listing is empty or incomplete.'
}
"UTC: $([DateTime]::UtcNow.ToString('u'))"
'Pilot: ZT Pilot Employee 01'
'Workspace: law-alz-security-weu'
$actions = @(
    'Microsoft.SecurityInsights/incidents/write'
    'Microsoft.SecurityInsights/alertRules/write'
    'Microsoft.Authorization/roleAssignments/write'
    'Microsoft.SecurityInsights/automationRules/write'
)
foreach ($action in $actions) {
    $granted = $false
    foreach ($permission in $permissions.value) {
        $allowed = @($permission.actions | Where-Object { $action -like $_ }).Count -gt 0
        $excluded = @($permission.notActions | Where-Object { $action -like $_ }).Count -gt 0
        if ($allowed -and !$excluded) { $granted = $true }
    }
    "${action} granted: $granted"
}
```

```text
Microsoft.SecurityInsights/incidents/write             expected True
Microsoft.SecurityInsights/alertRules/write            expected False
Microsoft.Authorization/roleAssignments/write          expected False
Microsoft.SecurityInsights/automationRules/write       expected True
```

The Responder role includes automation-rule operations. This is a read-only permission check. Capture the UTC time, pilot alias, workspace and actual results in `05-responder-permissions.png`.

The operator ran the permission inspection as the pilot on 2026-12-27 at 16:36:16 UTC. Incident and automation-rule write were granted. Sentinel analytics-rule and Azure role-assignment write were absent in the permission listing. See the [sanitized transcript](05-responder-permissions.txt).

## 4. Change only the synthetic incident from New to Active

Continue in the same verified pilot terminal. The test checks the incident title, status and version before writing. It reads the persisted status back from ARM.

```powershell
$signedIn = az account show --query user.name -o tsv
if ($LASTEXITCODE -ne 0 -or $signedIn -notlike 'zt-pilot-01@*') {
    throw 'Stop and sign in as the pilot account.'
}
$raw = az rest --method get --url $incidentUrl -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'The pilot could not read the test incident.' }
$current = $raw | Out-String | ConvertFrom-Json
if ($current.properties.title -ne $testTitle -or $current.properties.status -ne 'New' -or !$current.etag) {
    throw 'The response did not match the identified New test incident.'
}
$updated = Write-TestIncident $incidentUrl @{
    etag = $current.etag
    properties = @{
        title = $current.properties.title
        description = $current.properties.description
        severity = $current.properties.severity
        status = 'Active'
    }
}
if ($updated.properties.title -ne $testTitle -or $updated.properties.status -ne 'Active') {
    throw 'The write did not return the expected incident status.'
}
$readback = az rest --method get --url $incidentUrl --query '{title:properties.title,status:properties.status}' -o json 2>&1
if ($LASTEXITCODE -ne 0) { throw 'Could not verify the persisted status.' }
$observed = $readback | Out-String | ConvertFrom-Json
if ($observed.title -ne $testTitle -or $observed.status -ne 'Active') {
    throw 'Persisted status did not match the expected change.'
}
"UTC: $([DateTime]::UtcNow.ToString('u'))"
'Pilot: ZT Pilot Employee 01'
'Workspace: law-alz-security-weu'
"Lab incident: $testTitle"
"Status before: $($current.properties.status)"
"Status after: $($observed.status)"
```

Capture the result as `06-responder-incident-status-update.png`. Save both screenshots in this evidence directory. Keep account sign-in names, object IDs, tenant or subscription IDs, incident IDs, and API URLs with identifiers out of the images. Record the observed results and any limitations.

The operator changed the identified incident from New to Active as the pilot at 16:37:13 UTC on 2026-12-27. The pilot read back the updated status. Independent ARM readback at 16:37:56 UTC confirmed Active. See the reviewed status-change screenshot and the [sanitized transcript](06-responder-incident-status-update.txt).

The operator closed the synthetic incident after testing. ARM readback at 16:47:51 UTC on 2026-12-27 confirmed Closed, with BenignPositive classification and reason SuspiciousButExpected. The service reported the last modification at 16:44:37 UTC. The approved [temporary membership removal](../T-09-soc-rbac/README.md#responder-pilot-removal-verification) updated the existing Responder group. Entra confirmed it was empty and the pilot remained in the Reader group. Terraform returned exit code 0 on the repeat plan. Sign out of the isolated pilot CLI profile with `az logout` when finished.

See the [Sentinel incident API](https://learn.microsoft.com/en-us/rest/api/securityinsights/incidents/create-or-update?view=rest-securityinsights-2025-09-01), [manual Sentinel incident guidance](https://learn.microsoft.com/en-us/azure/sentinel/create-incident-manually) and [role permissions](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/security#microsoft-sentinel-responder).
