# core.ps1 - общие функции: пути, adb, журнал, блокировки.
# Требуется PowerShell 5.1. Файл сохранён в UTF-8 с BOM.

$ErrorActionPreference = 'Stop'

function Get-ConfigFile {
    param([string]$Name)
    $inCfg = Join-Path (Join-Path $script:Root 'config') $Name
    if (Test-Path -LiteralPath $inCfg) { return $inCfg }
    return (Join-Path $script:Root $Name)
}

function Initialize-Paths {
    $script:LogsDir    = $(if ($env:OP16_LOGS_DIR) { $env:OP16_LOGS_DIR } else { Join-Path $script:Root 'logs' })
    $script:DataDir    = $(if ($env:OP16_DATA_DIR) { $env:OP16_DATA_DIR } else { Join-Path $script:Root 'data' })
    $script:ReportsDir = $(if ($env:OP16_REPORTS_DIR) { $env:OP16_REPORTS_DIR } else { Join-Path $script:Root 'reports' })
    $script:ApkDir     = Join-Path $script:Root 'apks'
    $script:ToolsDir   = Join-Path $script:Root 'tools'
    foreach ($d in @($script:LogsDir, $script:DataDir, $script:ReportsDir)) {
        if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d | Out-Null }
    }
    $script:SessionLog = Join-Path $script:LogsDir ('session-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.log')
    $script:JournalFile = Join-Path $script:LogsDir 'history.jsonl'
}

function Write-SessionLog {
    param([string]$Line)
    if (-not $script:SessionLog) { return }
    try {
        $stamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        [IO.File]::AppendAllText($script:SessionLog, "[$stamp] $Line`r`n", (New-Object Text.UTF8Encoding($false)))
    } catch { }
}

function Write-Ui {
    param([string]$Message, [string]$Kind = 'info')
    $Message = T $Message
    if ($Kind -eq 'warn' -and $script:Gui) { $script:Gui.RunWarnCount = [int]$script:Gui.RunWarnCount + 1 }
    if ($Kind -eq 'bad' -and $script:Gui)  { $script:Gui.RunErrCount  = [int]$script:Gui.RunErrCount + 1 }
    $prefix = switch ($Kind) {
        'ok'   { '  [✓]   ' }
        'warn' { '  [!]   ' }
        'bad'  { '  [✗]   ' }
        'head' { '' }
        default { '  ' }
    }
    $line = $prefix + $Message
    if ($script:Gui -and $null -ne $script:Gui.LogEntries) {
        $script:Gui.LogEntries.Add([pscustomobject]@{ Line = $line; Kind = $Kind })
        while ($script:Gui.LogEntries.Count -gt 600) { $script:Gui.LogEntries.RemoveAt(0) }
    }
    if ($script:GuiActive -and $script:Gui -and $script:Gui.LogBox) {
        try {
            $box = $script:Gui.LogBox
            if ($box -is [Windows.Forms.RichTextBox]) {
                $th = $script:Gui.Theme
                $color = switch ($Kind) {
                    'ok'   { $th.Ok }
                    'warn' { $th.Warn }
                    'bad'  { $th.Bad }
                    'head' { $th.Accent }
                    default { $th.Text }
                }
                $box.SelectionStart = $box.TextLength
                $box.SelectionLength = 0
                $box.SelectionColor = $color
                if ($Kind -eq 'head') {
                    $box.SelectionFont = (New-UiFont -Size $box.Font.Size -Style Bold -Mono)
                } else {
                    $box.SelectionFont = $box.Font
                }
                $box.AppendText($line + "`r`n")
                $box.SelectionColor = $th.Text
                $box.SelectionFont = $box.Font
            } else {
                $box.AppendText($line + "`r`n")
            }
            $box.SelectionStart = $box.TextLength
            $box.ScrollToCaret()
            [Windows.Forms.Application]::DoEvents()
        } catch { }
    } else {
        $color = switch ($Kind) {
            'ok'   { 'Green' }
            'warn' { 'Yellow' }
            'bad'  { 'Red' }
            'head' { 'Cyan' }
            default { 'Gray' }
        }
        Write-Host $line -ForegroundColor $color
    }
    Write-SessionLog $line
}

function Say  { param([string]$m) Write-Ui $m 'info' }
function Ok   { param([string]$m) Write-Ui $m 'ok' }
function Warn { param([string]$m) Write-Ui $m 'warn' }
function Bad  { param([string]$m) Write-Ui $m 'bad' }
function Head { param([string]$m) Write-Ui '' 'info'; Write-Ui "== $m" 'head' }

