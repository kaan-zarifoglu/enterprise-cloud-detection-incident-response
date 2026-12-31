[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-Simulation($Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

function Invoke-SimulatedSecretGet($State, $Time, [string]$Reference) {
    Assert-Simulation $State.SecretActive 'The RBAC control requires an active secret.'
    $status = if ($State.Grants.Contains($pilotGrant)) { 200 } else { 403 }
    [pscustomobject]@{ Utc = $Time; Status = $status; Reference = $Reference }
}

function Remove-SimulatedTestState($State) {
    $changes = 0
    if ($State.Grants.Remove($pilotGrant)) { $changes++ }
    if ($State.SecretActive) {
        Assert-Simulation ($State.Grants.Contains($custodianGrant)) 'Missing simulated custodian grant.'
        $State.SecretActive = $false
        $State.RecoveryRecord = $true
        $changes++
    }
    if ($State.Grants.Remove($custodianGrant)) { $changes++ }
    if ($State.TestAssets.Remove('client')) { $changes++ }
    if ($State.TestAssets.Remove('proxy')) { $changes++ }
    if ($State.RuleEnabled) {
        $State.RuleEnabled = $false
        $changes++
    }
    $changes
}

$repo = Join-Path $PSScriptRoot '../..'
$rule = Get-Content -Raw (Join-Path $repo 'terraform/stacks/03-detection-engineering/t05_scheduled_rule.tf')
$renderer = Get-Content -Raw (Join-Path $repo 'detections/correlation/Render-T05.ps1')
$fixture = Get-Content -Raw (Join-Path $PSScriptRoot 't-05-sequence-fixture.kql')

$settings = [ordered]@{
    severity                 = '"Medium"'
    enabled                  = 'false'
    query_frequency          = '"PT5M"'
    trigger_operator         = '"GreaterThan"'
    trigger_threshold        = '0'
    aggregation_method       = '"AlertPerResult"'
    create_incident_enabled  = 'true'
}
foreach ($setting in $settings.GetEnumerator()) {
    Assert-Simulation ($rule -match "(?m)^\s*$($setting.Key)\s*=\s*$($setting.Value)\s*$") "Unexpected T-05 setting $($setting.Key)."
}
Assert-Simulation ($rule -match '(?s)\bincident\s*\{[^{}]*\bgrouping\s*\{\s*enabled\s*=\s*false\s*\}') 'Incident grouping changed.'
foreach ($expression in @(
    'T05ReadWindowEnd = bin(now(), 5m) - 20m',
    'T05ReadWindowStart = T05ReadWindowEnd - 5m',
    'ReadUtc >= T05ReadWindowStart and ReadUtc < T05ReadWindowEnd'
)) {
    Assert-Simulation ($renderer.Contains($expression)) "Scheduled slice changed: $expression."
}
Assert-Simulation ($fixture -match '(?m)^\s*"positive-secret", 0,') 'Missing positive-secret fixture in slot zero.'

# Use the known normalized positive-secret fixture result as the input to the
# response simulation. The harness does not execute or reimplement the KQL.
$values = @{}
foreach ($name in 'TenantId', 'PilotId', 'AdminId', 'VaultId') {
    $parsed = [regex]::Match($fixture, "(?m)^let Fixture$name = ""([^""]+)"";")
    Assert-Simulation $parsed.Success "Missing Fixture$name."
    $values[$name] = $parsed.Groups[1].Value
}
$start = [datetimeoffset]'2026-01-15T00:00:00Z'
$scope = "$($values.VaultId)/secrets/dummy"
$pilotGrant = "pilot:read:$scope"
$custodianGrant = "custodian:delete:$scope"
$existingGrant = 'existing-unrelated-grant'
$state = @{
    RuleEnabled    = $true
    SecretActive   = $true
    RecoveryRecord = $false
    Grants         = [System.Collections.Generic.List[string]]@($existingGrant, $custodianGrant)
    TestAssets     = [System.Collections.Generic.List[string]]@('client', 'proxy')
    SharedAssets   = @('vault', 'private-endpoint', 'private-dns', 'diagnostic-route')
}
$sharedBefore = $state.SharedAssets -join ','
$before = Invoke-SimulatedSecretGet $state ($start.AddMinutes(2)) 'sim-pre-grant'
$state.Grants.Add($pilotGrant)
$success = Invoke-SimulatedSecretGet $state ($start.AddMinutes(20)) 'positive-secret'
Assert-Simulation ($state.Grants.Remove($pilotGrant)) 'Pilot grant revocation failed.'
$after = Invoke-SimulatedSecretGet $state ($start.AddMinutes(22)) 'sim-post-revocation'
$reads = @($before, $success, $after)
Assert-Simulation (($reads.Status -join ',') -eq '403,200,403') 'Unexpected RBAC control status.'

$result = [pscustomobject]@{
    SignInUtc                = $start
    GrantUtc                 = $start.AddMinutes(10)
    ReadUtc                  = $success.Utc
    PrincipalObjectId        = $values.PilotId
    DirectoryTenantId        = $values.TenantId
    VaultResourceId          = $values.VaultId
    GrantScope               = $scope
    GrantingActorObjectId    = $values.AdminId
    RoleAssignmentResourceId = "$scope/providers/Microsoft.Authorization/roleAssignments/40000000-0000-0000-0000-000000000000"
    ReadCorrelationId        = $success.Reference
}
Assert-Simulation ($result.SignInUtc -lt $result.GrantUtc -and $result.GrantUtc -lt $result.ReadUtc -and
    ($result.ReadUtc - $result.SignInUtc).TotalMinutes -le 30) 'Fixture order or duration changed.'

$runs = foreach ($minute in 40, 45, 50) {
    $clock = $start.AddMinutes($minute)
    $end = $clock.AddMinutes(-20)
    $begin = $end.AddMinutes(-5)
    $matches = @($reads | Where-Object {
        $_.Utc -ge $begin -and $_.Utc -lt $end -and $_.Status -eq 200 -and
        $_.Reference -eq $result.ReadCorrelationId
    })
    [pscustomobject]@{ Clock = $clock.ToString('HH:mm'); Matches = $matches.Count }
}
Assert-Simulation (($runs.Matches -join ',') -eq '0,1,0') 'Unexpected simulated slice match counts.'

$alerts = @(foreach ($run in $runs) {
    if ($state.RuleEnabled -and $run.Matches -gt 0) {
        [pscustomobject]@{
            Id = 'sim-alert-1'
            Rule = 'T-05'
            Severity = 'Medium'
            Clock = $run.Clock
            Account = @{ AadUserId = $result.PrincipalObjectId; AadTenantId = $result.DirectoryTenantId }
            AzureResource = @{ ResourceId = $result.VaultResourceId }
            CustomDetails = @{
                GrantScope = $result.GrantScope
                GrantingActor = $result.GrantingActorObjectId
                RoleAssignment = $result.RoleAssignmentResourceId
                SecretReadReference = $result.ReadCorrelationId
            }
        }
    }
})
$incidents = @(foreach ($alert in $alerts) {
    [pscustomobject]@{ Id = 'sim-incident-1'; AlertId = $alert.Id; Severity = $alert.Severity }
})
Assert-Simulation ($alerts.Count -eq 1 -and $incidents.Count -eq 1 -and
    $incidents[0].AlertId -eq $alerts[0].Id) 'Unexpected simulated alert/incident linkage.'

$cleanupChanges = Remove-SimulatedTestState $state
$repeatChanges = Remove-SimulatedTestState $state
Assert-Simulation ($cleanupChanges -eq 5 -and $repeatChanges -eq 0 -and
    -not $state.RuleEnabled -and -not $state.SecretActive -and $state.RecoveryRecord -and
    $state.Grants.Count -eq 1 -and $state.Grants[0] -eq $existingGrant -and
    $state.TestAssets.Count -eq 0 -and ($state.SharedAssets -join ',') -eq $sharedBefore) 'Cleanup state differs from the baseline.'

[ordered]@{
    Mode = 'Offline simulation'
    HttpStatuses = $reads.Status
    RunsUtc = @($runs)
    Alerts = $alerts
    Incidents = $incidents
    Cleanup = @{
        PilotGrantRevokedAfterRead = $true
        RemainingGrants = @($state.Grants.ToArray())
        SecretActive = $state.SecretActive
        RecoveryRecord = $state.RecoveryRecord
        RemainingTestAssets = @($state.TestAssets.ToArray())
        PreservedSharedAssets = $state.SharedAssets
        RuleEnabled = $state.RuleEnabled
        ChangesOnRepeat = $repeatChanges
    }
} | ConvertTo-Json -Depth 7
