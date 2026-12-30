# journal.ps1 - точки восстановления и журнал изменений в разрезе устройства.
# Снимок состояния делается перед любой изменяющей операцией, поэтому откат
# не зависит от того, уцелел ли журнал.

function Get-DeviceDir {
    if (-not $script:DeviceHash) { throw 'Телефон не выбран.' }
    $dir = Join-Path $script:DataDir $script:DeviceHash
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    return $dir
}

function Get-SnapshotDir {
    $dir = Join-Path (Get-DeviceDir) 'snapshots'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    return $dir
}

function Get-ToolSettingKeys {
    return @(
        'global supportIndicatorEntryMenu',
        'secure speech_assist_power_wakeup',
        'global package_verifier_enable',
        'global verifier_verify_adb_installs',
        'secure oplus_app_install_check',
        'secure nfc_payment_foreground',
        'system oplus_customize_ad_switch',
        'secure ad_switch',
        'global private_dns_mode',
        'global private_dns_specifier',
        'global oplus_gms_enable',
        'global wifi_scan_always_enabled',
        'global ble_scan_always_enabled',
        'global mobile_data_always_on',
        'global adaptive_battery_management_enabled',
        'system screen_off_timeout',
        'global settings_enable_monitor_phantom_procs',
        'global personalized_ad_enabled',
        'system vivo_ad_switch',
        'secure vivo_personalized_recommend_status',
        'secure vivo_recommended_status',
        'secure vivo_smart_recommend_service_status',
        'secure vivo_favorite_personalizedSwitch_State',
        'system settings_side_dock_ai_recommend',
        'system game_standard_promotion_mode',
        'global network_recommendations_enabled',
        'global vivo_screen_refresh_rate_mode',
        'system hiboard_enabled',
        'secure simple_hiboard_enabled',
        'global smart_launcher',
        'secure allow_notification_applist_v3',
        'secure allow_notification_applist',
        'system allow_notification_applist',
        'system min_refresh_rate',
        'system peak_refresh_rate',
        'global window_animation_scale',
        'global transition_animation_scale',
        'global animator_duration_scale'
    )
}

# Статусы применения настроек: applied / noop / not-exposed / unknown.
# Журнал пишет их рядом с before/after, а CLI и отчёт показывают, где
# прошивка проигнорировала запись вместо общего «ошибка».
$script:TweakStatus = [ordered]@{}

function Reset-TweakStatus {
    $script:TweakStatus = [ordered]@{}
}

function Write-TweakStatus {
    param(
        [string]$Key,
        [string]$Status,
        [string]$Before = '',
        [string]$After = '',
        [string]$Detail = ''
    )
    if (-not $script:TweakStatus) { $script:TweakStatus = [ordered]@{} }
    $script:TweakStatus[$Key] = [pscustomobject]@{
        Key    = $Key
        Status = $Status
        Before = $Before
        After  = $After
        Detail = $Detail
    }
}

function Get-TweakStatuses {
    if (-not $script:TweakStatus) { return @() }
    return @($script:TweakStatus.Values)
}

function Get-TweakStatusSummary {
    $counts = [ordered]@{ applied = 0; noop = 0; 'not-exposed' = 0; unknown = 0 }
    foreach ($e in (Get-TweakStatuses)) {
        $status = [string]$e.Status
        if ($counts.Contains($status)) { $counts[$status]++ } else { $counts['unknown']++ }
    }
    return $counts
}

function Format-TweakStatus {
    param([string]$Status)
    switch ($Status) {
        'applied'     { return (T 'применено') }
        'noop'        { return (T 'уже было') }
        'not-exposed' { return (T 'не поддерживается прошивкой') }
        'unknown'     { return (T 'неизвестно') }
        default       { return $Status }
    }
}

function Get-DeviceIdleWhitelist {
    $out = Invoke-Sh 'cmd deviceidle whitelist' -AllowFail
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        if ($t -match '^(?:system|user),([^,]+),') { $list.Add($Matches[1]); continue }
        if ($t -match '^[A-Za-z0-9_.]+$') { $list.Add($t) }
    }
    return $list.ToArray()
}