function Get-ShortHash {
    param([string]$Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))
    } finally {
        $sha.Dispose()
    }
    return ([BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant().Substring(0, 12)
}

function ConvertTo-WinArg {
    param([string]$Value)
    if ($null -eq $Value) { return '""' }
    if ($Value -eq '') { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }
    $escaped = $Value -replace '(\\+)$', '$1$1'
    $escaped = $escaped -replace '"', '\"'
    return '"' + $escaped + '"'
}

function Find-Adb {
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:OP16_ADB) { $candidates.Add($env:OP16_ADB) }
    $candidates.Add((Join-Path $script:Root 'platform-tools\adb.exe'))
    $candidates.Add((Join-Path (Split-Path $script:Root -Parent) 'platform-tools\adb.exe'))
    $candidates.Add((Join-Path $script:ToolsDir 'adb.exe'))
    if ($env:LOCALAPPDATA) { $candidates.Add((Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe')) }
    $candidates.Add('C:\platform-tools\adb.exe')
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return (Resolve-Path -LiteralPath $c).Path }
    }
    $cmd = Get-Command adb.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    if ($script:GuiActive -and -not $env:OP16_OFFLINE_TEST) {
        try {
            $ans = [Windows.Forms.MessageBox]::Show(
                (T "adb.exe (Android SDK Platform-Tools) не найден на ПК.`r`n`r`nСкачать официальный пакет Google Platform-Tools (~7 МБ) в папку программы прямо сейчас?"),
                'Android SDK Platform-Tools (ADB)', 'YesNo', 'Question')
            if ($ans -eq 'Yes') {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                $zipUrl = 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip'
                $tmpZip = Join-Path ([IO.Path]::GetTempPath()) ('platform-tools-' + [Guid]::NewGuid().ToString('N').Substring(0, 8) + '.zip')
                Say ('Скачиваю Android SDK Platform-Tools: ' + $zipUrl)
                Invoke-WebRequest -Uri $zipUrl -OutFile $tmpZip -UseBasicParsing -TimeoutSec 180
                Add-Type -AssemblyName System.IO.Compression.FileSystem
                [System.IO.Compression.ZipFile]::ExtractToDirectory($tmpZip, $script:Root)
                Remove-Item -LiteralPath $tmpZip -Force -ErrorAction SilentlyContinue
                $dlAdb = Join-Path $script:Root 'platform-tools\adb.exe'
                if (Test-Path -LiteralPath $dlAdb) {
                    Ok ('Platform-Tools установлены: ' + $dlAdb)
                    return (Resolve-Path -LiteralPath $dlAdb).Path
                }
            }
        } catch {
            Warn ('Не удалось скачать Platform-Tools автоматически: ' + $_.Exception.Message)
        }
    }
    throw 'adb.exe не найден. Положите platform-tools рядом с папкой программы, в tools\ или добавьте adb в PATH.'
}

function Export-AdbToProcessEnv {
    $adbExe = ''
    if ($script:AdbPath -and (Test-Path -LiteralPath $script:AdbPath)) {
        $adbExe = $script:AdbPath
    } else {
        try { $adbExe = Find-Adb } catch { $adbExe = '' }
    }
    if (-not $adbExe) { return '' }
    $adbDir = Split-Path -Parent $adbExe
    $parts = @($env:PATH -split ';' | Where-Object { $_ })
    if ($parts -notcontains $adbDir) {
        $env:PATH = $adbDir + ';' + $env:PATH
    }
    if ((Split-Path -Leaf $adbDir) -ieq 'platform-tools') {
        $sdkRoot = Split-Path -Parent $adbDir
        if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = $sdkRoot }
        if (-not $env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT = $sdkRoot }
    }
    return $adbDir
}

function Initialize-Adb {
    if ($script:AdbPath -and (Test-Path -LiteralPath $script:AdbPath)) { return }
    $script:AdbPath = Find-Adb
}

