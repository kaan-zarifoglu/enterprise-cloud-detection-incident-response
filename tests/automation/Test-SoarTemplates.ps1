[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-Contract {
    param([bool] $Condition, [string] $Failure)
    if (-not $Condition) { throw $Failure }
}

$stack = Join-Path $PSScriptRoot '../../terraform/stacks/04-soar-automation'
$templatePath = (Resolve-Path -LiteralPath (Join-Path $stack 'automation-rule.properties.json.tftpl')).Path
$workflow = Get-Content -Raw -LiteralPath (Join-Path $stack 'playbook.definition.json') | ConvertFrom-Json -AsHashtable
$fixtureWorkspace = '/subscriptions/00000000-0000-4000-8000-000000000001/resourceGroups/fixture/providers/Microsoft.OperationalInsights/workspaces/security'
$fixtureRule = "$fixtureWorkspace/providers/Microsoft.SecurityInsights/alertRules/00000000-0000-4000-8000-000000000002"
$fixtureApp = '/subscriptions/00000000-0000-4000-8000-000000000001/resourceGroups/fixture/providers/Microsoft.Logic/workflows/notify'
$fixtureTenant = '00000000-0000-4000-8000-000000000003'
$terraform = (Get-Command terraform -CommandType Application).Source

# Use an empty local configuration so Terraform does not open the Stack 04 backend.
$scratch = [IO.Directory]::CreateTempSubdirectory('soar-templates-')
try {
    Copy-Item -LiteralPath $templatePath -Destination $scratch.FullName
    $expression = 'jsonencode(jsondecode(templatefile("automation-rule.properties.json.tftpl", {{ analytics_rule_id = "{0}", playbook_resource_id = "{1}", playbook_tenant_id = "{2}" }})))' -f $fixtureRule, $fixtureApp, $fixtureTenant
    $rendered = $expression | & $terraform "-chdir=$($scratch.FullName)" console -no-color
    Assert-Contract ($LASTEXITCODE -eq 0) 'Terraform failed to render the automation rule.'
    $rule = $rendered | ConvertFrom-Json | ConvertFrom-Json -AsHashtable
} finally {
    $templateCopy = Join-Path $scratch.FullName 'automation-rule.properties.json.tftpl'
    if (Test-Path -LiteralPath $templateCopy) { Remove-Item -LiteralPath $templateCopy }
    Remove-Item -LiteralPath $scratch.FullName
}

$trigger = $rule.triggeringLogic
Assert-Contract ($trigger.isEnabled -eq $false -and $trigger.triggersOn -ceq 'Incidents' -and
    $trigger.triggersWhen -ceq 'Created') 'The rule must start disabled and only match incident creation.'
$filter = $trigger.conditions[0].conditionProperties
Assert-Contract ($trigger.conditions.Count -eq 1 -and $filter.propertyName -ceq 'IncidentRelatedAnalyticRuleIds' -and
    $filter.operator -ceq 'Contains' -and $filter.propertyValues.Count -eq 1 -and
    $filter.propertyValues[0] -ceq $fixtureRule) 'Unexpected rule scope.'
$action = $rule.actions[0]
Assert-Contract ($rule.actions.Count -eq 1 -and $action.actionType -ceq 'RunPlaybook' -and
    $action.actionConfiguration.logicAppResourceId -ceq $fixtureApp -and
    $action.actionConfiguration.tenantId -ceq $fixtureTenant) 'Unexpected playbook action.'

$webhook = $workflow.triggers.Microsoft_Sentinel_incident
Assert-Contract ($webhook.type -ceq 'ApiConnectionWebhook' -and $webhook.inputs.path -ceq '/incident-creation') 'Unexpected Sentinel trigger.'
$incidentSchema = $workflow.actions.Parse_incident.inputs.schema | ConvertTo-Json -Depth 20
$incidentName = '00000000-0000-4000-8000-000000000004'
$incident = @{
    id = "$fixtureWorkspace/providers/Microsoft.SecurityInsights/incidents/$incidentName"
    name = $incidentName
    properties = @{
        incidentNumber = 42
        severity = 'Medium'
        createdTimeUtc = '2026-01-15T00:45:00Z'
        relatedAnalyticRuleIds = @($fixtureRule)
    }
}
Assert-Contract (($incident | ConvertTo-Json -Depth 10) | Test-Json -Schema $incidentSchema) 'The incident schema rejected the eligible fixture.'
$incident.Remove('name')
Assert-Contract (-not (($incident | ConvertTo-Json -Depth 10) | Test-Json -Schema $incidentSchema -ErrorAction SilentlyContinue)) 'The incident schema accepted a missing immutable ID.'

$gate = $workflow.actions.Check_incident_scope
Assert-Contract ($gate.expression.Contains("parameters('securityWorkspaceId')") -and
    $gate.expression.Contains("body('Match_T05_rule')") -and
    $workflow.actions.Match_T05_rule.inputs.where.Contains("parameters('analyticsRuleId')") -and
    $gate.else.actions.Count -eq 1 -and $gate.else.actions.Skip_out_of_scope_incident.type -ceq 'Terminate') 'The send must be gated by workspace and rule checks.'
$call = $gate.actions.Call_notification_adapter
$payloadFields = $call.inputs.body.Keys | Sort-Object
Assert-Contract (($payloadFields -join ',') -ceq 'CreatedUtc,Detection,IncidentReference,Severity' -and
    $call.inputs.body.Detection -ceq 'T-05') 'Unexpected notification payload.'
Assert-Contract ($call.inputs.headers['Idempotency-Key'] -ceq "@toLower(body('Parse_incident')['id'])" -and
    $call.inputs.retryPolicy.type -ceq 'none' -and $call.operationOptions -ceq 'DisableAsyncPattern' -and
    $call.inputs.authentication.type -ceq 'ManagedServiceIdentity') 'Unexpected adapter authentication or delivery behavior.'
$failure = $gate.actions.Review_adapter_failure
Assert-Contract (($failure.runAfter.Call_notification_adapter -join ',') -ceq 'Failed,TimedOut' -and
    $failure.inputs.runStatus -ceq 'Failed' -and
    $gate.actions.Check_adapter_response.else.actions.Unexpected_acknowledgement.inputs.runStatus -ceq 'Failed') 'Delivery failures must reach manual review.'

'SOAR template checks passed (local Terraform rendering and workflow contract).'