function Parse-AppOpsMode {
    param([string]$Output, [string]$Op)
    $rxOp = [regex]::Escape($Op)
    $lines = @($Output -split "`r?`n")
    foreach ($line in $lines) {
        $t = $line.Trim()
        if ($t -match ('^' + $rxOp + ':\s*([A-Za-z_]+)(?:;|\s|$)')) { return $Matches[1].ToLowerInvariant() }
    }
    foreach ($line in $lines) {
        $t = $line.Trim()
        if ($t -match ('^Uid mode:\s*' + $rxOp + ':\s*([A-Za-z_]+)(?:;|\s|$)')) { return $Matches[1].ToLowerInvariant() }
    }
    foreach ($line in $lines) {
        $t = $line.Trim()
        if ($t -match '^Default mode:\s*([A-Za-z_]+)(?:;|\s|$)') { return $Matches[1].ToLowerInvariant() }
    }
    if ($Output -match '(?i)\bNo operations\.?\b') { return 'default' }
    if ($Output -match '(?i):\s*(allow|ignore|deny|default|foreground)(?:;|\s|$)') {
        return $Matches[1].ToLowerInvariant()
    }
    return ''
}

function Get-AppOpsMode {
    param([string]$Package, [string]$Op)
    $out = (Invoke-Sh ('cmd appops get ' + $Package + ' ' + $Op) -AllowFail).Trim()
    return (Parse-AppOpsMode -Output $out -Op $Op)
}

function Get-AppOpsModesBatch {
    param(
        [string[]]$Packages,
        [string[]]$Ops = @('RUN_ANY_IN_BACKGROUND', 'WAKE_LOCK')
    )
    $result = @{}
    $validPkgs = @($Packages | Where-Object { $_ -and $_ -match '^[A-Za-z0-9_.]+$' } | Sort-Object -Unique)
    $validOps = @($Ops | Where-Object { $_ -and $_ -match '^[A-Z_]+$' } | Select-Object -Unique)
    if ($validPkgs.Count -eq 0 -or $validOps.Count -eq 0) { return $result }

    for ($start = 0; $start -lt $validPkgs.Count; $start += 35) {
        $batch = @($validPkgs[$start..([Math]::Min($start + 34, $validPkgs.Count - 1))])
        $opLoop = ($validOps | ForEach-Object { "echo '@@OP@@$_'; cmd appops get `$p $_" }) -join '; '
        $cmd = 'for p in ' + ($batch -join ' ') + "; do echo `"@@PKG@@`$p`"; $opLoop; done"
        $out = Invoke-Sh $cmd -AllowFail
        $curPkg = ''
        $curOp = ''
        $buf = New-Object System.Text.StringBuilder
        $flush = {
            if ($curPkg -and $curOp) {
                $m = Parse-AppOpsMode -Output $buf.ToString() -Op $curOp
                if ($m) { $result[$curPkg + '|' + $curOp] = $m }
            }
            $null = $buf.Clear()
        }
        foreach ($line in ($out -split "`r?`n")) {
            if ($line.StartsWith('@@PKG@@')) {
                & $flush
                $curPkg = $line.Substring(7).Trim()
                $curOp = ''
            } elseif ($line.StartsWith('@@OP@@')) {
                & $flush
                $curOp = $line.Substring(6).Trim()
            } else {
                [void]$buf.AppendLine($line)
            }
        }
        & $flush
    }
    return $result
}