function Invoke-Adb {
    param(
        [string[]]$Arguments,
        [int]$Timeout = 65,
        [switch]$AllowFail,
        [int]$Retries = 1
    )
    if (-not $script:AdbPath) { Initialize-Adb }
    $argString = (($Arguments | ForEach-Object { ConvertTo-WinArg ([string]$_) }) -join ' ')
    $maxAttempts = [Math]::Max(1, 1 + $Retries)
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        if ($env:OP16_FAKE_ADB_INPROC -eq '1' -and $script:AdbPath -match '[\\/]adb\.cmd$') {
            $fakePs = Join-Path (Split-Path -Parent $script:AdbPath) 'fake.ps1'
            if (Test-Path -LiteralPath $fakePs) {
                if (-not $script:FakeAdbRunspace) {
                    $rs = [runspacefactory]::CreateRunspace()
                    $rs.Open()
                    $script:FakeAdbRunspace = $rs
                }
                $ps = [powershell]::Create()
                $ps.Runspace = $script:FakeAdbRunspace
                try {
                    [void]$ps.AddScript('$global:__FakeAdbCode = 0; $global:__FakeAdbErr = ""; $fp = $args[0]; $fa = @($args[1]); & $fp @fa').AddArgument($fakePs).AddArgument($Arguments)
                    $resLines = @($ps.Invoke() | ForEach-Object { [string]$_ })
                    $out = ($resLines -join "`r`n")
                    $code = [int]$ps.Runspace.SessionStateProxy.GetVariable('__FakeAdbCode')
                    $err = [string]$ps.Runspace.SessionStateProxy.GetVariable('__FakeAdbErr')
                } finally {
                    $ps.Dispose()
                }
                $sw.Stop()
                $combined = ($err + ' ' + $out)
                if ($code -ne 0 -and $attempt -lt $maxAttempts -and ($combined -match "device offline|protocol fault|cannot connect|closed|device '.*' not found|device not found")) {
                    Start-Sleep -Milliseconds 700
                    continue
                }
                Write-AdbTrace -Arguments $Arguments -Code $code -Ms $sw.ElapsedMilliseconds -ErrorText $(if ($code -ne 0) { $err.Trim() } else { '' })
                if ($code -ne 0) {
                    $msg = @($err.Trim(), $out.Trim()) | Where-Object { $_ }
                    if (-not $msg) { $msg = @("код $code") }
                    if (-not $AllowFail) { throw ('adb: ' + ($msg -join ' ')) }
                    $combAllow = @($out.Trim(), $err.Trim()) | Where-Object { $_ }
                    if ($combAllow.Count -gt 0) { return ($combAllow -join "`r`n") }
                }
                return $out.TrimEnd("`r", "`n")
            }
        }
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
        if ($script:AdbPath -match '\.(cmd|bat)$') {
            $psi.FileName = $env:ComSpec
            $psi.Arguments = '/d /s /c ""' + ($script:AdbPath -replace '"', '') + '" ' + $argString + '"'
        } else {
            $psi.FileName = $script:AdbPath
            $psi.Arguments = $argString
        }
        $p = New-Object System.Diagnostics.Process
        $p.StartInfo = $psi
        [void]$p.Start()
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit($Timeout * 1000)) {
            try { $p.Kill() } catch { }
            try { $p.Dispose() } catch { }
            $sw.Stop()
            Write-AdbTrace -Arguments $Arguments -Code -1 -Ms $sw.ElapsedMilliseconds -ErrorText 'timeout'
            try {
                if ($script:AdbPath -notmatch '\.(cmd|bat)$') {
                    Start-Process -FilePath $script:AdbPath -ArgumentList 'reconnect' -NoNewWindow -ErrorAction SilentlyContinue | Out-Null
                }
            } catch { }
            throw ("adb не ответил за $Timeout с: " + ($Arguments -join ' '))
        }
        $out = $outTask.Result
        $err = $errTask.Result
        $code = $p.ExitCode
        $p.Dispose()
        $sw.Stop()
        $combined = ($err + ' ' + $out)
        if ($code -ne 0 -and $attempt -lt $maxAttempts -and ($combined -match "device offline|protocol fault|cannot connect|closed|device '.*' not found|device not found")) {
            Start-Sleep -Milliseconds 700
            continue
        }
        Write-AdbTrace -Arguments $Arguments -Code $code -Ms $sw.ElapsedMilliseconds -ErrorText $(if ($code -ne 0) { $err.Trim() } else { '' })
        if ($code -ne 0) {
            $msg = @($err.Trim(), $out.Trim()) | Where-Object { $_ }
            if (-not $msg) { $msg = @("код $code") }
            if (-not $AllowFail) { throw ('adb: ' + ($msg -join ' ')) }
            $combAllow = @($out.Trim(), $err.Trim()) | Where-Object { $_ }
            if ($combAllow.Count -gt 0) { return ($combAllow -join "`r`n") }
        }
        return $out.TrimEnd("`r", "`n")
    }
}

function Write-AdbTrace {
    param([string[]]$Arguments, [int]$Code, [long]$Ms, [string]$ErrorText = '')
    if (-not $script:LogsDir) { return }
    try {
        $traceFile = Join-Path $script:LogsDir 'adb.jsonl'
        $entry = [ordered]@{
            time = (Get-Date -Format 's')
            cmd  = (($Arguments | Select-Object -First 6) -join ' ')
            rc   = $Code
            ms   = $Ms
        }
        if ($ErrorText) { $entry['err'] = $ErrorText.Substring(0, [Math]::Min(160, $ErrorText.Length)) }
        [IO.File]::AppendAllText($traceFile, ($entry | ConvertTo-Json -Compress) + "`r`n", (New-Object Text.UTF8Encoding($false)))
    } catch { }
}

function Invoke-Sh {
    param(
        [string]$Command,
        [switch]$AllowFail,
        [int]$Timeout = 65
    )
    if (-not $script:Serial) { throw 'Телефон не выбран.' }
    return Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', $Command) -Timeout $Timeout -AllowFail:$AllowFail
}

function Get-Devices {
    $out = Invoke-Adb -Arguments @('devices', '-l')
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^(\S+)\s+device\s*(.*)$') {
            $serial = $Matches[1]
            $rest = $Matches[2]
            $model = ''
            if ($rest -match 'model:(\S+)') { $model = $Matches[1] }
            $list.Add([pscustomobject]@{
                Serial = $serial
                Model  = $model
                Label  = (($model + ' · ' + $serial).Trim(' ', '·'))
            })
        }
    }
    return $list.ToArray()
}

function Get-AdbDeviceDiagnostics {
    try {
        $raw = Invoke-Adb -Arguments @('devices') -Timeout 8 -AllowFail -Retries 0
        if ($raw -match '(?m)^\S+\s+unauthorized\b') {
            return 'Телефон подключён, но ждёт подтверждения на экране (unauthorized): разблокируйте телефон и нажмите «Разрешить отладку по USB».'
        }
        if ($raw -match '(?m)^\S+\s+offline\b') {
            return 'Телефон в состоянии offline: разблокируйте экран, переподключите кабель и при необходимости переключите USB в «Передача файлов» (на ColorOS 17 — «USB-модем»).'
        }
    } catch { }
    return 'Телефон не найден. Включите отладку по USB, подтвердите запрос «Разрешить отладку по USB» на экране, при необходимости выберите режим «Передача файлов» (на ColorOS 17 — «USB-модем»).'
}

