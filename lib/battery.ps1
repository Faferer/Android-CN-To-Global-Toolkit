# battery.ps1 - расход и режим «Без ограничений» через экран настроек.

$script:BatteryUiPackages = @('com.android.settings', 'com.iqoo.powersaving', 'com.vivo.fuelsummary', 'com.iqoo.secure')

function Open-BatteryScreen {
    param([string]$Package)
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000',
        '-a', 'android.settings.VIEW_ADVANCED_POWER_USAGE_DETAIL', '-d', ('package:' + $Package))
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'Телефон не открыл экран батареи для этого приложения.' }
    Start-Sleep -Milliseconds 650
}

function Get-BatteryRowLabels {
    return (Get-UiLexicon 'battery_row' @(
        'Разрешить использование в фоновом режиме', 'Allow background usage', 'Allow background activity', '允许后台使用', '允许后台活动',
        'Использование батареи', 'Battery usage', '电池使用情况',
        'Расход заряда', '电池用量'
    ))
}

function Get-UnrestrictedBox {
    param($Xml)
    $node = Find-UiNode -Xml $Xml -Labels (Get-UiLexicon 'unrestricted' @(
        'Без ограничений', 'Unrestricted', '无限制',
        'Высокое фоновое энергопотребление', 'Разрешить высокое фоновое энергопотребление', 'High background power usage', '允许高后台耗电'
    ))
    if (-not $node) { return $null }
    $box = $null
    $p = $node
    for ($i = 0; $i -lt 6 -and $p; $i++) {
        $checks = $p.SelectNodes(".//node[@resource-id='android:id/checkbox']")
        if ($checks.Count -eq 1) { $box = $checks[0]; break }
        if ($checks.Count -gt 1) { break }
        $leafChecks = $p.SelectNodes(".//node[@checkable='true' and not(.//node)]")
        if ($leafChecks.Count -eq 1) { $box = $leafChecks[0]; break }
        if ($leafChecks.Count -gt 1) { break }
        $p = $p.ParentNode
    }
    return $box
}

