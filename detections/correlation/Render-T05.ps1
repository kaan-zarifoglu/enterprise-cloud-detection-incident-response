[CmdletBinding(DefaultParameterSetName = 'Interactive')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Interactive')] [datetimeoffset] $StartUtc,
    [Parameter(Mandatory, ParameterSetName = 'Interactive')] [datetimeoffset] $EndUtc,
    [Parameter(Mandatory, ParameterSetName = 'Scheduled')] [switch] $Scheduled,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $EntraWorkspaceId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $DirectoryTenantId,
    [Parameter(Mandatory)] [ValidateScript({ $_ -ne [guid]::Empty })] [guid] $PilotObjectId,
    [Parameter(Mandatory)]
    [ValidatePattern('^/subscriptions/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}/resourceGroups/[a-z0-9._()-]+/providers/Microsoft\.KeyVault/vaults/[a-z0-9-]+\z')]
    [string] $LabVaultResourceId,
    [Parameter(Mandatory)] [ValidatePattern('^[a-z0-9-]+\z')] [string] $LabSecretName
)

$ErrorActionPreference = 'Stop'
if (!$Scheduled -and $EndUtc -le $StartUtc) {
    throw 'The end of the source interval must be later than its start.'
}

$detections = Split-Path -Parent $PSScriptRoot
$replacements = @{
    '__ENTRA_WORKSPACE_ID__'   = $EntraWorkspaceId
    '__DIRECTORY_TENANT_ID__'  = $DirectoryTenantId
    '__PILOT_OBJECT_ID__'     = $PilotObjectId
    '__LAB_VAULT_RESOURCE_ID__' = $LabVaultResourceId
    '__LAB_SECRET_NAME__'     = $LabSecretName
}
if (!$Scheduled) {
    $replacements['__START_UTC__'] = $StartUtc.ToUniversalTime().ToString('o')
    $replacements['__END_UTC__'] = $EndUtc.ToUniversalTime().ToString('o')
}
$signals = [ordered]@{
    T02SignIns    = 'identity/t-02-successful-interactive-pilot-sign-in.kql'
    T03RoleGrants = 'azure/t-03-lab-key-vault-role-assignment.kql'
    T04SecretReads = 'key-vault/t-04-lab-key-vault-secret-get.kql'
}

$parts = foreach ($signal in $signals.GetEnumerator()) {
    $query = (Get-Content -Raw -LiteralPath (Join-Path $detections $signal.Value)).Trim()
    if ($signal.Key -eq 'T03RoleGrants') {
        $managementSource = 'workspace("__MANAGEMENT_WORKSPACE_ID__").AzureActivity'
        if (!$query.Contains($managementSource)) {
            throw 'The expected T-03 Activity source could not be resolved.'
        }
        $query = $query.Replace($managementSource, 'AzureActivity')
    }
    if ($Scheduled) {
        $query = $query.Replace('datetime(__START_UTC__)', 'T05ReadWindowStart - 40m')
        $query = $query.Replace('datetime(__END_UTC__)', 'T05ReadWindowEnd')
    }
    foreach ($placeholder in $replacements.Keys) {
        $query = $query.Replace($placeholder, [string] $replacements[$placeholder])
    }
    if ($query -match '__[A-Z_]+__') {
        throw "Unresolved placeholder in $($signal.Value)."
    }
    "let $($signal.Key) = () {"
    $query
    '};'
}
$parts += (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 't-05-identity-to-secret.kql')).Trim()
if ($Scheduled) {
    $parts = @(
        'let T05ReadWindowEnd = bin(now(), 5m) - 20m;'
        'let T05ReadWindowStart = T05ReadWindowEnd - 5m;'
    ) + $parts
    $parts += '| where ReadUtc >= T05ReadWindowStart and ReadUtc < T05ReadWindowEnd'
}
$parts -join [Environment]::NewLine