function New-RestorePoint {
    param(
        [string]$Reason = '',
        [string[]]$Packages = @()
    )
    Ensure-Device
    $installed = Get-PackageSet
    $disabled  = Get-PackageSet @('-d')
    $system    = Get-PackageSet @('-s', '-u')

    $all = @{}
    foreach ($k in $installed.Keys) { $all[$k] = $true }
    foreach ($k in $disabled.Keys)  { $all[$k] = $true }
    foreach ($k in $system.Keys)    { $all[$k] = $true }

    $pkgState = [ordered]@{}
    foreach ($p in ($all.Keys | Sort-Object)) {
        $pkgState[$p] = [ordered]@{
            installed = [bool]$installed.ContainsKey($p)
            disabled  = [bool]$disabled.ContainsKey($p)
            system    = [bool]$system.ContainsKey($p)
        }
    }

    $settings = [ordered]@{}
    $settingKeys = @(Get-ToolSettingKeys)
    if ($settingKeys.Count -gt 0) {
        $sb = New-Object System.Text.StringBuilder
        for ($ki = 0; $ki -lt $settingKeys.Count; $ki++) {
            $parts = $settingKeys[$ki] -split ' '
            [void]$sb.Append("echo '@@K$ki@@'; settings get $($parts[0]) $($parts[1]); ")
            $settings[$settingKeys[$ki]] = ''
        }
        $rawSettings = Invoke-Sh ($sb.ToString()) -AllowFail
        $curIdx = -1
        foreach ($line in ($rawSettings -split "`r?`n")) {
            $t = $line.Trim()
            if ($t -match '^@@K(\d+)@@$') {
                $curIdx = [int]$Matches[1]
                continue
            }
            if ($curIdx -ge 0 -and $curIdx -lt $settingKeys.Count) {
                $k = $settingKeys[$curIdx]
                if (-not $settings[$k]) { $settings[$k] = $t }
                else { $settings[$k] = ($settings[$k] + "`n" + $t).Trim() }
            }
        }
    }

    $appops = [ordered]@{}
    $validAppOpsPkgs = @($Packages | Where-Object { $_ -and $_ -match '^[A-Za-z0-9_.]+$' } | Sort-Object -Unique)
    $appOpsList = @('RUN_ANY_IN_BACKGROUND', 'RUN_IN_BACKGROUND', 'WAKE_LOCK')
    if ($validAppOpsPkgs.Count -gt 3) {
        $batchModes = Get-AppOpsModesBatch -Packages $validAppOpsPkgs -Ops $appOpsList
        foreach ($p in $validAppOpsPkgs) {
            foreach ($op in $appOpsList) {
                $k = $p + '|' + $op
                if ($batchModes.ContainsKey($k) -and $batchModes[$k]) { $appops[$k] = $batchModes[$k] }
            }
        }
    } else {
        foreach ($p in $validAppOpsPkgs) {
            foreach ($op in $appOpsList) {
                $mode = Get-AppOpsMode -Package $p -Op $op
                if ($mode) { $appops[$p + '|' + $op] = $mode }
            }
        }
    }

    $id = (Get-Date -Format 'yyyyMMdd-HHmmss')
    $props = $null
    try { $props = Get-PropMap } catch { }
    $snap = [ordered]@{
        id        = $id
        device    = $script:DeviceHash
        time      = (Get-Date -Format 's')
        reason    = $Reason
        model     = $(if ($props) { [string]$props['ro.product.model'] } else { '' })
        build     = $(if ($props) { [string]$props['ro.build.display.id'] } else { '' })
        packages  = $pkgState
        settings  = $settings
        appops    = $appops
        deviceidle = @(Get-DeviceIdleWhitelist)
    }

    $dir = Get-SnapshotDir
    $file = Join-Path $dir ($id + '.json')
    ($snap | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $file -Encoding UTF8

    $old = @(Get-ChildItem -LiteralPath $dir -Filter '*.json' -File | Sort-Object Name -Descending | Select-Object -Skip 20)
    foreach ($f in $old) { try { Remove-Item -LiteralPath $f.FullName -Force } catch { } }

    Write-SessionLog ('точка восстановления: ' + $id + ' (' + $Reason + ')')
    return [pscustomobject]@{ Id = $id; Path = $file; Time = $snap.time; Reason = $Reason; Installed = $installed; Disabled = $disabled }
}

function Read-RestorePoint {
    param([string]$Id)
    $dir = Get-SnapshotDir
    if ($Id -eq 'latest' -or -not $Id) {
        $last = Get-ChildItem -LiteralPath $dir -Filter '*.json' -File | Sort-Object Name -Descending | Select-Object -First 1
        if (-not $last) { throw 'Точек восстановления нет.' }
        $file = $last.FullName
    } else {
        if ($Id -notmatch '^[0-9]{8}-[0-9]{6}$') { throw 'Неверный идентификатор точки восстановления.' }
        $file = Join-Path $dir ($Id + '.json')
        if (-not (Test-Path -LiteralPath $file)) { throw ('Точка восстановления ' + $Id + ' не найдена.') }
    }
    $snap = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($snap.device -and $snap.device -ne $script:DeviceHash) {
        throw 'Эта точка восстановления сделана на другом телефоне.'
    }
    return $snap
}

function Get-RestorePoints {
    Ensure-Device
    $dir = Get-SnapshotDir
    if (-not (Test-Path -LiteralPath $dir)) { return @() }
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.json' -File | Sort-Object Name -Descending)) {
        try {
            $j = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            $list.Add([pscustomobject]@{
                Id       = [string]$j.id
                Time     = [string]$j.time
                Reason   = [string]$j.reason
                Model    = [string]$j.model
                Build    = [string]$j.build
                Packages = @($j.packages.PSObject.Properties).Count
                Path     = $f.FullName
            })
        } catch { }
    }
    return $list.ToArray()
}

