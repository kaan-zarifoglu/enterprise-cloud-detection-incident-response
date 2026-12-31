# T-05 | Dummy secret and RBAC

Status: Prepared using read-only metadata and permission checks on 2026-12-28 at 13:11 UTC. The operations below require approval for the specific run. See the [timed runbook](t-05-live-runbook.md).

## Custodian decision

Use the existing authorized Security operator as the proposed custodian. The readback verified that this is a human identity distinct from the T-02 pilot. The reported effective allow patterns permit ARM secret creation and metadata reads, deployments, role assignment write and delete, and custom role definition write and delete at the required scopes. The Vault returned no operator data-plane allow pattern for secret retrieval or deletion. The approved lab vault uses Azure RBAC, has public access disabled, has one approved Private Endpoint and retains soft-deleted objects for seven days.

The same operator can prepare the secret and manage RBAC from a separate administrator session. For the later data-plane deletion, sign in as that operator on the private client under the separate `cdir-custodian` OS account. Give that identity a temporary custom role permitting only `Microsoft.KeyVault/vaults/secrets/delete` on this run's dummy secret. The pilot has its own `cdir-pilot` session. The scoped role inventory returned no direct, group or inherited vault roles for the pilot. The live pre-grant RBAC 403 remains the effective-access check.

## Prepare one run

Before creating test data, confirm browser SSH, vault private DNS and TLS, and the custodian's approved interactive login from the T-05 client. Confirm maintenance ownership of the exact-scope role, client and rollback path. Record the run name, secret scope, expiry, two assignment IDs and role definition ID in an ignored local run record. Keep the parameter file, values, object IDs and raw outputs out of the evidence.

Set these inputs once from the verified Security subscription and approved pilot. Keep the same values through cleanup.

```powershell
$runId = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ').ToLowerInvariant() +
    '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$securityRg = 'rg-alz-security-weu'
$vaultName = 'kv-cdir-example-weu'
$secretName = "cdir-t05-$runId"
$rgScope = "/subscriptions/$securitySubscriptionId/resourceGroups/$securityRg"
$secretScope = "$rgScope/providers/Microsoft.KeyVault/vaults/$vaultName/secrets/$secretName"
$pilotAssignmentName = [guid]::NewGuid().ToString()
$custodianAssignmentName = [guid]::NewGuid().ToString()
$pilotAssignmentId = "$secretScope/providers/Microsoft.Authorization/roleAssignments/$pilotAssignmentName"
$custodianAssignmentId = "$secretScope/providers/Microsoft.Authorization/roleAssignments/$custodianAssignmentName"
```

Use the approved pilot and operator object IDs as `$pilotObjectId` and `$custodianObjectId`. Verify they differ. Check the exact secret ARM resource for absence before the first deployment. If the unique name is already assigned, soft-deleted or uncertain, choose a fresh name and regenerate the run record. Use the [ARM template](t-05-dummy-secret.arm.json) from the detection repository root and supply a local ignored ARM parameter file with the unique `dummySecretName`, an inert `dummySecretValue` and `expiresAtUnix` approximately one hour after creation. The template creates one secret under the existing lab vault. The value is supplied as a secure parameter and the template has no outputs.

```powershell
az deployment group create --subscription $securitySubscriptionId --resource-group $securityRg `
    --name "cdir-t05-$runId" --mode Incremental `
    --template-file tests/detections/t-05-dummy-secret.arm.json `
    --parameters "@$privateParametersFile" --output none --only-show-errors
```

Verify the new secret's enabled and expiry metadata through an ARM GET on `$secretScope` at API version `2023-07-01`. Remove the local parameter file after use. Expiry is separate from deletion and role revocation. [ARM secret resource](https://learn.microsoft.com/en-us/azure/templates/microsoft.keyvault/2023-07-01/vaults/secrets)

## Prepare the custodian before the timer

Use a unique custom role definition for this run. Write the following definition to an ignored local JSON file at `$custodianRoleFile`. Its assignable scope makes the definition available within the Security resource group. The assignment below grants access only to the exact secret.

```powershell
[ordered]@{
    Name = "CDIR T05 delete dummy secret $runId"
    Description = 'Temporary delete-only permission for the T-05 dummy secret.'
    IsCustom = $true
    Actions = @()
    NotActions = @()
    DataActions = @('Microsoft.KeyVault/vaults/secrets/delete')
    NotDataActions = @()
    AssignableScopes = @($rgScope)
} | ConvertTo-Json | Set-Content -LiteralPath $custodianRoleFile -Encoding utf8

