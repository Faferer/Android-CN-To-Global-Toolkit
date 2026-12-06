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
        'global wifi_scan_always_enabled',
        'global ble_scan_always_enabled'
    )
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

function Get-AppOpsMode {
    param([string]$Package, [string]$Op)
    $out = (Invoke-Sh ('cmd appops get ' + $Package + ' ' + $Op) -AllowFail).Trim()
    if ($out -match ':\s*([A-Za-z_]+)') { return $Matches[1].ToLowerInvariant() }
    return ''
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
    foreach ($key in (Get-ToolSettingKeys)) {
        $parts = $key -split ' '
        $settings[$key] = (Invoke-Sh ('settings get ' + $parts[0] + ' ' + $parts[1]) -AllowFail).Trim()
    }

    $appops = [ordered]@{}
    foreach ($p in ($Packages | Sort-Object -Unique)) {
        if (-not $p -or $p -notmatch '^[A-Za-z0-9_.]+$') { continue }
        foreach ($op in @('RUN_ANY_IN_BACKGROUND', 'WAKE_LOCK')) {
            $mode = Get-AppOpsMode -Package $p -Op $op
            if ($mode) { $appops[$p + '|' + $op] = $mode }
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
    if ($before -eq $Value) { return $before }
    if ($Value -eq '' -or $Value -eq 'null') {
        Invoke-Sh ('settings delete ' + $full) -AllowFail | Out-Null
    } else {
        Invoke-Sh ('settings put ' + $full + ' ' + $Value) -AllowFail | Out-Null
    }
    $after = (Invoke-Sh ('settings get ' + $full) -AllowFail).Trim()
    if ($after -ne $Value) { throw ('Настройка ' + $full + ' не применилась: ' + $after) }
    Write-Journal 'settings' '' 'Setting' 'ok' '' $full $before $after
    return $after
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
        [switch]$Remove
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    $before = $(if (@(Get-DeviceIdleWhitelist) -contains $Package) { 'true' } else { 'false' })
    $sign = if ($Remove) { '-' } else { '+' }
    Invoke-Sh ('cmd deviceidle whitelist ' + $sign + $Package) -AllowFail | Out-Null
    $present = (@(Get-DeviceIdleWhitelist) -contains $Package)
    if (-not $Remove -and -not $present) { throw 'Пакет не попал в белый список.' }
    if ($Remove -and $present) { throw 'Пакет не убран из белого списка.' }
    Write-Journal 'deviceidle' $Package 'DeviceIdle' 'ok' '' '' $before $(if ($present) { 'true' } else { 'false' })
    return $present
}