function Get-RestorePointSteps {
    param([string]$Id)
    Ensure-Device
    $snap = Read-RestorePoint -Id $Id
    $installed = Get-PackageSet
    $disabled  = Get-PackageSet @('-d')
    $steps = New-Object System.Collections.Generic.List[object]

    foreach ($prop in $snap.packages.PSObject.Properties) {
        $p = $prop.Name
        if ($p -notmatch '^[A-Za-z0-9_.]+$') { continue }
        $was = $prop.Value
        $nowInstalled = $installed.ContainsKey($p)
        $nowDisabled  = $disabled.ContainsKey($p)
        $wasInstalled = [bool]$was.installed
        $wasDisabled  = [bool]$was.disabled
        if (-not $wasInstalled) { continue }
        if ($wasDisabled -and -not $nowDisabled -and $nowInstalled) {
            $steps.Add([pscustomobject]@{ Package = $p; Action = 'Disable'; Name = $p; Note = 'было отключено' })
        } elseif (-not $wasDisabled -and (-not $nowInstalled -or $nowDisabled)) {
            $steps.Add([pscustomobject]@{ Package = $p; Action = 'Restore'; Name = $p; Note = 'было установлено и включено' })
        }
    }

    foreach ($prop in $snap.settings.PSObject.Properties) {
        $key = [string]$prop.Name
        $was = [string]$prop.Value
        $parts = $key -split ' '
        if ($parts.Count -ne 2) { continue }
        $now = (Invoke-Sh ('settings get ' + $parts[0] + ' ' + $parts[1]) -AllowFail).Trim()
        if ($now -eq $was) { continue }
        if (($now -in @('', 'null')) -and ($was -in @('', 'null'))) { continue }
        $steps.Add([pscustomobject]@{
            Package = ''; Action = 'Setting'; Name = $key; Note = ''
            Key = $key; Value = $was
        })
    }

    foreach ($prop in $snap.appops.PSObject.Properties) {
        $parts = ([string]$prop.Name) -split '\|'
        if ($parts.Count -ne 2) { continue }
        $now = Get-AppOpsMode -Package $parts[0] -Op $parts[1]
        if ($now -eq [string]$prop.Value) { continue }
        $steps.Add([pscustomobject]@{
            Package = $parts[0]; Action = 'AppOps'; Name = $parts[0]; Note = $parts[1]
            Key = $parts[1]; Value = [string]$prop.Value
        })
    }

    $nowIdle = @(Get-DeviceIdleWhitelist)
    foreach ($p in @($snap.deviceidle)) {
        if (-not $p -or $nowIdle -contains $p) { continue }
        $steps.Add([pscustomobject]@{ Package = $p; Action = 'DeviceIdle'; Name = $p; Note = 'вернуть в белый список'; Key = 'add'; Value = '' })
    }
    foreach ($p in $nowIdle) {
        if (-not $p -or @($snap.deviceidle) -contains $p) { continue }
        if ($p -notmatch '^[A-Za-z0-9_.]+$') { continue }
        $steps.Add([pscustomobject]@{ Package = $p; Action = 'DeviceIdle'; Name = $p; Note = 'убрать из белого списка'; Key = 'remove'; Value = '' })
    }

    return $steps.ToArray()
}

