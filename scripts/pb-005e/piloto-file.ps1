# PB-005E: Piloto 2 pestanas file:// (protocolo correcto, run4: reapertura y cierre)
$ErrorActionPreference = "Continue"
$port = 19887
$uri = [System.Uri]("ws://127.0.0.1:$port/session")
$zipBase64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\AppData\Local\Temp\kilo\pb005e\evidence\pb005c-extension.zip"))
$log = "$env:USERPROFILE\AppData\Local\Temp\kilo\pb005e\evidence\piloto-file5.log"
$f1 = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page01.html"
$f2 = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page02.html"
$f2discard = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page02.html#discard"

Add-Content -LiteralPath $log -Value ("=== PB-005E Piloto 2 pestanas file:// (run4) ===" + (Get-Date -Format o))

$ws = New-Object System.Net.WebSockets.ClientWebSocket
$cts = New-Object System.Threading.CancellationTokenSource
$nextId = 1
function Next-Id { $script:nextId++; return $script:nextId }

function Send-BidiRaw {
  param($ws, $cts, $id, $method, $params)
  $msg = @{ id = $id; method = $method }
  if ($null -ne $params) { $msg["params"] = $params }
  $json = $msg | ConvertTo-Json
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $seg = [System.ArraySegment[byte]]::new($bytes, 0, $bytes.Length)
  $sendTask = $ws.SendAsync($seg, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $cts.Token)
  $sendTask.Wait($cts.Token) | Out-Null
  return $id
}

function Wait-BidiResponse {
  param($ws, $cts, $id, $timeoutMs)
  $buf = New-Object byte[] 16384
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
    $remaining = $timeoutMs - $sw.ElapsedMilliseconds
    $seg = [System.ArraySegment[byte]]::new($buf, 0, $buf.Length)
    $recTask = $ws.ReceiveAsync($seg, $cts.Token)
    if (-not $recTask.Wait([int]$remaining)) { throw "TIMEOUT id $id" }
    $result = $recTask.Result
    if ($result.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) { throw "WebSocket cerrado" }
    if ($result.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Text) {
      $text = [System.Text.Encoding]::UTF8.GetString($buf,0,$result.Count)
      $obj = $text | ConvertFrom-Json
      if ($obj.PSObject.Properties.Name -contains "id" -and $obj.id -eq $id) { return $obj }
    }
    if ($result.EndOfMessage) { }
  }
  throw "TIMEOUT id $id"
}

function Invoke-Bidi {
  param($method, $params, $timeoutMs = 20000)
  $id = (Next-Id)
  Send-BidiRaw -ws $ws -cts $cts -id $id -method $method -params $params | Out-Null
  $r = Wait-BidiResponse -ws $ws -cts $cts -id $id -timeoutMs $timeoutMs
  Add-Content -LiteralPath $log -Value ("ID $id $method => " + ($r | ConvertTo-Json -Compress -Depth 8))
  return $r
}

function Try-Eval {
  param($ctx, $expr, $timeoutMs = 5000)
  $id = (Next-Id)
  Send-BidiRaw -ws $ws -cts $cts -id $id -method "script.evaluate" -params @{ expression = $expr; target = @{ context = $ctx }; awaitPromise = $true } | Out-Null
  try {
    $r = Wait-BidiResponse -ws $ws -cts $cts -id $id -timeoutMs $timeoutMs
    return @{ ok = $true; value = $r.result.result.value }
  } catch {
    return @{ ok = $false; error = $_.Exception.Message }
  }
}

function Eval-Str {
  param($ctx, $expr, $label)
  $r = Try-Eval -ctx $ctx -expr $expr
  if ($r.ok) { Add-Content -LiteralPath $log -Value ("OK   $label = " + $r.value) }
  else { Add-Content -LiteralPath $log -Value ("ERR  $label = " + $r.error) }
  return $r
}

function Try-NavigateAgain {
  param($ctx, $url)
  $id = (Next-Id)
  Send-BidiRaw -ws $ws -cts $cts -id $id -method "browsingContext.navigate" -params @{ context = $ctx; url = $url; wait = "complete" } | Out-Null
  try {
    $r = Wait-BidiResponse -ws $ws -cts $cts -id $id -timeoutMs 15000
    return "OK: " + ($r | ConvertTo-Json -Compress)
  } catch {
    return "ERROR: " + $_.Exception.Message
  }
}

$sessionId = $null
$extId = $null
$installed = $false
$uninstalled = $false
$sessionEnded = $false

