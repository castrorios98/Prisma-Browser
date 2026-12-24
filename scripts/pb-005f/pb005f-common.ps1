# PB-005F common helpers. Dot-source this file after BidiClient.ps1.

function Get-FirefoxExe {
    $candidates = @(
        "C:\Program Files\Mozilla Firefox\firefox.exe",
        "C:\Program Files (x86)\Mozilla Firefox\firefox.exe"
    )
    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    throw "Firefox not found in the expected locations"
}

function New-RunId {
    param([string]$Prefix = "run")
    return "$Prefix-" + (Get-Date -Format "yyyyMMdd-HHmmss") + "-" + ([guid]::NewGuid().ToString("N").Substring(0, 6))
}

function Get-SanitizedText {
    param([string]$Text)
    $t = $Text
    if ($env:USERPROFILE) {
        $t = $t -replace [regex]::Escape($env:USERPROFILE), '%USERPROFILE%'
    }
    $t = $t -replace 'C:\\Users\\[^\\\s":]+', '%USERPROFILE%'
    return $t
}

function Add-RunLog {
    param(
        [Parameter(Mandatory)][string]$LogPath,
        [Parameter(Mandatory)][string]$Message
    )
    $line = "{0:o} {1}" -f (Get-Date).ToUniversalTime(), (Get-SanitizedText $Message)
    Add-Content -LiteralPath $LogPath -Value $line
}

function Wait-Port {
    param(
        [Parameter(Mandatory)][string]$Address,
        [Parameter(Mandatory)][int]$Port,
        [int]$TimeoutMs = 30000
    )
    $deadline = (Get-Date).AddMilliseconds($TimeoutMs)
    while ((Get-Date) -lt $deadline) {
        $client = New-Object System.Net.Sockets.TcpClient
        try {
            $ar = $client.BeginConnect($Address, $Port, $null, $null)
            if ($ar.AsyncWaitHandle.WaitOne(250) -and $client.Connected) {
                return $true
            }
        } catch {
            # keep waiting
        } finally {
            try { $client.Close() } catch {}
        }
        Start-Sleep -Milliseconds 250
    }
    return $false
}