function Restore-ToPoint {
    param(
        [string]$Id = 'latest'
    )
    $steps = @(Get-RestorePointSteps -Id $Id)
    if ($steps.Count -eq 0) { Warn 'Состояние телефона совпадает с точкой восстановления.'; return }
    Head ('Откат к точке ' + $Id + ': ' + $steps.Count + ' действий')
    foreach ($s in $steps) {
        $label = if ($s.Package) { $s.Package } else { $s.Name }
        Say (('  ' + (Format-Action $s.Action)).PadRight(20) + $label + $(if ($s.Note) { '  (' + $s.Note + ')' } else { '' }))
    }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason ('restore-point ' + $Id)
}

function Show-RestorePoints {
    $points = @(Get-RestorePoints)
    if ($points.Count -eq 0) { Warn 'Точек восстановления для этого телефона нет.'; return }
    Head ('Точки восстановления: ' + $points.Count)
    foreach ($p in $points) {
        Say ('  ' + $p.Id + '  ' + $p.Time + '  ' + $p.Reason + '  пакетов: ' + $p.Packages)
    }
    Say ''
    Say 'Откатить: .\toolkit.ps1 restore -Point <id>   (или -Point latest)'
}

function Get-JournalEntries {
    param([switch]$AllDevices)
    if (-not $AllDevices -and -not $script:DeviceHash) { throw 'Телефон не выбран.' }
    $list = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $script:JournalFile)) { return $list.ToArray() }
    foreach ($line in (Get-Content -LiteralPath $script:JournalFile -Encoding UTF8)) {
        if (-not $line.Trim()) { continue }
        try { $j = $line | ConvertFrom-Json } catch { continue }
        if (-not $AllDevices -and $script:DeviceHash -and $j.device -and $j.device -ne $script:DeviceHash) { continue }
        $list.Add($j)
    }
    return $list.ToArray()
}

function Get-RevertSteps {
    param([switch]$All, [string[]]$Packages)
    $script:RevertNotifyHints = @{}
    $steps = New-Object System.Collections.Generic.List[object]
    $set = @{}
    if ($Packages -and $Packages.Count -gt 0) { foreach ($p in $Packages) { $set[$p] = $true } }

    $entries = @(Get-JournalEntries)
    if ($All -and -not $set.Count) {
        foreach ($j in $entries) {
            if ($j.event -in @('verified', 'confirmed') -and $j.action -in @('Remove', 'Disable') -and $j.package) {
                $set[[string]$j.package] = $true
            }
        }
        $legacy = @(Get-ChildItem -LiteralPath $script:LogsDir -Filter 'removed-*.txt' -ErrorAction SilentlyContinue)
        foreach ($file in $legacy) {
            $fileHash = ''
            if ($file.BaseName -match '^removed-([0-9a-f]{12})-') { $fileHash = $Matches[1] }
            if ($fileHash -and $fileHash -ne $script:DeviceHash) { continue }
            foreach ($line in (Get-Content -LiteralPath $file.FullName -Encoding UTF8)) {
                $p = $line.Trim()
                if (-not $p) { continue }
                if ($fileHash) { $set[$p] = $true; continue }
                $known = @($entries | Where-Object { $_.package -eq $p -and $_.event -in @('verified', 'confirmed') }).Count -gt 0
                if ($known) { $set[$p] = $true }
                else { Warn ('Журнал без привязки к устройству, пропуск: ' + $p) }
            }
        }
    }

    foreach ($p in ($set.Keys | Sort-Object)) {
        if ($p -notmatch '^[A-Za-z0-9_.]+$') { continue }
        $steps.Add([pscustomobject]@{ Package = $p; Action = 'Restore'; Name = $p; Note = '' })
    }

    if ($All -and -not ($Packages -and $Packages.Count -gt 0)) {
        $revert = @($entries | Where-Object { $_.event -in @('settings', 'appops', 'deviceidle', 'notify') -and $_.before -ne $null })
        [array]::Reverse($revert)
        foreach ($j in $revert) {
            switch ([string]$j.event) {
                'settings' {
                    $steps.Add([pscustomobject]@{
                        Package = ''; Action = 'Setting'; Name = [string]$j.key; Note = ''
                        Key = [string]$j.key; Value = [string]$j.before
                    })
                }
                'appops' {
                    $steps.Add([pscustomobject]@{
                        Package = [string]$j.package; Action = 'AppOps'; Name = [string]$j.package; Note = ''
                        Key = [string]$j.key; Value = [string]$j.before
                    })
                }
                'deviceidle' {
                    $steps.Add([pscustomobject]@{
                        Package = [string]$j.package; Action = 'DeviceIdle'; Name = [string]$j.package; Note = ''
                        Key = $(if ([string]$j.before -eq 'true') { 'add' } else { 'remove' }); Value = ''
                    })
                }
                'notify' { $script:RevertNotifyHints[[string]$j.package] = $true }
            }
        }
    }

    return $steps.ToArray()
}

