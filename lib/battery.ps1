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
    param([string]$Package)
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
        try { $snap = New-RestorePoint -Reason 'battery' -Packages @($Package) } catch { }
        try {
            [void](Set-ToolAppOps -Package $Package -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
            try { [void](Set-ToolAppOps -Package $Package -Op 'RUN_IN_BACKGROUND' -Mode 'allow') } catch {
                Invoke-Sh ('cmd appops set ' + $Package + ' RUN_IN_BACKGROUND allow') -AllowFail | Out-Null
            }
            [void](Set-ToolAppOps -Package $Package -Op 'WAKE_LOCK' -Mode 'allow')
            [void](Set-ToolDeviceIdle -Package $Package)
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

function Show-BatteryReport {
    Ensure-Device
    $rows = Get-BatteryUsage
    if (-not $rows -or $rows.Count -eq 0) {
        Warn 'Нет данных. Телефон должен поработать от батареи после зарядки.'
        return
    }
    Head 'Расход с последней зарядки'
    foreach ($r in ($rows | Select-Object -First 20)) {
        Say (('  {0,8:N1} mAh  {1}' -f $r.Mah, $r.Package))
    }
}

function Set-AppRestricted {
    param([string]$Package)
    Ensure-Device
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'battery-restrict' -Packages @($Package) } catch { }
    [void](Set-ToolAppOps -Package $Package -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'ignore')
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