function Start-FirefoxTestInstance {
    param(
        [Parameter(Mandatory)][string]$ProfileDir,
        [Parameter(Mandatory)][int]$Port,
        [Parameter(Mandatory)][string]$LogDir
    )
    if (Test-Path -LiteralPath $ProfileDir) {
        Remove-Item -LiteralPath $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Path $ProfileDir -Force | Out-Null
    New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    $firefox = Get-FirefoxExe
    $stdout = Join-Path $LogDir "firefox.stdout.log"
    $stderr = Join-Path $LogDir "firefox.stderr.log"
    $argList = @("-no-remote", "--profile", $ProfileDir, "--remote-debugging-port", "$Port")
    $process = Start-Process -FilePath $firefox -ArgumentList $argList -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru
    if (-not $process) { throw "Firefox did not start" }
    if (-not (Wait-Port -Address "127.0.0.1" -Port $Port -TimeoutMs 45000)) {
        try { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } catch {}
        throw "Firefox remote debugging port $Port did not open"
    }
    return [pscustomobject]@{
        Pid = $process.Id
        ProfileDir = $ProfileDir
        Port = $Port
        LogDir = $LogDir
        Stdout = $stdout
        Stderr = $stderr
        StartedAt = (Get-Date).ToUniversalTime()
    }
}

function Stop-FirefoxTestInstance {
    param(
        [Parameter(Mandatory)]$Instance
    )
    $profile = $Instance.ProfileDir
    $port = $Instance.Port
    try {
        $proc = Get-Process -Id $Instance.Pid -ErrorAction SilentlyContinue
        if ($proc) {
            & taskkill /PID $Instance.Pid /T /F 2>&1 | Out-Null
        }
    } catch {}
    # Also kill any Firefox whose command line references this unique profile/port.
    try {
        $all = Get-CimInstance Win32_Process -Filter "Name='firefox.exe'" -ErrorAction SilentlyContinue
        foreach ($p in $all) {
            $cmd = $p.CommandLine
            if ($cmd -and ($cmd -like "*$profile*" -or $cmd -like "*--remote-debugging-port $port*")) {
                try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
            }
        }
    } catch {}
    Start-Sleep -Seconds 2
    $still = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
    if ($still) {
        throw "Firefox test port $port is still listening after cleanup"
    }
}

function Build-ExtensionZip {
    param(
        [Parameter(Mandatory)][string]$ExtensionDir,
        [Parameter(Mandatory)][string]$Destination
    )
    $stage = Join-Path ([System.IO.Path]::GetTempPath()) ("pb005f-ext-" + [guid]::NewGuid().ToString("N"))
    try {
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        Copy-Item -Path (Join-Path $ExtensionDir '*') -Destination $stage -Recurse -Force
        if (Test-Path -LiteralPath $Destination) { Remove-Item -LiteralPath $Destination -Force }
        Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $Destination -Force
    } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

function Install-Extension {
    param(
        [Parameter(Mandatory)][string]$SessionId,
        [Parameter(Mandatory)][string]$ExtensionDir,
        [Parameter(Mandatory)][string]$RunDir
    )
    $zip = Join-Path $RunDir "extension.zip"
    Build-ExtensionZip -ExtensionDir $ExtensionDir -Destination $zip
    $base64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($zip))
    $response = Invoke-Bidi -Method "webExtension.install" -Params @{
        session = $SessionId
        extensionData = @{ type = "base64"; value = $base64 }
    } -TimeoutMs 30000
    Assert-BidiOk -Response $response -Context "webExtension.install"
    return $response.result.extension
}

function Get-FirefoxTree {
    param(
        [Parameter(Mandatory)][int]$RootPid,
        [Parameter(Mandatory)][string]$ProfilePath,
        [Parameter(Mandatory)][int]$Port
    )
    $all = Get-CimInstance Win32_Process -Filter "Name='firefox.exe'" -ErrorAction SilentlyContinue
    $pids = New-Object System.Collections.Generic.HashSet[int]
    $queue = New-Object System.Collections.Queue
    $queue.Enqueue($RootPid)
    while ($queue.Count -gt 0) {
        $current = [int]$queue.Dequeue()
        if ($pids.Contains($current)) { continue }
        [void]$pids.Add($current)
        foreach ($child in ($all | Where-Object { $_.ParentProcessId -eq $current })) {
            $queue.Enqueue([int]$child.ProcessId)
        }
    }
    foreach ($proc in $all) {
        $cmd = $proc.CommandLine
        if ($cmd -and ($cmd -like "*$ProfilePath*" -or $cmd -like "*--remote-debugging-port $Port*")) {
            if (-not $pids.Contains([int]$proc.ProcessId)) {
                [void]$pids.Add([int]$proc.ProcessId)
                $queue.Enqueue([int]$proc.ProcessId)
            }
        }
    }
    while ($queue.Count -gt 0) {
        $current = [int]$queue.Dequeue()
        if ($pids.Contains($current)) { continue }
        [void]$pids.Add($current)
        foreach ($child in ($all | Where-Object { $_.ParentProcessId -eq $current })) {
            if (-not $pids.Contains([int]$child.ProcessId)) { $queue.Enqueue([int]$child.ProcessId) }
        }
    }
    return @($pids)
}

function Measure-FirefoxProcesses {
    param(
        [Parameter(Mandatory)][int]$RootPid,
        [Parameter(Mandatory)][string]$ProfilePath,
        [Parameter(Mandatory)][int]$Port,
        [hashtable]$PreviousCpu = @{},
        [string]$Label = "measurement"
    )
    $pidList = Get-FirefoxTree -RootPid $RootPid -ProfilePath $ProfilePath -Port $Port
    $processes = @()
    $cpuByPid = @{}
    $totalPrivate = 0
    $totalWorking = 0
    $totalCpu = 0.0
    $totalCpuDelta = 0.0
    $mainPrivate = $null
    $mainWorking = $null
    $mainCpu = $null
    $mainStart = $null
    foreach ($pid in $pidList) {
        try {
            $p = Get-Process -Id $pid -ErrorAction Stop
            $start = $p.StartTime
            $private = [int64]$p.PrivateMemorySize64
            $working = [int64]$p.WorkingSet64
            $cpu = [double]$p.TotalProcessorTime.TotalSeconds
            $cpuByPid[$pid] = $cpu
            $delta = $null
            if ($PreviousCpu.ContainsKey($pid)) {
                $delta = $cpu - [double]$PreviousCpu[$pid]
                $totalCpuDelta += $delta
            }
            $totalPrivate += $private
            $totalWorking += $working
            $totalCpu += $cpu
            if ($pid -eq $RootPid) {
                $mainPrivate = $private
                $mainWorking = $working
                $mainCpu = $cpu
                $mainStart = $start
            }
            $processes += [pscustomobject]@{
                pid = $pid
                name = $p.ProcessName
                startTime = $start.ToUniversalTime().ToString("o")
                privateBytesMiB = [math]::Round($private / 1MB, 2)
                workingSetMiB = [math]::Round($working / 1MB, 2)
                cpuSeconds = [math]::Round($cpu, 3)
                cpuDeltaSeconds = if ($delta -ne $null) { [math]::Round($delta, 3) } else { $null }
            }
        } catch {
            $processes += [pscustomobject]@{
                pid = $pid
                name = "unavailable"
                startTime = $null
                privateBytesMiB = $null
                workingSetMiB = $null
                cpuSeconds = $null
                cpuDeltaSeconds = $null
            }
        }
    }
    $system = $null
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $system = [pscustomobject]@{
            totalPhysicalMemoryMiB = [math]::Round($os.TotalVisibleMemorySize / 1024, 0)
            freePhysicalMemoryMiB = [math]::Round($os.FreePhysicalMemory / 1024, 0)
        }
    } catch { $system = $null }

    return [pscustomobject]@{
        label = $Label
        timestampUtc = (Get-Date).ToUniversalTime().ToString("o")
        rootPid = $RootPid
        profilePath = (Get-SanitizedText $ProfilePath)
        port = $Port
        processCount = $processes.Count
        processes = $processes
        totalPrivateBytesMiB = [math]::Round($totalPrivate / 1MB, 2)
        totalWorkingSetMiB = [math]::Round($totalWorking / 1MB, 2)
        totalCpuSeconds = [math]::Round($totalCpu, 3)
        totalCpuDeltaSeconds = [math]::Round($totalCpuDelta, 3)
        mainProcessPrivateBytesMiB = if ($mainPrivate -ne $null) { [math]::Round($mainPrivate / 1MB, 2) } else { $null }
        mainProcessWorkingSetMiB = if ($mainWorking -ne $null) { [math]::Round($mainWorking / 1MB, 2) } else { $null }
        mainProcessCpuSeconds = if ($mainCpu -ne $null) { [math]::Round($mainCpu, 3) } else { $null }
        mainProcessStartTime = if ($mainStart -ne $null) { $mainStart.ToUniversalTime().ToString("o") } else { $null }
        system = $system
        cpuByPid = $cpuByPid
    }
}