$deleteRoleId = az role definition create --role-definition $custodianRoleFile `
    --subscription $securitySubscriptionId --query name --output tsv --only-show-errors
if ($LASTEXITCODE -ne 0 -or !($deleteRoleId -as [guid])) { throw 'Custodian role definition was not confirmed' }

az role assignment create --subscription $securitySubscriptionId `
    --name $custodianAssignmentName --assignee-object-id $custodianObjectId `
    --assignee-principal-type User --role $deleteRoleId --scope $secretScope `
    --output none --only-show-errors
if ($LASTEXITCODE -ne 0) { throw 'Custodian assignment was not confirmed' }
```

Read back the role definition and assignment by ID. Verify the only data action is secret delete and the exact scope and custodian match the run record. Verify the custodian's identity and network path before proceeding. The data-plane delete itself is exercised during cleanup. [Key Vault data actions](https://learn.microsoft.com/en-us/azure/role-based-access-control/permissions/security), [custom roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/custom-roles-cli)

## Timed pilot grant

After the pilot signs in interactively and the pre-grant `SecretGet` returns the expected RBAC 403, run the following from the separate administrator session. The built-in role ID and its secret get and metadata data actions were verified by ARM readback.

```powershell
$secretsUserRoleId = '4633458b-17de-408a-b874-0445c86b69e6'
az role assignment create --subscription $securitySubscriptionId `
    --name $pilotAssignmentName --assignee-object-id $pilotObjectId `
    --assignee-principal-type User --role $secretsUserRoleId --scope $secretScope `
    --output none --only-show-errors
if ($LASTEXITCODE -ne 0) { throw 'Pilot assignment was not confirmed' }
```

Verify the assignment at `$pilotAssignmentId` by ARM GET using API version `2022-04-01`. Confirm the pilot object ID, role, principal type, scope and UTC completion. If a create response was lost, check that exact ID before retrying or cleaning up. Record only alias, scope type, UTC time and outcome for publication. [Azure CLI role assignments](https://learn.microsoft.com/en-us/cli/azure/role/assignment)

## Cleanup on success, failure or cancellation

1. Revoke the recorded pilot assignment immediately after the first HTTP 200 or at the runbook cutoff. Read the recorded assignment ID through ARM and verify HTTP 404. Treat authorization or connectivity errors as unresolved. Keep the dummy secret active until the pilot's post-revocation RBAC 403 is observed or the bounded verification interval expires.

   ```powershell
   az role assignment delete --subscription $securitySubscriptionId `
       --ids $pilotAssignmentId --output none --only-show-errors
   ```

2. From the approved private client, use the custodian session to soft-delete the one dummy secret. Use the same name as the run record. The raw client request, token and body stay private. Capture only the deletion and scheduled purge timestamps from the response.

   ```bash
   az rest --method delete \
     --url "https://${vaultName}.vault.azure.net/secrets/${secretName}?api-version=7.4" \
     --resource https://vault.azure.net \
     --query "{deletedDate:deletedDate,scheduledPurgeDate:scheduledPurgeDate}" \
     --output json --only-show-errors
   ```

   In that Bash session, set `vaultName` and `secretName` to the verified run values. Independently confirm the active secret is absent by ARM GET and keep the soft-delete recovery timestamps. A 403 or transport failure leaves cleanup open. Leave the recovery record to expire under policy.

3. Remove the custodian assignment by its recorded ID and verify absence. Then delete the run-specific custom definition by its recorded GUID and verify absence.

   ```powershell
   az role assignment delete --subscription $securitySubscriptionId `
       --ids $custodianAssignmentId --output none --only-show-errors
   if ($LASTEXITCODE -ne 0) { throw 'Custodian assignment removal was not confirmed' }

   az role definition delete --subscription $securitySubscriptionId `
       --name $deleteRoleId --scope $rgScope --custom-role-only true --output none --only-show-errors
   ```

4. If the private path is lost, revoke the temporary assignments through ARM, document the unresolved secret cleanup and escalate to the owner. During normal cleanup, preserve the client and endpoint path until the secret deletion is verified. Then complete the separate local session, infrastructure and Project 01 rule cleanup under the [live runbook](t-05-live-runbook.md#cleanup).

[Remove role assignments](https://learn.microsoft.com/en-us/azure/role-based-access-control/role-assignments-remove), [Key Vault Delete Secret](https://learn.microsoft.com/en-us/rest/api/keyvault/secrets/delete-secret/delete-secret)

## Evidence capture

Screenshots are optional. A sanitized text export can establish the same checks. For the live run, record the UTC timestamps, role name and exact scope type, the pilot and actor aliases, HTTP 403 → 200 → 403 outcomes, the T-05 result count and cleanup readbacks. If a screenshot is used, capture the result grid or cleanup summary with only those fields. Mask UPNs, GUIDs, scope and request URIs and IP addresses. Keep codes, tokens and secret values out of the capture. Store any raw capture under ignored evidence storage and publish only the reviewed version.
