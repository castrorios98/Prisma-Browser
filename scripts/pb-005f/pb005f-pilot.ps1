# PB-005F pilot: two real tabs, discard one by explicit ID, reactivate the same ID.

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
. (Join-Path $root "lib\BidiClient.ps1")
. (Join-Path $root "pb005f-common.ps1")

$resultsDir = Join-Path $root "results"
New-Item -ItemType Directory -Path $resultsDir -Force | Out-Null

$runId = New-RunId -Prefix "pilot2"
$runDir = Join-Path $resultsDir $runId
New-Item -ItemType Directory -Path $runDir -Force | Out-Null
$port = 19910
$session = $null
$result = $null
$log = Join-Path $runDir "run.log"

function New-TestTab {
    param([string]$Url)
    $c = Invoke-Bidi -Method "browsingContext.create" -Params @{ type = "tab" } -TimeoutMs 20000
    Assert-BidiOk -Response $c -Context "browsingContext.create"
    $ctx = $c.result.context
    $n = Invoke-Bidi -Method "browsingContext.navigate" -Params @{ context = $ctx; url = $Url; wait = "complete" } -TimeoutMs 30000
    Assert-BidiOk -Response $n -Context "browsingContext.navigate"
    Start-Sleep -Milliseconds 500
    return $ctx
}

function Verify-TabContent {
    param([string]$Context, [string]$ExpectedUrlFragment, [string]$ExpectedSentinel)
    $url = Invoke-BiDiScript -Context $Context -Expression "window.location.href"
    $title = Invoke-BiDiScript -Context $Context -Expression "document.title"
    $sentinel = Invoke-BiDiScript -Context $Context -Expression "document.getElementById('pb005f-sentinel') && document.getElementById('pb005f-sentinel').textContent"
    $historyLength = Invoke-BiDiScript -Context $Context -Expression "history.length"
    $historyState = Invoke-BiDiScript -Context $Context -Expression "JSON.stringify(history.state)"
    return [pscustomobject]@{
        url = $url
        title = $title
        sentinel = $sentinel
        historyLength = $historyLength
        historyState = $historyState
    }
}