function Save-SanitizedJson {
    param(
        [Parameter(Mandatory)]$Object,
        [Parameter(Mandatory)][string]$Path
    )
    $json = $Object | ConvertTo-Json -Depth 30
    $json = Get-SanitizedText $json
    Set-Content -LiteralPath $Path -Value $json -Encoding UTF8
}

function Median {
    param([double[]]$Values)
    if (-not $Values -or $Values.Count -eq 0) { return $null }
    $sorted = $Values | Sort-Object
    $n = $sorted.Count
    if ($n % 2 -eq 1) { return [double]$sorted[[int]($n / 2)] }
    return ([double]$sorted[$n / 2 - 1] + [double]$sorted[$n / 2]) / 2.0
}

function Percentile95 {
    param([double[]]$Values)
    if (-not $Values -or $Values.Count -eq 0) { return $null }
    $sorted = $Values | Sort-Object
    $index = [math]::Ceiling(0.95 * $sorted.Count) - 1
    if ($index -lt 0) { $index = 0 }
    if ($index -ge $sorted.Count) { $index = $sorted.Count - 1 }
    return [double]$sorted[$index]
}

function StdDev {
    param([double[]]$Values)
    if (-not $Values -or $Values.Count -lt 2) { return 0.0 }
    $mean = ($Values | Measure-Object -Average).Average
    $sum = 0.0
    foreach ($v in $Values) { $sum += [math]::Pow(($v - $mean), 2) }
    return [math]::Sqrt($sum / ($Values.Count - 1))
}