function Get-SettingsBaseline {
    # Первое значение каждого ключа в журнале — то, что было до вмешательств
    # тулкита. Поэтому точечный откат не зависит от порядка записей.
    $first = [ordered]@{}
    foreach ($j in @(Get-JournalEntries)) {
        $event = [string]$j.event
        if ($event -notin @('settings', 'appops', 'deviceidle')) { continue }
        if ($null -eq $j.before) { continue }
        $id = $event + '|' + [string]$j.key + '|' + [string]$j.package
        if (-not $first.Contains($id)) { $first[$id] = $j }
    }
    return $first
}

function Get-SettingsRevertSteps {
    $steps = New-Object System.Collections.Generic.List[object]
    foreach ($j in @((Get-SettingsBaseline).Values)) {
        switch ([string]$j.event) {
            'settings' {
                $steps.Add([pscustomobject]@{
                    Package = ''; Action = 'Setting'; Name = [string]$j.key; Note = ''
                    Key = [string]$j.key; Value = [string]$j.before
                })
            }
            'appops' {
                if ([string]$j.before -notin @('', 'null')) {
                    $steps.Add([pscustomobject]@{
                        Package = [string]$j.package; Action = 'AppOps'; Name = [string]$j.package; Note = [string]$j.key
                        Key = [string]$j.key; Value = [string]$j.before
                    })
                }
            }
            'deviceidle' {
                $steps.Add([pscustomobject]@{
                    Package = [string]$j.package; Action = 'DeviceIdle'; Name = [string]$j.package; Note = ''
                    Key = $(if ([string]$j.before -eq 'true') { 'add' } else { 'remove' }); Value = ''
                })
            }
        }
    }
    return $steps.ToArray()
}

function Restore-SettingsFromJournal {
    Ensure-Device
    $steps = @(Get-SettingsRevertSteps)
    if ($steps.Count -eq 0) { Warn 'В журнале нет изменённых настроек для этого телефона.'; return }
    Head ('Возврат настроек из журнала: ' + $steps.Count + ' значений')
    foreach ($s in $steps) {
        $label = if ($s.Package) { $s.Package + ' · ' + $s.Key } else { $s.Name }
        Say ('  ' + (Format-Action $s.Action).PadRight(16) + $label + ' -> «' + $s.Value + '»')
    }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason 'restore-settings'
}

function Format-ShSettingValue {
    <#
    .SYNOPSIS
        Экранирует значение для settings put только при наличии спецсимволов shell.
    #>
    param([string]$Value)
    if ($Value -match "[;\s'""&|<>()`$]") {
        return ("'" + $Value.Replace("'", "'\''") + "'")
    }
    return $Value
}