function Select-Device {
    param([string]$Serial)
    $devices = @(Get-Devices)
    if (-not $devices -or $devices.Count -eq 0) {
        throw (Get-AdbDeviceDiagnostics)
    }
    $device = $null
    if ($Serial) {
        $device = $devices | Where-Object { $_.Serial -eq $Serial } | Select-Object -First 1
        if (-not $device) { throw ("Устройство '$Serial' не найдено. Подключены: " + (($devices | ForEach-Object { $_.Serial }) -join ', ')) }
    } elseif ($devices.Count -eq 1) {
        $device = $devices[0]
    } else {
        throw ("Подключено несколько устройств: " + (($devices | ForEach-Object { $_.Label }) -join '; ') + ". Укажите -Serial.")
    }
    $script:Serial = $device.Serial
    $script:DeviceModel = $device.Model
    $script:DeviceHash = Get-ShortHash $device.Serial
    return $device
}

function Ensure-Device {
    if (-not $script:Serial) { Select-Device -Serial $script:OptSerial | Out-Null }
}

function Assert-OwnerProfile {
    $user = (Invoke-Sh 'am get-current-user').Trim()
    if ($user -ne '0') {
        throw "Сейчас активен профиль $user. Переключитесь на профиль владельца (0) и повторите."
    }
}

function Get-PropMap {
    $out = Invoke-Sh 'getprop'
    $map = @{}
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^\[(.+?)\]: \[(.*)\]$') { $map[$Matches[1]] = $Matches[2] }
    }
    return $map
}

function Get-Prop {
    param([string]$Name)
    return (Invoke-Sh ("getprop " + $Name)).Trim()
}

function Get-PackageSet {
    param([string[]]$Flags = @())
    $cmd = 'pm list packages'
    if ($Flags.Count -gt 0) { $cmd += ' ' + ($Flags -join ' ') }
    $cmd += ' --user 0'
    $out = Invoke-Sh $cmd
    $set = @{}
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^package:(.+)$') {
            $p = $Matches[1]
            if ($p -match '^(.+?)=([^=]+)$') { $p = $Matches[2] }
            if (Test-PackageName $p) { $set[$p] = $true }
        }
    }
    return $set
}

function Get-PackagePaths {
    $out = Invoke-Sh 'pm list packages -f -u --user 0'
    $map = @{}
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^package:(.+?)=([^=]+)$') {
            if (Test-PackageName $Matches[2]) { $map[$Matches[2]] = $Matches[1] }
        }
    }
    return $map
}

function Get-Launchable {
    $out = Invoke-Sh 'cmd package query-activities --components --user 0 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER' -AllowFail
    $set = @{}
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^([A-Za-z0-9_.]+)/[A-Za-z0-9_.$]+$') { $set[$Matches[1]] = $true }
    }
    return $set
}

function Get-NotificationPermissions {
    $text = Invoke-Sh 'dumpsys package packages'
    $result = @{}
    $pkg = $null
    $owner = $false
    foreach ($line in ($text -split "`r?`n")) {
        if ($line.Trim() -eq 'Hidden system packages:') { break }
        if ($line -match '^\s*Package \[([^\]]+)\]') {
            $pkg = $Matches[1]
            $owner = $false
            continue
        }
        if ($line -match '^\s*User (\d+):') {
            $owner = ($Matches[1] -eq '0')
            continue
        }
        if ($owner -and $pkg -and $line -match '^\s*android\.permission\.POST_NOTIFICATIONS: granted=(true|false)') {
            if (-not $result.ContainsKey($pkg)) { $result[$pkg] = ($Matches[1] -eq 'true') }
        }
    }
    return $result
}

