[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# This reference model checks the documented contract. It does not evaluate KQL.
function Get-ModeledMatches {
    param($SignIns, $Grant, $Read, $ExpectedRole, $Vault, $Secret)

    if ($null -eq $Grant -or $null -eq $Read -or -not $Grant.Completed -or $Read.Status -ne 200 -or
        -not $Read.Reference -or -not $Grant.Recipient -or -not $Read.Caller) {
        return
    }
    if ($Grant.Role -ne $ExpectedRole -or $Read.Vault -ne $Vault -or $Read.Secret -ne $Secret -or
        $Grant.Scope -notin @($Vault, $Secret) -or $Read.Caller -ne $Grant.Recipient -or
        $Read.Tenant -ne $Grant.Tenant -or $Grant.Second -ge $Read.Second) {
        return
    }
    $eligible = $SignIns | Where-Object {
        $_.Success -and $_.Principal -eq $Grant.Recipient -and $_.Tenant -eq $Grant.Tenant -and
        $_.Second -lt $Grant.Second -and ($Read.Second - $_.Second) -le 1800
    }
    foreach ($group in ($eligible | Group-Object Id)) {
        $latest = $group.Group | Sort-Object Second -Descending | Select-Object -First 1
        [pscustomobject]@{ Reference = $Read.Reference; DurationSeconds = $Read.Second - $latest.Second }
    }
}

$fixture = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 't-05-sequence-fixture.kql')
$caseBlock = [regex]::Match($fixture, '(?s)let FixtureCases = datatable\([^)]+\)\s*\[(?<rows>.*?)\]')
if (-not $caseBlock.Success) { throw 'T-05 fixture case table not found.' }
$cases = @([regex]::Matches($caseBlock.Groups['rows'].Value, '"(?<name>[a-z0-9-]+)"\s*,\s*\d+') |
    ForEach-Object { $_.Groups['name'].Value })
if ($cases.Count -ne 23 -or @($cases | Sort-Object -Unique).Count -ne 23) {
    throw 'T-05 fixture should contain 23 distinct cases.'
}

$inputs = @{}
foreach ($name in 'TenantId', 'PilotId', 'OtherPrincipal', 'AdminId', 'VaultId') {
    $value = [regex]::Match($fixture, "(?m)^let Fixture$name = ""([^""]+)"";")
    if (-not $value.Success) { throw "Missing Fixture$name." }
    $inputs[$name] = $value.Groups[1].Value
}
$vault = $inputs.VaultId
$secret = "$vault/secrets/dummy"
$renderer = Join-Path $PSScriptRoot '../../detections/correlation/Render-T05.ps1'
$query = & $renderer -StartUtc '2026-01-15T00:00:00Z' -EndUtc '2026-01-16T00:00:00Z' -EntraWorkspaceId $inputs.TenantId -DirectoryTenantId $inputs.TenantId -PilotObjectId $inputs.PilotId -LabVaultResourceId $vault -LabSecretName 'dummy'
if ($query -match '__[A-Z_]+__' -or $query -notmatch 'let T02SignIns = \(' -or
    $query -notmatch 'let T03RoleGrants = \(' -or $query -notmatch 'let T04SecretReads = \(') {
    throw 'T-05 rendering with synthetic inputs failed.'
}

$role = 'Key Vault Secrets User'
$expected = @{
    'positive-secret'          = 1200
    'positive-vault-at-30m'    = 1800
    'positive-repeated-signin' = 1140
}
$results = foreach ($case in $cases) {
    $times = switch ($case) {
        'missing-signin'           { }
        'positive-repeated-signin' { 0; 60; 60 }
        'grant-before-signin'      { 720 }
        default                   { 0 }
    }
    $signIns = @(foreach ($second in $times) {
        [pscustomobject]@{
            Id = "$case-signin"
            Second = $second
            Principal = $inputs.PilotId
            Tenant = $inputs.TenantId
            Success = $case -ne 'failed-signin'
        }
    })
    $grant = if ($case -ne 'missing-grant') {
        @{
            Second = 600
            Completed = $case -ne 'failed-grant'
            Actor = if ($case -eq 'actor-is-pilot-wrong-recipient') { $inputs.PilotId } else { $inputs.AdminId }
            Recipient = switch ($case) {
                'missing-recipient'                { '' }
                'actor-is-pilot-wrong-recipient'   { $inputs.OtherPrincipal }
                default                           { $inputs.PilotId }
            }
            Tenant = if ($case -eq 'wrong-tenant') { 'fixture-other-tenant' } else { $inputs.TenantId }
            Scope = switch ($case) {
                'positive-vault-at-30m'     { $vault }
                'wrong-grant-vault'        { "$vault-other/secrets/dummy" }
                'wrong-secret-grant-scope' { "$vault/secrets/another" }
                default                    { $secret }
            }
            Role = if ($case -eq 'wrong-role') { 'Reader' } else { $role }
        }
    }
    $read = if ($case -ne 'missing-read') {
        $readVault = if ($case -eq 'wrong-read-vault') { "$vault-other" } else { $vault }
        @{
            Second = switch ($case) {
                'positive-vault-at-30m' { 1800 }
                'outside-30m'          { 1801 }
                'read-before-grant'    { 480 }
                'grant-equals-read'    { 600 }
                default                { 1200 }
            }
            Vault = $readVault
            Secret = "$readVault/secrets/dummy"
            Status = if ($case -eq 'denied-read') { 403 } else { 200 }
            Caller = switch ($case) {
                'missing-caller' { '' }
                'wrong-caller'   { $inputs.OtherPrincipal }
                default          { $inputs.PilotId }
            }
            Tenant = $inputs.TenantId
            Reference = if ($case -eq 'missing-read-reference') { '' } else { $case }
        }
    }
    $matches = @(Get-ModeledMatches $signIns $grant $read $role $vault $secret)
    if ($expected.ContainsKey($case)) {
        if ($matches.Count -ne 1 -or $matches[0].Reference -ne $case -or $matches[0].DurationSeconds -ne $expected[$case]) {
            throw "Modeled positive or duration mismatch: $case."
        }
    } elseif ($matches.Count -ne 0) {
        throw "Unexpected modeled match: $case."
    }
    [pscustomobject]@{ Case = $case; Matches = $matches.Count }
}
if (@($results | Where-Object Matches -eq 1).Count -ne 3) { throw 'Expected three distinct positive cases.' }
[pscustomobject]@{
    Mode = 'Offline contract model and renderer smoke check'
    PositiveControls = @($results | Where-Object Matches -eq 1).Case
    NegativeControlsPassed = @($results | Where-Object Matches -eq 0).Count
} | ConvertTo-Json -Depth 3
