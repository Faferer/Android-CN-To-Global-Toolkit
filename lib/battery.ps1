# battery.ps1 - расход и режим «Без ограничений» через экран настроек.

function Open-BatteryScreen {
    param([string]$Package)
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000',
        '-a', 'android.settings.VIEW_ADVANCED_POWER_USAGE_DETAIL', '-d', ('package:' + $Package))
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'Телефон не открыл экран батареи для этого приложения.' }
    Start-Sleep -Milliseconds 500
}

function Get-BatteryRowLabels {
    return (Get-UiLexicon 'battery_row' @(
        'Разрешить использование в фоновом режиме', 'Allow background activity', '允许后台活动',
        'Использование батареи', 'Battery usage', '电池使用情况',
        'Расход заряда', '电池用量'
    ))
}

function Get-UnrestrictedBox {
    param($Xml)
    $node = Find-UiNode -Xml $Xml -Labels (Get-UiLexicon 'unrestricted' @('Без ограничений', 'Unrestricted', '无限制'))
    if (-not $node) { return $null }
    $box = $null
    $p = $node
    for ($i = 0; $i -lt 6 -and $p; $i++) {
        $checks = $p.SelectNodes(".//node[@resource-id='android:id/checkbox']")
        if ($checks.Count -eq 1) { $box = $checks[0]; break }
        if ($checks.Count -gt 1) { break }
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
        $xml = Get-UiXml -Packages @('com.android.settings')
        $bg = Find-UiNode -Xml $xml -Labels $labels -Scroll -Packages @('com.android.settings')
        if (-not $bg) { throw 'Не найден пункт расхода батареи приложения.' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages @('com.android.settings')
        $box = Get-UnrestrictedBox -Xml $xml
        if (-not $box) { throw 'У этой версии нет режима «Без ограничений».' }
        if ([string]$box.GetAttribute('checked') -ne 'true') { Tap-UiNode -Node $box }

        # Повторная проверка.
        Open-BatteryScreen -Package $Package
        $xml = Get-UiXml -Packages @('com.android.settings')
        $bg = Find-UiNode -Xml $xml -Labels $labels -Scroll -Packages @('com.android.settings')
        if (-not $bg) { throw 'Повторная проверка: пункт расхода батареи не найден.' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages @('com.android.settings')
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