try {
    $session = Start-FirefoxSession -RunDir $runDir -Port $port
    Write-Output "DEBUG session.Log=$($session.Log)"
    Write-Output "DEBUG session=$($session | ConvertTo-Json -Compress -Depth 3)"
    if (-not $session.Log) { $session | Add-Member -NotePropertyName Log -NotePropertyValue (Join-Path $runDir "run.log") -Force }
    $log = $session.Log
    $log = $session.Log

    $page01Url = "file:///" + ((Resolve-Path (Join-Path $root "fixtures\page01.html")).Path -replace '\\','/')
    $page02Url = "file:///" + ((Resolve-Path (Join-Path $root "fixtures\page02.html")).Path -replace '\\','/') + "#discard"

    Write-Output "LOGPATH=$log"
    Write-Output "LOG: Creating pilot tabs"
    Write-Output "ABOUT TO CREATE TABS"
    $ctx1 = New-TestTab -Url $page01Url
    $ctx2 = New-TestTab -Url $page02Url
    Write-Output "CTX1=$ctx1 CTX2=$ctx2"

    Write-Output "TYPE=$($ctx1.GetType().FullName) VALUE=[$ctx1]"
    foreach ($expr in @("window.location.href","document.title","document.getElementById('pb005f-sentinel') && document.getElementById('pb005f-sentinel').textContent","history.length","JSON.stringify(history.state)")) {
        try {
            $v = Invoke-BiDiScript -Context $ctx1 -Expression $expr
            Write-Output "CTX1 EVAL [$expr] => $v"
        } catch {
            Write-Output "CTX1 EVAL [$expr] FAILED: $($_.Exception.Message)"
        }
    }
    Write-Output "CTX1 EVAL [JSON.stringify(history.state)] => done"

    $activeTabId = [int](Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.self()").tabId
    $activeWindowId = [int](Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.self()").windowId
    $tab1 = [int](Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.self()").tabId
    $tab2 = [int](Invoke-ExtensionMethod -Context $ctx2 -Expression "window.__pb005f.self()").tabId
    if ($tab1 -ne $tab2 -and $activeWindowId -eq (Invoke-ExtensionMethod -Context $ctx2 -Expression "window.__pb005f.self()").windowId) { }
    $window2 = [int](Invoke-ExtensionMethod -Context $ctx2 -Expression "window.__pb005f.self()").windowId
    if ($activeWindowId -ne $window2) { throw "pilot tabs are in different windows" }

    Write-Output "TYPE_BRIDGE=$(Invoke-BiDiScript -Context $ctx1 -Expression "typeof window.__pb005f")"
    $discover = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.discover()"
    Write-Output "DISCOVER=$($discover | ConvertTo-Json -Compress -Depth 5)"
    if (-not $discover.ok) { throw "discover failed: $($discover.error)" }
    $setScope = Invoke-ExtensionMethod -Context $ctx1 -Expression ("window.__pb005f.setScope([" + (($discover.tabs | ForEach-Object { $_.id }) -join ",") + "])")
    if (-not $setScope.ok) { throw "setScope failed: $($setScope.error)" }

    $beforeTab1 = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.getTab($tab1)"
    $beforeTab2 = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.getTab($tab2)"
    if (-not $beforeTab1.tab.discarded -eq $false) { throw "tab1 is already discarded" }
    if (-not $beforeTab2.tab.discarded -eq $false) { throw "tab2 is already discarded" }

    # Ensure tab1 is active and tab2 is inactive.
    $act = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.update($tab1, {active:true})"
    if (-not $act.ok) { throw "initial activation failed: $($act.error)" }
    Start-Sleep -Milliseconds 500

    $tab2BeforeDiscard = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.getTab($tab2)"
    if ($tab2BeforeDiscard.tab.active) { throw "tab2 is active; cannot test discard of an inactive tab" }

    Write-Output "LOG: Discarding inactive tab id=$tab2"
    $discard = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.discard($tab2, false)"
    if (-not $discard.ok) { throw "discard failed: $($discard.reason) $($discard.error)" }
    if (-not $discard.tab.discarded) { throw "discard returned success but tab is not discarded" }

    $afterDiscard = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.getTab($tab2)"
    if (-not $afterDiscard.ok) { throw "getTab after discard failed: $($afterDiscard.error)" }
    if (-not $afterDiscard.tab) { throw "tab2 no longer exists after discard" }
    if (-not $afterDiscard.tab.discarded) { throw "tab2 exists but discarded=false after discard" }

    $queryAfter = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.queryTabs()"
    $queryDiscarded = @($queryAfter.tabs | Where-Object { $_.id -eq $tab2 -and $_.discarded -eq $true })
    if ($queryDiscarded.Count -ne 1) { throw "tabs.query did not show tab2 as discarded" }

    Write-Output "LOG: Restoring tab id=$tab2 with tabs.update"
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $update = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.update($tab2, {active:true})"
    if (-not $update.ok) { throw "tabs.update failed: $($update.error)" }

    $contentRestored = $false
    $lastError = $null
    while ($sw.ElapsedMilliseconds -lt 30000) {
        try {
            $ready = Invoke-BiDiScript -Context $ctx2 -Expression "document.readyState === 'complete' && !!document.getElementById('pb005f-sentinel')"
            if ($ready -eq $true) { $contentRestored = $true; break }
        } catch {
            $lastError = $_.Exception.Message
            break
        }
        Start-Sleep -Milliseconds 500
    }
    $latency = $sw.ElapsedMilliseconds
    if (-not $contentRestored) {
        if ($lastError) { throw "BiDi context unavailable after restore: $lastError" }
        throw "content did not become visible within 30s"
    }

    $afterRestore = Invoke-ExtensionMethod -Context $ctx1 -Expression "window.__pb005f.getTab($tab2)"
    if (-not $afterRestore.ok) { throw "getTab after restore failed: $($afterRestore.error)" }
    if ($afterRestore.tab.discarded) { throw "tab2 is still discarded after restore" }
    if ($afterRestore.tab.url -notlike "*page02*") { throw "tab2 URL changed after restore: $($afterRestore.tab.url)" }

    $restoredContent = Verify-TabContent -Context $ctx2 -ExpectedUrlFragment "page02" -ExpectedSentinel "SENTINEL-PAGE02-OK"
    if ($restoredContent.sentinel -ne "SENTINEL-PAGE02-OK") { throw "restored content sentinel missing" }

    $result = [pscustomobject]@{
        runId = $runId
        status = "PASS"
        firefoxPid = $session.FirefoxPid
        port = $port
        tab1 = $tab1
        tab2 = $tab2
        windowId = $activeWindowId
        tab2DiscardedAfterDiscard = $afterDiscard.tab.discarded
        tab2ExistsAfterDiscard = [bool]$afterDiscard.tab
        tab2DiscardedAfterRestore = $afterRestore.tab.discarded
        restoredUrl = $afterRestore.tab.url
        restoredTitle = $afterRestore.tab.title
        restoredSentinel = $restoredContent.sentinel
        restoredHistoryLength = $restoredContent.historyLength
        restoredHistoryState = $restoredContent.historyState
        restoreLatencyMs = $latency
        preRestoreUrl = $verify2.url
        preRestoreHistoryState = $verify2.historyState
    }
    Write-Output "LOG: PILOT PASS tab1=$tab1 tab2=$tab2 restoreLatencyMs=$latency"
} catch {
    $err = $_.Exception
    $inner = $err
    $details = $err.Message
    while ($inner.InnerException) { $inner = $inner.InnerException; $details += " | $($inner.Message)" }
    Write-Output "LOG: PILOT FAIL: $details"
    $result = [pscustomobject]@{
        runId = $runId
        status = "FAIL"
        error = $details
        firefoxPid = if ($session) { $session.FirefoxPid } else { $null }
        port = $port
        tab1 = if ($tab1) { $tab1 } else { $null }
        tab2 = if ($tab2) { $tab2 } else { $null }
    }
} finally {
    if (-not $result) {
        $result = [pscustomobject]@{ runId = $runId; status = "FAIL"; error = "result not initialized" }
    }
    if ($session) {
        try { Stop-FirefoxSession -Session $session } catch { Write-Output "LOG: FINAL CLEANUP ERROR: $($_.Exception.Message)" }
    }
    try { Remove-RunProfile -RunDir $runDir } catch {}
    Save-SanitizedJson -Object $result -Path (Join-Path $resultsDir "pilot-2.json")
    $md = @"
# PB-005F pilot 2 tabs

- Estado: $($result.status)
- Run: $runId
- Firefox PID: $($result.firefoxPid)
- Tab 1 (conservada): $($result.tab1)
- Tab 2 (descartada y restaurada): $($result.tab2)
- Tab 2 descartada tras discard: $($result.tab2DiscardedAfterDiscard)
- Tab 2 existe tras discard: $($result.tab2ExistsAfterDiscard)
- Tab 2 descartada tras restore: $($result.tab2DiscardedAfterRestore)
- URL restaurada: $($result.restoredUrl)
- Sentinel restaurado: $($result.restoredSentinel)
- Historial restaurado: length=$($result.restoredHistoryLength), state=$($result.restoredHistoryState)
- Latencia de restauracion: $($result.restoreLatencyMs) ms
"@
    if ($result.status -eq "FAIL") { $md += "`n- Error: $($result.error)" }
    Set-Content -LiteralPath (Join-Path $resultsDir "pilot-2.md") -Value (Get-SanitizedText $md) -Encoding UTF8
}

Write-Output "PILOT RESULT: $($result.status)"
if ($result.status -ne "PASS") { throw "PB-005F pilot failed: $($result.error)" }
