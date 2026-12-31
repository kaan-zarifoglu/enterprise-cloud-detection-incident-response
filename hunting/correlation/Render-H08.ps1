[CmdletBinding()]
param(
    [datetimeoffset] $StartUtc = '2026-12-01T00:00:00Z',
    [datetimeoffset] $EndUtc = '2026-12-30T14:10:00Z',
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $EntraWorkspaceId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $ManagementWorkspaceId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $DirectoryTenantId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $PilotObjectId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $KeyVaultAudienceAppId,
    [Parameter(Mandatory)]
    [ValidatePattern('^/subscriptions/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}/resourceGroups/[a-z0-9._()-]+/providers/Microsoft\.KeyVault/vaults/[a-z0-9-]+\z')]
    [string] $LabVaultResourceId
)

$ErrorActionPreference = 'Stop'
if ($EndUtc -le $StartUtc) {
    throw 'The end of the historical interval must be later than its start.'
}

$hunting = Split-Path -Parent $PSScriptRoot
$start = $StartUtc.ToUniversalTime().ToString('o')
$grantStart = $StartUtc.AddMinutes(-30).ToUniversalTime().ToString('o')
$end = $EndUtc.ToUniversalTime().ToString('o')
$h03 = (Get-Content -Raw -LiteralPath (Join-Path $hunting 'azure/h-03-unexpected-privilege-assignments.kql')).Trim()
$h06 = (Get-Content -Raw -LiteralPath (Join-Path $hunting 'key-vault/h-06-abnormal-secret-access-patterns.kql')).Trim()
$h08 = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'h-08-historical-identity-to-secret.kql')).Trim()
$h03 = $h03 -replace '(?m)^let StartUtc = datetime\([^)]+\);', "let StartUtc = datetime($grantStart);"
$h03 = $h03 -replace '(?m)^let EndUtc = datetime\([^)]+\);', "let EndUtc = datetime($end);"
$h06 = $h06 -replace '(?m)^let (StartUtc|ReviewStartUtc) = datetime\([^)]+\);', ('let $1 = datetime(' + $start + ');')
$h06 = $h06 -replace '(?m)^let EndUtc = datetime\([^)]+\);', "let EndUtc = datetime($end);"

$rendered = @('let H03Results = () {', $h03, '};', 'let H06Results = () {', $h06, '};', $h08) -join [Environment]::NewLine
$replacements = @{
    '__H08_START_UTC__' = $start
    '__H08_END_UTC__' = $end
    '__ENTRA_WORKSPACE_ID__' = $EntraWorkspaceId
    '__MANAGEMENT_WORKSPACE_ID__' = $ManagementWorkspaceId
    '__DIRECTORY_TENANT_ID__' = $DirectoryTenantId
    '__PILOT_OBJECT_ID__' = $PilotObjectId
    '__KEY_VAULT_AUDIENCE_APP_ID__' = $KeyVaultAudienceAppId
    '__LAB_VAULT_RESOURCE_ID__' = $LabVaultResourceId
}
foreach ($placeholder in $replacements.Keys) {
    $rendered = $rendered.Replace($placeholder, [string] $replacements[$placeholder])
}
if ($rendered -match '__[A-Z_]+__') {
    throw 'The historical hunt query contains an unresolved input.'
}
$rendered