function Get-NotificationStateBundle {
    $text = Invoke-Sh 'dumpsys notification' -AllowFail
    if (-not $text) { return $null }
    $channels = @{}
    $channelDetails = @{}
    $banned = @{}
    $pkg = $null
    foreach ($line in ($text -split "`r?`n")) {
        if ($line -match 'AppSettings:\s+(\S+)\s+\((\d+)\)') {
            $uid = 0
            [void][int]::TryParse($Matches[2], [ref]$uid)
            $pkg = if ($uid -lt 100000) { $Matches[1] } else { $null }
            if ($pkg -and ($line -match '\bimportance=(?:0|NONE)\b' -or $line -match '\bbanned=true\b')) {
                $banned[$pkg] = $true
            }
            continue
        }
        if ($pkg) {
            if ($line -match '^\S' -or $line -match '^\s*(?:Zen\s*Mode|NotificationRecord|mListeners|mNotificationAssistants|ConditionProviders|NotificationHistory|Snoozed|RankingConfig|AggregateStats|UsageStats)\b') {
                $pkg = $null
                continue
            }
            if ($line -notmatch 'NotificationChannel\{' -and ($line -match '\bimportance=(?:0|NONE)\b' -or $line -match '\bbanned=true\b')) {
                $banned[$pkg] = $true
            }
            if ($line -notmatch 'mDeleted=true' -and $line -match "NotificationChannel\{mId='(.*?)', mName=") {
                $id = $Matches[1]
                $importance = 0
                if ($line -match 'mImportance=(\d+)') { $importance = [int]$Matches[1] }
                $hasShowBanner = ($line -match 'mShowBanner=(true|false)')
                $showBanner = if ($hasShowBanner) { $Matches[1] -eq 'true' } else { $true }
                $vib = ($line -match 'mVibrationEnabled=true')
                $hasSound = ($line -notmatch 'mSound=null\b')
                $lockHidden = ($line -match 'mLockscreenVisibility=-1\b')
                $locked = ($line -match 'mImportanceLockedDefaultApp=true')
                $working = ($importance -ge 3)
                if (-not $channels.ContainsKey($pkg)) { $channels[$pkg] = @{} }
                if (-not $channelDetails.ContainsKey($pkg)) { $channelDetails[$pkg] = @{} }
                $channels[$pkg][$id] = $working
                $channelDetails[$pkg][$id] = [pscustomobject]@{
                    Importance    = $importance
                    Working       = $working
                    HasShowBanner = $hasShowBanner
                    ShowBanner    = $showBanner
                    Vibration     = $vib
                    Sound         = $hasSound
                    LockHidden    = $lockHidden
                    Locked        = $locked
                }
            }
        }
    }
    return [pscustomobject]@{ Channels = $channels; ChannelDetails = $channelDetails; Banned = $banned }
}

function Get-NotificationChannels {
    $bundle = Get-NotificationStateBundle
    if (-not $bundle) { return $null }
    return $bundle.Channels
}

function Get-NotificationDeniedAppOps {
    $cmd = "echo '@@IG@@'; cmd appops query-op --user 0 POST_NOTIFICATION ignore 2>/dev/null; echo '@@DN@@'; cmd appops query-op --user 0 POST_NOTIFICATION deny 2>/dev/null"
    $out = Invoke-Sh $cmd -AllowFail
    $denied = @{}
    if (-not $out) { return $denied }
    $mode = ''
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        if ($t -eq '@@IG@@') { $mode = 'ignore'; continue }
        if ($t -eq '@@DN@@') { $mode = 'deny'; continue }
        if ($t -match 'Unknown command|Exception|Error:') { continue }
        if ($mode -and (Test-PackageName $t)) { $denied[$t] = $mode }
    }
    return $denied
}