function Start-FirefoxSession {
    param(
        [Parameter(Mandatory)][string]$RunDir,
        [Parameter(Mandatory)][int]$Port
    )
    $profile = Join-Path $RunDir "profile"
    $logDir = Join-Path $RunDir "firefox-logs"
    $instance = Start-FirefoxTestInstance -ProfileDir $profile -Port $Port -LogDir $logDir
    $log = Join-Path $RunDir "run.log"
    $sessionId = $null
    $extId = $null
    try {
        $wsUri = "ws://127.0.0.1:$Port/session"
        Initialize-BidiClient -Uri $wsUri -LogPath $log
        # Retry session.new; it is safe before any effects.
        $session = $null
        for ($i = 1; $i -le 10; $i++) {
            try {
                $session = Invoke-Bidi -Method "session.new" -Params @{ capabilities = @{ browserName = "firefox" } } -TimeoutMs 20000
                Assert-BidiOk -Response $session -Context "session.new"
                break
            } catch {
                Add-RunLog -LogPath $log -Message "session.new attempt $i failed: $($_.Exception.Message)"
                Start-Sleep -Seconds 2
            }
        }
        if (-not $session) { throw "session.new failed after retries" }
        $sessionId = $session.result.sessionId
        $firefoxPid = $session.result.capabilities."moz:processID"
        if (-not $firefoxPid) { $firefoxPid = $instance.Pid }
        Add-RunLog -LogPath $log -Message "sessionId obtained; Firefox pid=$firefoxPid"
        $extDir = Join-Path $PSScriptRoot "extension"
        $extId = Install-Extension -SessionId $sessionId -ExtensionDir $extDir -RunDir $RunDir
        Add-RunLog -LogPath $log -Message "extension installed id=$extId"
        return [pscustomobject]@{
            Instance = $instance
            SessionId = $sessionId
            ExtensionId = $extId
            FirefoxPid = [int]$firefoxPid
            Port = $Port
            Log = $log
            RunDir = $RunDir
            ProfileDir = $profile
        }
    } catch {
        Add-RunLog -LogPath $log -Message "SESSION START FAILED: $($_.Exception.Message)"
        try { Close-BidiClient } catch {}
        try { Stop-FirefoxTestInstance -Instance $instance } catch {}
        throw
    }
}

function Stop-FirefoxSession {
    param([Parameter(Mandatory)]$Session)
    $log = $Session.Log
    try {
        if ($Session.ExtensionId) {
            try {
                $u = Invoke-Bidi -Method "webExtension.uninstall" -Params @{ extension = $Session.ExtensionId } -TimeoutMs 10000
                if ($u.PSObject.Properties.Name -contains "error") {
                    Add-RunLog -LogPath $log -Message "cleanup uninstall (no fatal): $($u.error)"
                } else {
                    Add-RunLog -LogPath $log -Message "cleanup uninstall OK"
                }
            } catch {
                Add-RunLog -LogPath $log -Message "cleanup uninstall error: $($_.Exception.Message)"
            }
        }
    } catch {}
    try {
        if ($Session.SessionId) {
            $se = Invoke-Bidi -Method "session.end" -Params @{} -TimeoutMs 10000
            if ($se.PSObject.Properties.Name -contains "error") {
                Add-RunLog -LogPath $log -Message "cleanup session.end (no fatal): $($se.error)"
            } else {
                Add-RunLog -LogPath $log -Message "cleanup session.end OK"
            }
        }
    } catch {
        Add-RunLog -LogPath $log -Message "cleanup session.end error: $($_.Exception.Message)"
    }
    try { Close-BidiClient } catch {}
    try { Stop-FirefoxTestInstance -Instance $Session.Instance } catch {
        Add-RunLog -LogPath $log -Message "cleanup instance error: $($_.Exception.Message)"
    }
}

function Remove-RunProfile {
    param([Parameter(Mandatory)][string]$RunDir)
    $profile = Join-Path $RunDir "profile"
    if (Test-Path -LiteralPath $profile) {
        Remove-Item -LiteralPath $profile -Recurse -Force -ErrorAction SilentlyContinue
    }
    $zip = Join-Path $RunDir "extension.zip"
    if (Test-Path -LiteralPath $zip) {
        Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
    }
}