# PB-005F fixed BiDi WebSocket client.
# One receive loop per client. Fragments are accumulated until EndOfMessage.
# Responses are correlated by id; events are logged and never treated as responses.
# A timeout closes the logical receive path and marks the client dead. Callers must not retry a write.

if (-not (Get-Variable -Name Bidi -Scope Script -ErrorAction SilentlyContinue)) {
    $script:Bidi = @{
        ws = $null
        cts = $null
        nextId = 1
        responses = @{}
        events = @()
        logPath = $null
        dead = $false
    }
}

function Write-BidiLog {
    param([string]$Message)
    if (-not $script:Bidi.logPath) { return }
    $text = $Message
    if ($env:USERPROFILE) {
        $text = $text -replace [regex]::Escape($env:USERPROFILE), '%USERPROFILE%'
    }
    $text = $text -replace 'C:\\Users\\[^\\\s":]+', '%USERPROFILE%'
    $line = "{0:o} {1}" -f (Get-Date).ToUniversalTime(), $text
    Add-Content -LiteralPath $script:Bidi.logPath -Value $line
}

function Initialize-BidiClient {
    param(
        [Parameter(Mandatory)][string]$Uri,
        [Parameter(Mandatory)][string]$LogPath
    )
    if ($script:Bidi.ws -and $script:Bidi.ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        throw "A BiDi client is already open"
    }
    $script:Bidi.ws = New-Object System.Net.WebSockets.ClientWebSocket
    $script:Bidi.cts = New-Object System.Threading.CancellationTokenSource
    $script:Bidi.nextId = 1
    $script:Bidi.responses = @{}
    $script:Bidi.events = @()
    $script:Bidi.logPath = $LogPath
    $script:Bidi.dead = $false

    $task = $script:Bidi.ws.ConnectAsync([Uri]$Uri, $script:Bidi.cts.Token)
    if (-not $task.Wait(8000)) {
        throw "TIMEOUT connecting WebSocket $Uri"
    }
    if ($task.IsFaulted) {
        throw "CONNECT FAILED: $($task.Exception.GetBaseException().Message)"
    }
    Write-BidiLog "WS OPEN $Uri"
}

function Send-BidiRaw {
    param(
        [Parameter(Mandatory)][string]$Method,
        $Params
    )
    if ($script:Bidi.dead -or $script:Bidi.ws.State -ne [System.Net.WebSockets.WebSocketState]::Open) {
        throw "WebSocket not open; refusing to send $Method"
    }
    $id = $script:Bidi.nextId++
    $msg = @{ id = $id; method = $Method }
    if ($null -ne $Params) { $msg["params"] = $Params }
    $json = $msg | ConvertTo-Json -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $segment = [System.ArraySegment[byte]]::new($bytes, 0, $bytes.Length)
    $task = $script:Bidi.ws.SendAsync($segment, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $script:Bidi.cts.Token)
    if (-not $task.Wait(10000)) {
        $script:Bidi.cts.Cancel()
        $script:Bidi.dead = $true
        throw "TIMEOUT sending $Method id=$id"
    }
    if ($task.IsFaulted) {
        $script:Bidi.dead = $true
        throw "SEND FAILED $Method id=$id : $($task.Exception.GetBaseException().Message)"
    }
    return $id
}

function Receive-One-Bidi {
    param([int]$TimeoutMs)
    if ($script:Bidi.dead) { throw "BiDi client is dead" }
    $deadline = [System.Diagnostics.Stopwatch]::StartNew()
    $memory = New-Object System.IO.MemoryStream
    $buffer = New-Object byte[] 65536
    try {
        while ($true) {
            $remaining = $TimeoutMs - $deadline.ElapsedMilliseconds
            if ($remaining -le 0) {
                $script:Bidi.dead = $true
                throw "TIMEOUT receiving a complete message"
            }
            $receiveCts = New-Object System.Threading.CancellationTokenSource
            $receiveCts.CancelAfter([int]$remaining)
            $segment = [System.ArraySegment[byte]]::new($buffer, 0, $buffer.Length)
            $task = $script:Bidi.ws.ReceiveAsync($segment, $receiveCts.Token)
            if (-not $task.Wait([int]$remaining)) {
                $receiveCts.Cancel()
                $task.Wait(2000) | Out-Null
                $script:Bidi.dead = $true
                throw "TIMEOUT receiving a WebSocket fragment"
            }
            if ($task.IsCanceled) {
                $script:Bidi.dead = $true
                throw "RECEIVE CANCELED"
            }
            if ($task.IsFaulted) {
                $script:Bidi.dead = $true
                throw "RECEIVE FAILED: $($task.Exception.GetBaseException().Message)"
            }
            $result = $task.Result
            if ($result.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) {
                $script:Bidi.dead = $true
                throw "WebSocket closed before EndOfMessage"
            }
            if ($result.Count -gt 0) {
                [void]$memory.Write($buffer, 0, $result.Count)
            }
            if ($result.EndOfMessage) { break }
            $receiveCts.Dispose()
        }
        return [System.Text.Encoding]::UTF8.GetString($memory.ToArray())
    }
    finally {
        $memory.Dispose()
    }
}

