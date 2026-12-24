# PB-005E: Ensayo 3 corridas x 15 (file://, protocolo correcto)
$ErrorActionPreference = "Continue"
$port = 19888
$uri = [System.Uri]("ws://127.0.0.1:$port/session")
$zipBase64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\AppData\Local\Temp\kilo\pb005e\evidence\pb005c-extension.zip"))
$log = "$env:USERPROFILE\AppData\Local\Temp\kilo\pb005e\evidence\ensaio-15.log"
$f1 = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page01.html"
$f2 = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page02.html"
$f2discard = "file:///" + ($env:USERPROFILE -replace '\\','/') + "/AppData/Local/Temp/kilo/pb005d/fixtures/page02.html#discard"

Add-Content -LiteralPath $log -Value ("=== PB-005E Ensayo 3x15 (run1) ===" + (Get-Date -Format o))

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

$sessionId = $null
$extId = $null
$installed = $false
$uninstalled = $false
$sessionEnded = $false
$firefoxPid = $null

try {
  $task = $ws.ConnectAsync($uri, $cts.Token)
  if (-not $task.Wait(8000)) { throw "TIMEOUT WS" }
  Add-Content -LiteralPath $log -Value "WS ABIERTO"

  $s = Invoke-Bidi -method "session.new" -params @{ capabilities = @{ browserName = "firefox" } } -timeoutMs 20000
  if ($s.PSObject.Properties.Name -contains "error") { throw "session.new: $($s | ConvertTo-Json)" }
  $sessionId = $s.result.sessionId
  $firefoxPid = $s.result.capabilities."moz:processID"
  Add-Content -LiteralPath $log -Value "sessionId: $sessionId pid: $firefoxPid"

  $inst = Invoke-Bidi -method "webExtension.install" -params @{ session = $sessionId; extensionData = @{ type = "base64"; value = $zipBase64 } } -timeoutMs 30000
  if ($inst.PSObject.Properties.Name -contains "error") { throw "webExtension.install: $($inst | ConvertTo-Json)" }
  $extId = $inst.result.extension
  $installed = $true
  Add-Content -LiteralPath $log -Value "extension: $extId"

  $proc = Get-Process -Id $firefoxPid -ErrorAction SilentlyContinue

  for ($corrida = 1; $corrida -le 3; $corrida++) {
    Add-Content -LiteralPath $log -Value "=== CORRIDA $corrida ==="
    $ctxs = @()
    # 15 pestanas
    for ($i = 1; $i -le 15; $i++) {
      $c = Invoke-Bidi -method "browsingContext.create" -params @{ type = "tab" } -timeoutMs 15000
      if ($c.PSObject.Properties.Name -contains "error") { throw "create $i`: $($c | ConvertTo-Json)" }
      $ctxs += $c.result.context
    }
    # Navegar cada una a page01 (15 cargadas)
    foreach ($ctx in $ctxs) {
      $n = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx; url = $f1; wait = "complete" } -timeoutMs 30000
      if ($n.PSObject.Properties.Name -contains "error") { throw "navigate: $($n | ConvertTo-Json)" }
    }
    Start-Sleep -Seconds 1
    # Verificar URL de las 15
    $bad = 0
    foreach ($ctx in $ctxs) {
      $r = Try-Eval -ctx $ctx -expr "window.location.href"
      if (-not $r.ok -or $r.value -ne $f1) { $bad++ }
    }
    Add-Content -LiteralPath $log -Value "corridacorbida=$corrida cargadas_verificadas=$((15-$bad))/15"

    # Memoria/CPU antes del descarte
    $before = $null
    if ($proc) { $before = @{ priv = [math]::Round($proc.PrivateMemorySize64/1MB,1); cpu = [math]::Round($proc.TotalProcessorTime.TotalSeconds,1) } }
    Add-Content -LiteralPath $log -Value ("antes priv={0} cpu={1}" -f $before.priv, $before.cpu)

    # Trigger: la ultima (activa) a page02#discard -> descarta las 14 inactivas
    $active = $ctxs[14]
    $trg = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $active; url = $f2discard; wait = "complete" } -timeoutMs 30000
    if ($trg.PSObject.Properties.Name -contains "error") { throw "trigger: $($trg | ConvertTo-Json)" }
    Start-Sleep -Seconds 2

    $tree = Invoke-Bidi -method "browsingContext.getTree" -params @{ maxDepth = 1 } -timeoutMs 15000
    $treeJson = $tree | ConvertTo-Json -Compress -Depth 8
    $remaining = ($treeJson -split '"context":"' | Measure-Object).Count - 1
    Add-Content -LiteralPath $log -Value ("tras trigger contextos_restantes=" + $remaining + " (esperado 1)")

    # Medir a 30s y 120s
    $m30 = $null; $m120 = $null
    Start-Sleep -Seconds 28
    if ($proc) { $m30 = @{ priv = [math]::Round($proc.PrivateMemorySize64/1MB,1); cpu = [math]::Round($proc.TotalProcessorTime.TotalSeconds,1) } }
    Add-Content -LiteralPath $log -Value ("30s priv={0} cpu={1}" -f $m30.priv, $m30.cpu)
    Start-Sleep -Seconds 90
    if ($proc) { $m120 = @{ priv = [math]::Round($proc.PrivateMemorySize64/1MB,1); cpu = [math]::Round($proc.TotalProcessorTime.TotalSeconds,1) } }
    Add-Content -LiteralPath $log -Value ("120s priv={0} cpu={1}" -f $m120.priv, $m120.cpu)

    # Reapertura: 14 nuevos contextos -> page01, medir latencia
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $newCtxs = @()
    for ($i = 1; $i -le 14; $i++) {
      $c = Invoke-Bidi -method "browsingContext.create" -params @{ type = "tab" } -timeoutMs 15000
      if ($c.PSObject.Properties.Name -contains "error") { throw "create reapertura: $($c | ConvertTo-Json)" }
      $newCtxs += $c.result.context
    }
    foreach ($ctx in $newCtxs) {
      $n = Invoke-Bidi -method "browsingContext.navigate" -params @{ context = $ctx; url = $f1; wait = "complete" } -timeoutMs 30000
      if ($n.PSObject.Properties.Name -contains "error") { throw "navigate reapertura: $($n | ConvertTo-Json)" }
    }
    $sw.Stop()
    Add-Content -LiteralPath $log -Value ("reapertura_ms=" + $sw.ElapsedMilliseconds)
    $okRe = 0
    foreach ($ctx in $newCtxs) { $r = Try-Eval -ctx $ctx -expr "window.location.href"; if ($r.ok -and $r.value -eq $f1) { $okRe++ } }
    Add-Content -LiteralPath $log -Value ("reapertura_verificadas=" + $okRe + "/14")

    # Limpiar contextos de esta corrida
    foreach ($ctx in ($ctxs + $newCtxs)) {
      try { Invoke-Bidi -method "browsingContext.close" -params @{ context = $ctx } -timeoutMs 10000 | Out-Null } catch {}
    }
    Start-Sleep -Seconds 1
  }

  $un = Invoke-Bidi -method "webExtension.uninstall" -params @{ extension = $extId } -timeoutMs 20000
  if ($un.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("uninstall (no fatal): " + ($un | ConvertTo-Json)) }
  else { $uninstalled = $true; Add-Content -LiteralPath $log -Value "uninstall OK" }

  $se = Invoke-Bidi -method "session.end" -params @{} -timeoutMs 20000
  if ($se.PSObject.Properties.Name -contains "error") { Add-Content -LiteralPath $log -Value ("session.end (no fatal): " + ($se | ConvertTo-Json)) }
  else { $sessionEnded = $true; Add-Content -LiteralPath $log -Value "session.end OK" }

  Add-Content -LiteralPath $log -Value "ENSAYO 3x15 COMPLETADO"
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
