[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-OfflineNotification {
    param($Event, [hashtable] $Ledger, [scriptblock] $Send)

    if ($Event.Workspace -ne 'fixture-security' -or $Event.Rule -ne 'fixture-t05' -or $Event.Kind -ne 'IncidentCreated') {
        return [pscustomobject]@{ Status = 'Skipped'; Attempts = 0; Reason = 'OutsideScope' }
    }

    $incidentId = [guid]::Empty
    if (-not [guid]::TryParse($Event.IncidentId, [ref] $incidentId) -or $incidentId -eq [guid]::Empty) {
        return [pscustomobject]@{ Status = 'InvalidEvent'; Attempts = 0; Reason = 'MissingIncidentId' }
    }

    $key = "$($Event.Workspace.ToLowerInvariant())/$incidentId"
    if ($Ledger.ContainsKey($key)) {
        return [pscustomobject]@{ Status = 'ReplaySuppressed'; Attempts = 0; Reason = $Ledger[$key].Status }
    }

    $message = [pscustomobject]@{
        IncidentReference = $Event.IncidentReference
        Severity = $Event.Severity
        CreatedUtc = $Event.CreatedUtc
        Detection = 'T-05'
    }
    $entry = [pscustomobject]@{
        IncidentReference = $Event.IncidentReference
        Status = 'Pending'
        Attempts = 0
        Reason = 'AwaitingAdapter'
    }
    $Ledger[$key] = $entry

    # The mock adapter guarantees that a 429 has not accepted the notification.
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        $entry.Attempts = $attempt
        try {
            $code = & $Send $key $message
        } catch {
            $entry.Status = 'ManualReview'
            $entry.Reason = 'DeliveryUncertain'
            return $entry
        }

        if ($code -ge 200 -and $code -lt 300) {
            $entry.Status = 'Accepted'
            $entry.Reason = 'AdapterAcknowledged'
            return $entry
        }
        if ($code -eq 429) {
            continue
        }

        $entry.Status = 'ManualReview'
        $entry.Reason = if ($code -in 400, 401, 403, 404) { "Rejected$code" } else { 'DeliveryUncertain' }
        return $entry
    }

    $entry.Status = 'ManualReview'
    $entry.Reason = 'RetryLimitReached'
    $entry
}

function New-MockTransport {
    param([int[]] $Responses)

    $queue = [System.Collections.Generic.Queue[int]]::new($Responses)
    $calls = [System.Collections.Generic.List[object]]::new()
    $send = {
        param($Key, $Message)
        [void] $calls.Add([pscustomobject]@{ Key = $Key; Message = $Message })
        if ($queue.Count -eq 0) { throw 'Synthetic timeout' }
        $queue.Dequeue()
    }.GetNewClosure()
    [pscustomobject]@{ Send = $send; Calls = $calls }
}

function Assert-Result {
    param([bool] $Condition, [string] $Failure)
    if (-not $Condition) { throw $Failure }
}

$event = @{
    Kind = 'IncidentCreated'
    Workspace = 'fixture-security'
    Rule = 'fixture-t05'
    IncidentId = '65000000-0000-0000-0000-000000000042'
    IncidentReference = 'SIM-42'
    Severity = 'Medium'
    CreatedUtc = '2026-01-15T00:45:00Z'
    RawDetails = 'excluded-fixture-data'
}

$acceptedMock = New-MockTransport @(202)
$acceptedLedger = @{}
$accepted = Invoke-OfflineNotification $event $acceptedLedger $acceptedMock.Send
$replay = Invoke-OfflineNotification $event $acceptedLedger $acceptedMock.Send
Assert-Result ($accepted.Status -eq 'Accepted' -and $accepted.Attempts -eq 1) 'Acceptance control failed.'
Assert-Result ($replay.Status -eq 'ReplaySuppressed' -and $acceptedMock.Calls.Count -eq 1) 'Accepted replay sent twice.'
$sentFields = $acceptedMock.Calls[0].Message.PSObject.Properties.Name | Sort-Object
Assert-Result (($sentFields -join ',') -ceq 'CreatedUtc,Detection,IncidentReference,Severity') 'Unexpected notification payload.'

$retryMock = New-MockTransport @(429, 202)
$retried = Invoke-OfflineNotification $event @{} $retryMock.Send
Assert-Result ($retried.Status -eq 'Accepted' -and $retried.Attempts -eq 2) 'Retry acceptance control failed.'
Assert-Result ($retryMock.Calls[0].Key -ceq $retryMock.Calls[1].Key) 'Retry changed the idempotency key.'

$failureMock = New-MockTransport @(403)
$failureLedger = @{}
$failed = Invoke-OfflineNotification $event $failureLedger $failureMock.Send
$failedReplay = Invoke-OfflineNotification $event $failureLedger $failureMock.Send
Assert-Result ($failed.Status -eq 'ManualReview' -and $failed.Reason -eq 'Rejected403' -and
    $failed.Attempts -eq 1 -and $failed.IncidentReference -eq 'SIM-42') 'Permanent failure did not reach manual review.'
Assert-Result ($failedReplay.Status -eq 'ReplaySuppressed' -and $failureMock.Calls.Count -eq 1) 'Failed replay attempted another send.'

$throttleMock = New-MockTransport @(429, 429, 429)
$throttled = Invoke-OfflineNotification $event @{} $throttleMock.Send
Assert-Result ($throttled.Status -eq 'ManualReview' -and $throttled.Reason -eq 'RetryLimitReached' -and
    $throttled.Attempts -eq 3) 'Retry budget did not hold.'

$timeoutMock = New-MockTransport @()
$timeout = Invoke-OfflineNotification $event @{} $timeoutMock.Send
Assert-Result ($timeout.Status -eq 'ManualReview' -and $timeout.Reason -eq 'DeliveryUncertain' -and
    $timeoutMock.Calls.Count -eq 1) 'Ambiguous timeout was retried or lost.'

$invalid = $event.Clone()
$invalid.IncidentId = ''
$invalidResult = Invoke-OfflineNotification $invalid @{} $acceptedMock.Send
$skipped = $event.Clone()
$skipped.Kind = 'IncidentUpdated'
$skippedResult = Invoke-OfflineNotification $skipped @{} $acceptedMock.Send
Assert-Result ($invalidResult.Status -eq 'InvalidEvent' -and $invalidResult.Attempts -eq 0 -and
    $skippedResult.Status -eq 'Skipped' -and $acceptedMock.Calls.Count -eq 1) 'Input or trigger scope control failed.'

[pscustomobject]@{
    Mode = 'Offline notification simulation'
    Accepted = $accepted
    AcceptedReplay = $replay
    ThrottleThenAccepted = $retried
    Rejected = $failed
    RejectedReplay = $failedReplay
    ThrottleLimit = $throttled
    AmbiguousTimeout = $timeout
    IncidentUpdate = $skippedResult
    InvalidIncident = $invalidResult
    NotificationFields = @($sentFields)
} | ConvertTo-Json -Depth 4