function Set-ToolSetting {
    param(
        [string]$Namespace,
        [string]$Key,
        [string]$Value
    )
    if ($Namespace -notin @('global', 'secure', 'system')) { throw 'Недопустимое пространство настроек.' }
    if ($Key -notmatch '^[A-Za-z0-9_.]+$') { throw 'Недопустимое имя настройки.' }
    $full = $Namespace + ' ' + $Key
    $before = (Invoke-Sh ('settings get ' + $full) -AllowFail).Trim()
    $isDelete = ($Value -eq '' -or $Value -eq 'null')
    if ($isDelete -and ($before -in @('', 'null'))) {
        Write-TweakStatus -Key $full -Status 'noop' -Before $before -After $before
        return $before
    }
    if ($before -eq $Value) {
        Write-TweakStatus -Key $full -Status 'noop' -Before $before -After $before
        return $before
    }
    if ($isDelete) {
        Invoke-Sh ('settings delete ' + $full) -AllowFail | Out-Null
    } else {
        $safeVal = Format-ShSettingValue $Value
        Invoke-Sh ('settings put ' + $full + ' ' + $safeVal) -AllowFail | Out-Null
    }
    $after = (Invoke-Sh ('settings get ' + $full) -AllowFail).Trim()
    $applied = if ($isDelete) { $after -in @('', 'null') } else { $after -eq $Value }
    if ($applied) {
        Write-TweakStatus -Key $full -Status 'applied' -Before $before -After $after
        Write-Journal 'settings' '' 'Setting' 'ok' '' $full $before $after
        return $after
    }
    if ($after -eq $before) {
        Write-TweakStatus -Key $full -Status 'not-exposed' -Before $before -After $after
        Write-Journal 'settings' '' 'Setting' 'not-exposed' 'запись проигнорирована' $full $before $after
        throw ('Настройка ' + $full + ': прошивка проигнорировала запись и оставила «' + $after + '» — ключ отсутствует или защищён.')
    }
    Write-TweakStatus -Key $full -Status 'unknown' -Before $before -After $after
    Write-Journal 'settings' '' 'Setting' 'unknown' 'прошивка приняла другое значение' $full $before $after
    throw ('Настройка ' + $full + ' применена не так, как запрошено: ожидалось «' + $Value + '», прочитано «' + $after + '».')
}

function Set-ToolAppOps {
    param(
        [string]$Package,
        [string]$Op,
        [string]$Mode
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    if ($Op -notmatch '^[A-Z_]+$' -or $Mode -notmatch '^[a-z]+$') { throw 'Недопустимая операция appops.' }
    $before = Get-AppOpsMode -Package $Package -Op $Op
    if ($before -eq $Mode) { return $before }
    Invoke-Sh ('cmd appops set ' + $Package + ' ' + $Op + ' ' + $Mode) -AllowFail | Out-Null
    $after = Get-AppOpsMode -Package $Package -Op $Op
    if ($after -ne $Mode) { throw ('Режим appops не применился: ' + $after) }
    Write-Journal 'appops' $Package 'AppOps' 'ok' '' $Op $before $after
    return $after
}

function Set-ToolDeviceIdle {
    param(
        [string]$Package,
        [switch]$Remove,
        [hashtable]$KnownWhitelist = $null
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    $already = if ($null -ne $KnownWhitelist) {
        $KnownWhitelist.ContainsKey($Package)
    } else {
        @(Get-DeviceIdleWhitelist) -contains $Package
    }
    if (-not $Remove -and $already) { return $true }
    if ($Remove -and -not $already) { return $false }

    $before = if ($already) { 'true' } else { 'false' }
    $sign = if ($Remove) { '-' } else { '+' }
    Invoke-Sh ('cmd deviceidle whitelist ' + $sign + $Package) -AllowFail | Out-Null
    $present = (@(Get-DeviceIdleWhitelist) -contains $Package)
    if (-not $Remove -and -not $present) { throw 'Пакет не попал в белый список.' }
    if ($Remove -and $present) { throw 'Пакет не убран из белого списка.' }
    if ($null -ne $KnownWhitelist) {
        if ($present) { $KnownWhitelist[$Package] = $true } else { $KnownWhitelist.Remove($Package) }
    }
    Write-Journal 'deviceidle' $Package 'DeviceIdle' 'ok' '' '' $before $(if ($present) { 'true' } else { 'false' })
    return $present
}