function Wait-BidiResponse {
    param(
        [Parameter(Mandatory)][int]$Id,
        [int]$TimeoutMs = 20000
    )
    $deadline = [System.Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        if ($script:Bidi.responses.ContainsKey($Id)) {
            $response = $script:Bidi.responses[$Id]
            $script:Bidi.responses.Remove($Id)
            return $response
        }
        $elapsed = $deadline.ElapsedMilliseconds
        if ($elapsed -ge $TimeoutMs) {
            $script:Bidi.dead = $true
            throw "TIMEOUT waiting for id=$Id after ${TimeoutMs}ms"
        }
        $json = Receive-One-Bidi -TimeoutMs ($TimeoutMs - [int]$elapsed)
        $obj = $json | ConvertFrom-Json
        if ($obj.PSObject.Properties.Name -contains "id") {
            if ([int]$obj.id -eq $Id) { return $obj }
            $script:Bidi.responses[[int]$obj.id] = $obj
            Write-BidiLog "OUT_OF_ORDER_RESPONSE id=$($obj.id)"
        } else {
            $script:Bidi.events += $obj
            Write-BidiLog ("EVENT " + ($obj | ConvertTo-Json -Compress -Depth 8))
        }
    }
}

function Invoke-Bidi {
    param(
        [Parameter(Mandatory)][string]$Method,
        $Params,
        [int]$TimeoutMs = 20000
    )
    $id = Send-BidiRaw -Method $Method -Params $Params
    return Wait-BidiResponse -Id $Id -TimeoutMs $TimeoutMs
}

function Assert-BidiOk {
    param($Response, [string]$Context)
    if ($Response.PSObject.Properties.Name -contains "error") {
        throw "$Context : $($Response.error) - $($Response.message)"
    }
}

function Invoke-BiDiScript {
    param(
        [Parameter(Mandatory)][string]$Context,
        [Parameter(Mandatory)][string]$Expression,
        [int]$TimeoutMs = 10000
    )
    $params = @{
        expression = $Expression
        target = @{ context = $Context }
        awaitPromise = $true
    }
    $response = Invoke-Bidi -Method "script.evaluate" -Params $params -TimeoutMs $TimeoutMs
    Assert-BidiOk -Response $response -Context "script.evaluate"
    return $response.result.result.value
}

function Invoke-ExtensionMethod {
    param(
        [Parameter(Mandatory)][string]$Context,
        [Parameter(Mandatory)][string]$Expression,
        [int]$TimeoutMs = 15000
    )
    $wrapped = "(async () => { return await ($Expression); })()"
    $value = Invoke-BiDiScript -Context $Context -Expression $wrapped -TimeoutMs $TimeoutMs
    if ($value -is [string]) {
        return $value | ConvertFrom-Json
    }
    return $value
}

function Close-BidiClient {
    if ($script:Bidi.ws) {
        try {
            if ($script:Bidi.ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
                $closeTask = $script:Bidi.ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "done", $script:Bidi.cts.Token)
                if (-not $closeTask.Wait(3000)) { $script:Bidi.cts.Cancel() }
            }
        } catch {
            Write-BidiLog "CLOSE IGNORED: $($_.Exception.Message)"
        }
        try { $script:Bidi.ws.Dispose() } catch {}
    }
    if ($script:Bidi.cts) {
        try { $script:Bidi.cts.Dispose() } catch {}
    }
    $script:Bidi.ws = $null
    $script:Bidi.cts = $null
    $script:Bidi.responses = @{}
    $script:Bidi.events = @()
}