function Set-AppUnrestricted {
    param(
        [string]$Package,
        [switch]$NoSnapshot
    )
    Ensure-Device
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Батарея: ' + $Package) 'info'
    $screenOpened = $false
    try {
        Open-BatteryScreen -Package $Package
        $screenOpened = $true
        $labels = Get-BatteryRowLabels
        try {
            $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
        } catch {
            Open-BatteryScreen -Package $Package
            $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 450
        }
        $bg = Find-UiNode -Xml $xml -Labels $labels -Scroll -Packages $script:BatteryUiPackages
        if (-not $bg) { throw 'Не найден пункт расхода батареи приложения.' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
        $masterRow = Find-UiNode -Xml $xml -Labels $labels
        if ($masterRow) {
            $masterSw = Get-NodeSwitch -Node $masterRow
            if ($masterSw -and [string]$masterSw.GetAttribute('checked') -ne 'true') {
                Tap-UiNode -Node $masterSw
                Start-Sleep -Milliseconds 350
                $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
            }
        }
        $box = Get-UnrestrictedBox -Xml $xml
        if (-not $box) { throw 'У этой версии нет режима «Без ограничений».' }
        if ([string]$box.GetAttribute('checked') -ne 'true') { Tap-UiNode -Node $box }

        # Повторная проверка.
        Open-BatteryScreen -Package $Package
        $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
        $bg = Find-UiNode -Xml $xml -Labels $labels -Scroll -Packages $script:BatteryUiPackages
        if (-not $bg) { throw 'Повторная проверка: пункт расхода батареи не найден.' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
        $box = Get-UnrestrictedBox -Xml $xml
        if (-not $box -or [string]$box.GetAttribute('checked') -ne 'true') { throw 'Режим «Без ограничений» не подтвердился.' }
        Ok ('Разрешена работа без ограничений: ' + $Package)
    } catch {
        $err = $_.Exception.Message
        Warn ('  экран не подтвердил режим: ' + $err)
        if (-not $screenOpened) {
            throw 'Экран батареи не открылся. Разблокируйте телефон и повторите.'
        }
        Write-Ui '  пробую запасной вариант: appops + белый список' 'warn'
        $snap = $null
        if (-not $NoSnapshot) {
            try { $snap = New-RestorePoint -Reason 'battery' -Packages @($Package) } catch { }
        }
        try {
            [void](Set-ToolAppOps -Package $Package -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
            try { [void](Set-ToolAppOps -Package $Package -Op 'RUN_IN_BACKGROUND' -Mode 'allow') } catch {
                Invoke-Sh ('cmd appops set ' + $Package + ' RUN_IN_BACKGROUND allow') -AllowFail | Out-Null
            }
            [void](Set-ToolAppOps -Package $Package -Op 'WAKE_LOCK' -Mode 'allow')
            [void](Set-ToolDeviceIdle -Package $Package)
            Invoke-Sh ('am set-standby-bucket ' + $Package + ' active') -AllowFail | Out-Null
            Warn ('  запасной вариант применён для ' + $Package + '; проверьте вручную в Настройки -> Батарея.')
            if ($snap) { Say ('  Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
            Ok ('Применён запасной вариант: ' + $Package)
            return
        } catch {
            Bad ('  запасной вариант не сработал: ' + (Format-AdbError $_.Exception.Message))
            throw
        }
    } finally {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
        Start-Sleep -Milliseconds 400
    }
}

function Get-BatteryStateMap {
    Ensure-Device
    $idleAll = @{}
    $idleUser = @{}
    $idleSystem = @{}
    $idleOut = Invoke-Sh 'cmd deviceidle whitelist' -AllowFail
    foreach ($line in ($idleOut -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        if ($t -match '^user,([^,]+),') {
            $pkg = $Matches[1]
            $idleAll[$pkg] = $true
            $idleUser[$pkg] = $true
            continue
        }
        if ($t -match '^system,([^,]+),') {
            $pkg = $Matches[1]
            $idleAll[$pkg] = $true
            $idleSystem[$pkg] = $true
            continue
        }
        if ($t -match '^[A-Za-z0-9_.]+$') {
            $idleAll[$t] = $true
            $idleUser[$t] = $true
        }
    }

    $restrictedOps = @{}
    $appOpsSupported = $true
    $opsCmd = "echo '@@RA_IG@@'; cmd appops query-op --user 0 RUN_ANY_IN_BACKGROUND ignore 2>/dev/null; " +
              "echo '@@RA_DN@@'; cmd appops query-op --user 0 RUN_ANY_IN_BACKGROUND deny 2>/dev/null; " +
              "echo '@@RB_IG@@'; cmd appops query-op --user 0 RUN_IN_BACKGROUND ignore 2>/dev/null; " +
              "echo '@@RB_DN@@'; cmd appops query-op --user 0 RUN_IN_BACKGROUND deny 2>/dev/null"
    $opsOut = Invoke-Sh $opsCmd -AllowFail
    $curMode = ''
    foreach ($line in ($opsOut -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        if ($t -eq '@@RA_IG@@' -or $t -eq '@@RB_IG@@') { $curMode = 'ignore'; continue }
        if ($t -eq '@@RA_DN@@' -or $t -eq '@@RB_DN@@') { $curMode = 'deny'; continue }
        if ($t -match 'Unknown command|Exception') { $appOpsSupported = $false; continue }
        if ($curMode -and (Test-PackageName $t)) { $restrictedOps[$t] = $curMode }
    }

    $buckets = @{}
    $bOut = Invoke-Sh 'am get-standby-bucket' -AllowFail
    foreach ($line in ($bOut -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^([A-Za-z0-9_.]+)[\s:]+(\d+)\s*$') {
            $buckets[$Matches[1]] = [int]$Matches[2]
        }
    }

    return [pscustomobject]@{
        IdleAll              = $idleAll
        IdleUser             = $idleUser
        IdleSystem           = $idleSystem
        RestrictedOps        = $restrictedOps
        StandbyBuckets       = $buckets
        AppOpsQuerySupported = $appOpsSupported
    }
}

function Get-AppBatteryStatus {
    param(
        [string]$Package,
        $BatteryState
    )
    if (-not $BatteryState -or -not $Package) {
        return [pscustomobject]@{ Status = 'optimized'; LabelRu = 'Оптимизировано'; Source = 'default' }
    }
    if ($BatteryState.RestrictedOps -and $BatteryState.RestrictedOps.ContainsKey($Package)) {
        return [pscustomobject]@{ Status = 'restricted'; LabelRu = 'Ограничен'; Source = 'appops' }
    }
    if ($BatteryState.StandbyBuckets -and $BatteryState.StandbyBuckets.ContainsKey($Package) -and
        $BatteryState.StandbyBuckets[$Package] -eq 45 -and
        (-not $BatteryState.IdleAll -or -not $BatteryState.IdleAll.ContainsKey($Package))) {
        return [pscustomobject]@{ Status = 'restricted'; LabelRu = 'Ограничен'; Source = 'bucket' }
    }
    if ($BatteryState.IdleAll -and $BatteryState.IdleAll.ContainsKey($Package)) {
        $src = if ($BatteryState.IdleSystem -and $BatteryState.IdleSystem.ContainsKey($Package)) { 'system-idle' } else { 'user-idle' }
        return [pscustomobject]@{ Status = 'allowed'; LabelRu = 'Без ограничений'; Source = $src }
    }
    if ($BatteryState.StandbyBuckets -and $BatteryState.StandbyBuckets.ContainsKey($Package) -and $BatteryState.StandbyBuckets[$Package] -eq 5) {
        return [pscustomobject]@{ Status = 'allowed'; LabelRu = 'Без ограничений'; Source = 'bucket-exempt' }
    }
    return [pscustomobject]@{ Status = 'optimized'; LabelRu = 'Оптимизировано'; Source = 'default' }
}

function Show-BatteryReport {
    Ensure-Device
    $rows = Get-BatteryUsage
    if (-not $rows -or $rows.Count -eq 0) {
        Warn 'Нет данных. Телефон должен поработать от батареи после зарядки.'
        return
    }
    Head 'Расход с последней зарядки'
    if ($script:LastBatterySummary -and ($script:LastBatterySummary.OnBatteryMs -gt 0 -or $script:LastBatterySummary.ScreenOnMs -gt 0)) {
        $parts = New-Object System.Collections.Generic.List[string]
        if ($script:LastBatterySummary.OnBatteryMs -gt 0) { $parts.Add((T 'на батарее: ') + (Format-BatteryDuration $script:LastBatterySummary.OnBatteryMs)) }
        if ($script:LastBatterySummary.ScreenOnMs -gt 0) { $parts.Add((T 'экран (SoT): ') + (Format-BatteryDuration $script:LastBatterySummary.ScreenOnMs)) }
        Say ('  ' + ($parts -join ' · '))
    }
    foreach ($r in ($rows | Select-Object -First 20)) {
        $uTxt = Format-BatteryUsageCell $r
        $uCol = if ($uTxt -and $uTxt -ne '—') { $uTxt.PadRight(18) } else { ''.PadRight(18) }
        Say (('  {0,8:N1} mAh  {1} {2}' -f $r.Mah, $uCol, $r.Package))
    }
}

function Set-AppRestricted {
    param(
        [string]$Package,
        [switch]$NoSnapshot
    )
    Ensure-Device
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    $scanRow = if ($script:ScanRows) { $script:ScanRows[$Package] } else { $null }
    if ((Get-Command -Name 'Test-IsBatteryProtectedPackage' -ErrorAction SilentlyContinue) -and (Test-IsBatteryProtectedPackage -Package $Package -Row $scanRow)) {
        Warn ('Защищённый системный/GMS пакет, ограничение фона пропущено: ' + $Package)
        return
    }
    $snap = $null
    if (-not $NoSnapshot) {
        try { $snap = New-RestorePoint -Reason 'battery-restrict' -Packages @($Package) } catch { }
    }
    try {
        [void](Set-ToolAppOps -Package $Package -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'ignore')
    } catch {
        if ($scanRow -and $scanRow.System) {
            Warn ('Системный пакет — прошивка управляет фоном сама и без root не ограничивается: ' + $Package)
            return
        }
        throw
    }
    Invoke-Sh ('cmd appops set ' + $Package + ' RUN_IN_BACKGROUND ignore') -AllowFail | Out-Null
    if (@(Get-DeviceIdleWhitelist) -contains $Package) {
        [void](Set-ToolDeviceIdle -Package $Package -Remove)
    }
    Invoke-Sh ('am set-standby-bucket ' + $Package + ' restricted') -AllowFail | Out-Null
    Ok ('Фон ограничен: ' + $Package)
    if ($snap) { Say ('  Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Stop-AppProcess {
    param([string]$Package)
    Ensure-Device
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Invoke-Sh ('am force-stop ' + $Package) -AllowFail | Out-Null
    Ok ('Остановлено: ' + $Package)
}