try {
  $task = $ws.ConnectAsync($uri, $cts.Token)
  if (-not $task.Wait(8000)) { throw "TIMEOUT WS" }
  Add-Content -LiteralPath $log -Value "WS ABIERTO a /session"

  $s = Invoke-Bidi -method "session.new" -params @{ capabilities = @{ browserName = "firefox" } } -timeoutMs 20000
  if ($s.PSObject.Properties.Name -contains "error") { throw "session.new: $($s | ConvertTo-Json)" }
  $sessionId = $s.result.sessionId
  Add-Content -LiteralPath $log -Value "sessionId: $sessionId"

  $inst = Invoke-Bidi -method "webExtension.install" -params @{ session = $sessionId; extensionData = @{ type = "base64"; value = $zipBase64 } } -timeoutMs 30000
  if ($inst.PSObject.Properties.Name -contains "error") { throw "webExtension.install: $($inst | ConvertTo-Json)" }
  $extId = $inst.result.extension
  $installed = $true
  Add-Content -LiteralPath $log -Value "extension: $extId"

  $c1 = Invoke-Bidi -method "browsingContext.create" -params @{ type = "tab" } -timeoutMs 15000
  if ($c1.PSObject.Properties.Name -contains "error") { throw "browsingContext.create 1: $($c1 | ConvertTo-Json)" }
  $ctx1 = $c1.result.context
  $c2 = Invoke-Bidi -method "browsingContext.create" -params @{ type = "tab" } -timeoutMs 15000
  if ($c2.PSObject.Properties.Name -contains "error") { throw "browsingContext.create 2: $($c2 | ConvertTo-Json)" }
  $ctx2 = $c2.result.context
  Add-Content -LiteralPath $log -Value "CTX1: $ctx1 ; CTX2: $ctx2"

  $n1 = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx1; url = $f1; wait = "complete" } -timeoutMs 30000
  if ($n1.PSObject.Properties.Name -contains "error") { throw "browsingContext.navigate ctx1: $($n1 | ConvertTo-Json)" }
  Start-Sleep -Seconds 1
  Eval-Str $ctx1 "window.location.href" "CTX1 URL"
  Eval-Str $ctx1 "document.title" "CTX1 TITLE"
  Eval-Str $ctx1 "document.body && document.body.innerText" "CTX1 TEXT"

  $n2 = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx2; url = $f1; wait = "complete" } -timeoutMs 30000
  if ($n2.PSObject.Properties.Name -contains "error") { throw "browsingContext.navigate ctx2: $($n2 | ConvertTo-Json)" }
  Start-Sleep -Seconds 1
  Eval-Str $ctx2 "window.location.href" "CTX2 URL (pre)"
  Eval-Str $ctx2 "document.title" "CTX2 TITLE (pre)"

  $trg = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx2; url = $f2discard; wait = "complete" } -timeoutMs 30000
  if ($trg.PSObject.Properties.Name -contains "error") { throw "browsingContext.navigate trigger: $($trg | ConvertTo-Json)" }
  Start-Sleep -Seconds 3

  Eval-Str $ctx2 "window.location.href" "CTX2 URL (post)"
  Eval-Str $ctx2 "document.title" "CTX2 TITLE (post)"
  Eval-Str $ctx2 "document.body && document.body.innerText" "CTX2 TEXT (post)"

  $tree = Invoke-Bidi -method "browsingContext.getTree" -params @{ maxDepth = 1 } -timeoutMs 15000
  Add-Content -LiteralPath $log -Value ("getTree contiene ctx1: " + (($tree | ConvertTo-Json -Compress -Depth 8).Contains($ctx1)))
  $nav1 = Try-NavigateAgain -ctx $ctx1 -url $f1
  Add-Content -LiteralPath $log -Value ("NAV ctx1 tras descarte => " + $nav1)

  $c3 = Invoke-Bidi -method "browsingContext.create" -params @{ type = "tab" } -timeoutMs 15000
  if ($c3.PSObject.Properties.Name -contains "error") { throw "browsingContext.create reapertura: $($c3 | ConvertTo-Json)" }
  $ctx3 = $c3.result.context
  Add-Content -LiteralPath $log -Value "CTX3 (reapertura): $ctx3"
  $n3 = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx3; url = $f1; wait = "complete" } -timeoutMs 30000
  if ($n3.PSObject.Properties.Name -contains "error") { throw "browsingContext.navigate reapertura: $($n3 | ConvertTo-Json)" }
  Start-Sleep -Seconds 2
  Eval-Str $ctx3 "window.location.href" "CTX3 URL (reabierta)"
  Eval-Str $ctx3 "document.title" "CTX3 TITLE (reabierta)"
  Eval-Str $ctx3 "document.body && document.body.innerText" "CTX3 TEXT (reabierta)"

  $un = Invoke-Bidi -method "webExtension.uninstall" -params @{ extension = $extId } -timeoutMs 20000
  if ($un.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("webExtension.uninstall (no fatal): " + ($un | ConvertTo-Json)) }
  else { $uninstalled = $true; Add-Content -LiteralPath $log -Value "webExtension.uninstall OK" }

  $se = Invoke-Bidi -method "session.end" -params @{} -timeoutMs 20000
  if ($se.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("session.end (no fatal): " + ($se | ConvertTo-Json)) }
  else { $sessionEnded = $true; Add-Content -LiteralPath $log -Value "session.end OK" }

  Add-Content -LiteralPath $log -Value "PILOTO FILE COMPLETADO"
} catch {
  $e = $_.Exception
  Add-Content -LiteralPath $log -Value ("ERROR: " + $e.Message)
  while ($null -ne $e.InnerException) { $e = $e.InnerException; Add-Content -LiteralPath $log -Value ("  INNER: " + $e.Message) }
} finally {
  try {
    if ($installed -and -not $uninstalled) {
      try {
        $u = Invoke-Bidi -method "webExtension.uninstall" -params @{ extension = $extId } -timeoutMs 10000
        if ($u.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("cleanup uninstall (no fatal): " + ($u | ConvertTo-Json)) }
        else { $uninstalled = $true; Add-Content -LiteralPath $log -Value "cleanup uninstall OK" }
      } catch { Add-Content -LiteralPath $log -Value ("cleanup uninstall error: " + $_.Exception.Message) }
    }
  } catch {}
  try {
    if ($sessionId -and -not $sessionEnded) {
      try {
        $se = Invoke-Bidi -method "session.end" -params @{} -timeoutMs 10000
        if ($se.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("cleanup session.end (no fatal): " + ($se | ConvertTo-Json)) }
        else { $sessionEnded = $true; Add-Content -LiteralPath $log -Value "cleanup session.end OK" }
      } catch { Add-Content -LiteralPath $log -Value ("cleanup session.end error: " + $_.Exception.Message) }
    }
  } catch {}
  try { if ($ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure,"",$cts.Token).Wait(3000) | Out-Null } } catch {}
  $cts.Dispose()
}
