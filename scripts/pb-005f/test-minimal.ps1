$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
. (Join-Path $root "lib\BidiClient.ps1")
. (Join-Path $root "pb005f-common.ps1")
$resultsDir = Join-Path $root "results"
New-Item -ItemType Directory -Path $resultsDir -Force | Out-Null
$runId = "minimal-" + (Get-Date -Format "yyyyMMdd-HHmmss")
$runDir = Join-Path $resultsDir $runId
New-Item -ItemType Directory -Path $runDir -Force | Out-Null
$port = 19912
$session = Start-FirefoxSession -RunDir $runDir -Port $port
$log = $session.Log
$page01Url = "file:///" + ((Resolve-Path (Join-Path $root "fixtures\page01.html")).Path -replace '\\','/')
$c = Invoke-Bidi -Method "browsingContext.create" -Params @{ type = "tab" } -TimeoutMs 20000
Write-Output "CREATE: $($c | ConvertTo-Json -Compress)"
$ctx = $c.result.context
Write-Output "CTX: $ctx"
$n = Invoke-Bidi -Method "browsingContext.navigate" -Params @{ context = $ctx; url = $page01Url; wait = "complete" } -TimeoutMs 30000
Write-Output "NAV: $($n | ConvertTo-Json -Compress)"
Start-Sleep -Seconds 1
try {
    $v = Invoke-BiDiScript -Context $ctx -Expression "window.location.href"
    Write-Output "EVAL URL: $v"
} catch {
    Write-Output "EVAL FAILED: $($_.Exception.Message)"
}
Stop-FirefoxSession -Session $session
Remove-RunProfile -RunDir $runDir
Write-Output "DONE"