function Get-AppNames {
    param(
        [string[]]$Packages,
        $Props = $null
    )
    if (-not $script:Names) {
        $script:Names = @{}
        $namesFile = Get-ConfigFile 'names.json'
        if ((Get-Lang) -eq 'ru' -and (Test-Path -LiteralPath $namesFile)) {
            try {
                $json = Get-Content -LiteralPath $namesFile -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($p in $json.PSObject.Properties) { $script:Names[$p.Name] = [string]$p.Value }
            } catch { }
        }
        try {
            foreach ($kv in (Get-CommunityMap -Kind 'names').GetEnumerator()) { $script:Names[$kv.Key] = $kv.Value }
        } catch { }
    }
    $names = @{}
    foreach ($kv in $script:Names.GetEnumerator()) { $names[$kv.Key] = $kv.Value }
    if (-not $Props) { $Props = Get-PropMap }
    $revision = Get-ShortHash ($Props['ro.build.fingerprint'] + '|' + $Props['ro.build.display.id'])
    $cacheFile = Join-Path $script:DataDir ('labels-' + $script:DeviceHash + '.json')
    $cachedMap = @{}
    $missingSet = @{}
    if (Test-Path -LiteralPath $cacheFile) {
        try {
            $saved = Get-Content -LiteralPath $cacheFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($saved.names) {
                foreach ($p in $saved.names.PSObject.Properties) {
                    $v = [string]$p.Value
                    $cachedMap[$p.Name] = $v
                    if (-not $names.ContainsKey($p.Name)) { $names[$p.Name] = $v }
                }
            }
            if ($saved.revision -eq $revision -and $saved.missing) {
                foreach ($mp in @($saved.missing)) {
                    $ms = [string]$mp
                    if ($ms) { $missingSet[$ms] = $true }
                }
            }
        } catch { }
    }

    $unknown = @($Packages | Where-Object { $_ -and (Test-PackageName $_) -and -not $names.ContainsKey($_) -and -not $missingSet.ContainsKey($_) } | Sort-Object -Unique)
    if ($unknown.Count -eq 0) { return $names }

    $seenInOutput = @{}
    for ($start = 0; $start -lt $unknown.Count; $start += 40) {
        $batch = @($unknown[$start..([Math]::Min($start + 39, $unknown.Count - 1))])
        if ($start -eq 0) {
            Write-Ui ("Загрузка названий приложений (0 из $($unknown.Count))…") 'info'
        } elseif ($unknown.Count -ge 100 -and $start -ge ($unknown.Count / 2) -and ($start - 40) -lt ($unknown.Count / 2)) {
            Write-Ui ("Загрузка названий приложений ($start из $($unknown.Count))…") 'info'
        }
        $cmd = 'for p in ' + ($batch -join ' ') + '; do echo $p; cmd overlay lookup $p $p:string/app_name; done'
        $out = Invoke-Sh $cmd -AllowFail
        $lines = @(($out -split "`r?`n") | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $p = $lines[$i]
            if ($batch -contains $p) {
                $seenInOutput[$p] = $true
                $label = ''
                if (($i + 1) -lt $lines.Count -and ($batch -notcontains $lines[$i + 1])) {
                    $label = $lines[$i + 1]
                    $i++
                }
                if ($label -and $label -notmatch '^(Error|error|Unknown|unknown|Exception|@|res/|app_name$)') {
                    $label = ($label -split ' -> ')[-1].Trim()
                    $isPackageName = ($label -match '^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+)+$')
                    if (-not $isPackageName -and $label.Length -gt 0 -and $label.Length -lt 90) { $names[$p] = $label }
                }
            }
        }
    }
    foreach ($p in $unknown) {
        if ($names.ContainsKey($p)) { $cachedMap[$p] = $names[$p] }
        elseif ($seenInOutput.ContainsKey($p)) { $missingSet[$p] = $true }
    }
    try {
        $saveNames = [ordered]@{}
        foreach ($k in ($cachedMap.Keys | Sort-Object)) { $saveNames[$k] = $cachedMap[$k] }
        $save = [ordered]@{
            revision = $revision
            names    = $saveNames
            missing  = @($missingSet.Keys | Sort-Object)
        }
        ($save | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $cacheFile -Encoding UTF8
    } catch { }
    return $names
}

function Get-PowerBinding {
    $flag = (Invoke-Sh 'settings get secure speech_assist_power_wakeup').Trim()
    if ($flag -notin @('0', '1')) { return $null }
    $xml = Get-OplusFeatureXml
    if ($xml -match 'name="oplus\.software\.speech_assist_for_breeno"') { return $flag }
    return $null
}

function ConvertFrom-BatteryDurationMs {
    param([string]$Text)
    if (-not $Text) { return [int64]0 }
    [int64]$ms = 0
    foreach ($m in [regex]::Matches($Text, '(\d+)\s*(ms|d|h|m|s)\b')) {
        $v = [int64]0
        if (-not [int64]::TryParse($m.Groups[1].Value, [ref]$v)) { continue }
        switch ($m.Groups[2].Value) {
            'd'  { $ms += $v * 86400000 }
            'h'  { $ms += $v * 3600000 }
            'm'  { $ms += $v * 60000 }
            's'  { $ms += $v * 1000 }
            'ms' { $ms += $v }
        }
    }
    return $ms
}

function Format-BatteryDuration {
    param([int64]$Ms)
    if ($Ms -le 0) { return '' }
    if ($Ms -lt 1000) { return (T '<1с') }
    $totalSec = [int64][Math]::Round($Ms / 1000.0)
    $h = [int64][Math]::Floor($totalSec / 3600)
    $rem = $totalSec % 3600
    $m = [int64][Math]::Floor($rem / 60)
    $s = $rem % 60
    if ($h -ge 24) {
        $d = [int64][Math]::Floor($h / 24)
        $h = $h % 24
        return ($d.ToString() + (T 'д ') + $h.ToString() + (T 'ч'))
    }
    if ($h -gt 0) { return ($h.ToString() + (T 'ч ') + $m.ToString() + (T 'м')) }
    if ($m -ge 10) { return ($m.ToString() + (T 'м')) }
    if ($m -gt 0) { return ($m.ToString() + (T 'м ') + $s.ToString() + (T 'с')) }
    return ($s.ToString() + (T 'с'))
}

function Format-BatteryUsageCell {
    param($Entry)
    if (-not $Entry) { return '—' }
    if ($Entry.FgMs -ge 1000) { return ((Format-BatteryDuration $Entry.FgMs) + (T ' (экран)')) }
    if ($Entry.CpuMs -ge 1000) { return ((T 'CPU ') + (Format-BatteryDuration $Entry.CpuMs)) }
    return '—'
}

function Resolve-BatteryUid {
    param([string]$UidToken)
    if ($UidToken -match '^u0a(\d+)$') { return [string](10000 + [int]$Matches[1]) }
    return $UidToken
}

function Get-BatteryUsage {
    $uidMap = @{}
    $out = Invoke-Sh 'pm list packages -U --user 0'
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^package:(\S+)\s+uid:(\d+)') { $uidMap[$Matches[2]] = $Matches[1] }
    }
    $stats = Invoke-Sh 'dumpsys batterystats --charged' -AllowFail
    [int64]$onBatteryMs = 0
    [int64]$screenOnMs = 0
    $mahByUid = @{}
    $fgByUid = @{}
    $cpuByUid = @{}
    $curUid = ''
    foreach ($line in ($stats -split "`r?`n")) {
        if ($onBatteryMs -eq 0 -and $line -match '^\s*Time on battery:\s*(.+?)\s*\(') {
            $onBatteryMs = ConvertFrom-BatteryDurationMs $Matches[1]
            continue
        }
        if ($screenOnMs -eq 0 -and $line -match '^\s*Screen on:\s*(.+?)\s*\(') {
            $screenOnMs = ConvertFrom-BatteryDurationMs $Matches[1]
            continue
        }
        if ($line -match '^\s*Uid (u0a\d+|\d+):\s*([\d.]+)') {
            $u = Resolve-BatteryUid $Matches[1]
            $mah = 0.0
            [void][double]::TryParse($Matches[2], [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$mah)
            $mahByUid[$u] = $mah
            continue
        }
        if ($line -match '^  (u0a\d+|\d+):\s*$') {
            $curUid = Resolve-BatteryUid $Matches[1]
            continue
        }
        if ($curUid -and $line -match '^\s{4}Foreground activities:\s*(.+?)\s+realtime') {
            $fgMs = ConvertFrom-BatteryDurationMs $Matches[1]
            if ($fgMs -gt 0) {
                $prev = if ($fgByUid.ContainsKey($curUid)) { [int64]$fgByUid[$curUid] } else { [int64]0 }
                $fgByUid[$curUid] = $prev + $fgMs
            }
            continue
        }
        if ($curUid -and $line -match '^\s{4}Total cpu time:\s*u=(.+?)\s+s=(.+)$') {
            $uMs = ConvertFrom-BatteryDurationMs $Matches[1]
            $sMs = ConvertFrom-BatteryDurationMs $Matches[2]
            $tot = $uMs + $sMs
            if ($tot -gt 0) {
                $prevC = if ($cpuByUid.ContainsKey($curUid)) { [int64]$cpuByUid[$curUid] } else { [int64]0 }
                $cpuByUid[$curUid] = $prevC + $tot
            }
            continue
        }
        if ($curUid -and $line -match '^\S') { $curUid = '' }
    }
    $script:LastBatterySummary = [pscustomobject]@{
        OnBatteryMs = $onBatteryMs
        ScreenOnMs  = $screenOnMs
    }
    $allUids = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($k in $mahByUid.Keys) { [void]$allUids.Add([string]$k) }
    foreach ($k in $fgByUid.Keys) { [void]$allUids.Add([string]$k) }
    foreach ($k in $cpuByUid.Keys) { [void]$allUids.Add([string]$k) }
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($u in $allUids) {
        $mah = if ($mahByUid.ContainsKey($u)) { [double]$mahByUid[$u] } else { 0.0 }
        $fg  = if ($fgByUid.ContainsKey($u))  { [int64]$fgByUid[$u] }  else { [int64]0 }
        $cpu = if ($cpuByUid.ContainsKey($u)) { [int64]$cpuByUid[$u] } else { [int64]0 }
        if ($mah -le 0 -and $fg -lt 1000) { continue }
        $pkg = $uidMap[$u]
        if (-not $pkg) { $pkg = "uid $u" }
        $rows.Add([pscustomobject]@{
            Package = $pkg
            Mah     = $mah
            FgMs    = $fg
            CpuMs   = $cpu
        })
    }
    return @($rows | Sort-Object @{ Expression = 'Mah'; Descending = $true }, @{ Expression = 'FgMs'; Descending = $true })
}

function Write-Journal {
    param(
        [string]$Event,
        [string]$Package,
        [string]$Action,
        [string]$Result,
        [string]$ErrorText,
        [string]$Key,
        [object]$Before = $null,
        [object]$After = $null
    )
    if (-not $script:JournalFile) { Initialize-Paths }
    $obj = [ordered]@{
        time    = (Get-Date -Format 's')
        device  = $script:DeviceHash
        package = $Package
        event   = $Event
        action  = $Action
        result  = $Result
        error   = $ErrorText
    }
    if ($Key)    { $obj['key'] = $Key }
    if ($null -ne $Before) { $obj['before'] = [string]$Before }
    if ($null -ne $After)  { $obj['after'] = [string]$After }
    $line = ($obj | ConvertTo-Json -Compress)
    try {
        [IO.File]::AppendAllText($script:JournalFile, $line + "`r`n", (New-Object Text.UTF8Encoding($false)))
    } catch { }
}

function Enter-DeviceLock {
    if (-not $script:DeviceHash) { throw 'Телефон не выбран.' }
    $path = Join-Path $script:DataDir ($script:DeviceHash + '.lock')
    try {
        return [IO.File]::Open($path, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    } catch {
        throw 'Этот телефон уже настраивается в другом окне.'
    }
}

function Format-Action {
    param([string]$Action)
    switch ($Action) {
        'Remove'     { 'Убрать' }
        'Disable'    { 'Отключить' }
        'Restore'    { 'Вернуть' }
        'Notify'     { 'Уведомления' }
        'Mute'       { 'Выключить' }
        'Battery'    { 'Без ограничений' }
        'Setting'    { 'Настройка' }
        'AppOps'     { 'AppOps' }
        'DeviceIdle' { 'Белый список' }
        default      { $Action }
    }
}

function Test-PackageName {
    param([string]$Name)
    if (-not $Name) { return $false }
    return ($Name -match '^[A-Za-z0-9_.]+$')
}

function Format-AdbError {
    param([string]$Text)
    $t = [string]$Text
    if (-not $t) { return $t }
    if ($t -match 'only root can delete system app') {
        return 'Android 17 запрещает удалять системные приложения без root. Пакет можно только отключить.'
    }
    if ($t -match 'Cannot disable .+ no root permission') {
        return 'Прошивка (OriginOS / Android) запрещает отключать и удалять этот системный пакет без root.'
    }
    if ($t -match 'Cannot disable system packages') {
        return 'Прошивка запрещает отключать системные приложения. Без root пакет не убрать: помогает Canta + Shizuku на самом телефоне.'
    }
    if ($t -match 'DELETE_FAILED_INTERNAL_ERROR') {
        return 'Прошивка защищает этот пакет от удаления.'
    }
    if ($t -match 'INJECT_EVENTS') {
        return 'Телефон отклоняет нажатия. На Xiaomi включите «Отладка по USB (настройки безопасности)» в параметрах разработчика.'
    }
    if ($t -match 'INSTALL_FAILED_USER_RESTRICTED') {
        return 'Установка отклонена: включите «Установка через USB» в параметрах разработчика и подтвердите установку на экране.'
    }
    if ($t -match 'INSTALL_FAILED_VERIFICATION_FAILURE') {
        return 'Проверка установки отклонена на телефоне: отключите «Проверку приложений по USB» или «Отключить проверку APK» на вкладке Сервис.'
    }
    if ($t -match 'INSTALL_FAILED_VERSION_DOWNGRADE') {
        return 'На телефоне уже установлена более новая версия этого приложения (откат невозможен без удаления — оставляем текущую).'
    }
    if ($t -match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match') {
        return 'Конфликт цифровой подписи: на телефоне стоит сборка от другого источника/автора (сначала удалите старую).'
    }
    if ($t -match 'INSTALL_FAILED_DEPRECATED_SDK_VERSION') {
        return 'Старый targetSdk: требуется флаг --bypass-low-target-sdk-block (Android 14+).'
    }
    if ($t -match 'INSTALL_FAILED_MISSING_SHARED_LIBRARY') {
        return 'Требуется зависимая системная библиотека (для Google Chrome сначала установите TrichromeLibrary64 из Global Pack).'
    }
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')
    if ($t -match '^Performing Streamed Install\s*$') {
        return 'Потоковая установка ADB прервана телефоном (включите «Установка через USB» / «Отключение мониторинга прав» на ColorOS или проверьте кабель).'
    }
    if ($t -match 'adb не ответил|did not respond within') {
        if ($isEn) {
            return ($t + "`r`nWhat to do: 1) Unlock phone screen; 2) In Developer Options keep 'USB debugging' ON and confirm the Allow prompt on screen; 3) Switch USB mode to File Transfer (called USB Modem on ColorOS 17); 4) Optional (if present on your ROM): enable 'Disable permission monitoring' and 'Disable ADB authorization timeout'; 5) Plug cable directly into a PC port and click Find.")
        }
        return ($t + "`r`nЧто сделать: 1) Разблокируйте экран телефона; 2) В «Для разработчиков» обязательно включите «Отладку по USB» и подтвердите запрос на экране; 3) Переключите USB на «Передача файлов» (на ColorOS 17 пункт может называться «USB-модем»); 4) Опционально (если пункты есть в вашей прошивке): «Отключить мониторинг разрешений» и «Отключить тайм-аут авторизации ADB»; 5) Воткните кабель в прямой порт ПК и нажмите «Найти».")
    }
    if ($t -match 'new state:\s*default') {
        if ($isEn) {
            return 'Firmware (ColorOS / Android 17) blocks disabling this protected system app via ADB without root (returned state: default).'
        }
        return 'Прошивка (ColorOS / Android 17) блокирует отключение этого системного пакета по ADB без root (вернула state: default).'
    }
    if ($t -match '\bunauthorized\b') {
        if ($isEn) { return 'USB debugging authorization pending (unauthorized): unlock the phone screen and tap Allow USB Debugging (check Always allow).' }
        return 'Телефон ждёт подтверждения отладки по USB (unauthorized): разблокируйте экран телефона и нажмите «Разрешить отладку по USB» (поставьте «Всегда разрешать»).'
    }
    if ($t -match 'device offline|protocol fault') {
        if ($isEn) { return 'USB connection dropped (offline): unlock screen, replug the cable, switch USB to File Transfer (called USB Modem on ColorOS 17), and click Find.' }
        return 'Телефон временно отвалился по USB (offline): разблокируйте экран, переподключите кабель, при необходимости переключите USB на «Передача файлов» (на ColorOS 17 — «USB-модем») и нажмите «Найти».'
    }
    if ($t -match 'WRITE_SECURE_SETTINGS|SecurityException') {
        if ($isEn) { return 'Firmware blocked system setting: in Developer Options enable Disable permission monitoring (ColorOS/OPPO/OnePlus) or USB debugging Security settings (Xiaomi/HyperOS).' }
        return 'Прошивка заблокировала системную настройку: в «Для разработчиков» включите «Отключить мониторинг разрешений» (ColorOS/OPPO/OnePlus) или «Отладка по USB (Настройки безопасности)» (Xiaomi/HyperOS).'
    }
    return $t
}
