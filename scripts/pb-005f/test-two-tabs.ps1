$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
. (Join-Path $root "lib\BidiClient.ps1")
. (Join-Path $root "pb005f-common.ps1")
$resultsDir = Join-Path $root "results"
New-Item -ItemType Directory -Path $resultsDir -Force | Out-Null
$runId = "minimal2-" + (Get-Date -Format "yyyyMMdd-HHmmss")
$runDir = Join-Path $resultsDir $runId
New-Item -ItemType Directory -Path $runDir -Force | Out-Null
$port = 19913
$session = Start-FirefoxSession -RunDir $runDir -Port $port
$log = $session.Log
$page01Url = "file:///" + ((Resolve-Path (Join-Path $root "fixtures\page01.html")).Path -replace '\\','/')
$page02Url = "file:///" + ((Resolve-Path (Join-Path $root "fixtures\page02.html")).Path -replace '\\','/') + "#discard"

$c1 = Invoke-Bidi -Method "browsingContext.create" -Params @{ type = "tab" } -TimeoutMs 20000
$ctx1 = $c1.result.context
$n1 = Invoke-Bidi -Method "browsingContext.navigate" -Params @{ context = $ctx1; url = $page01Url; wait = "complete" } -TimeoutMs 30000
Start-Sleep -Seconds 1
Write-Output "After ctx1 nav, ctx1=$ctx1"

$c2 = Invoke-Bidi -Method "browsingContext.create" -Params @{ type = "tab" } -TimeoutMs 20000
$ctx2 = $c2.result.context
$n2 = Invoke-Bidi -Method "browsingContext.navigate" -Params @{ context = $ctx2; url = $page02Url; wait = "complete" } -TimeoutMs 30000
Start-Sleep -Seconds 1
Write-Output "After ctx2 nav, ctx1=$ctx1 ctx2=$ctx2"

try {
    $v = Invoke-BiDiScript -Context $ctx1 -Expression "window.location.href"
    Write-Output "EVAL ctx1 URL: $v"
} catch {
    Write-Output "EVAL ctx1 FAILED: $($_.Exception.Message)"
}
try {
    $v2 = Invoke-BiDiScript -Context $ctx2 -Expression "window.location.href"
    Write-Output "EVAL ctx2 URL: $v2"
} catch {
    Write-Output "EVAL ctx2 FAILED: $($_.Exception.Message)"
}

Stop-FirefoxSession -Session $session
Remove-RunProfile -RunDir $runDir
Write-Output "DONE"