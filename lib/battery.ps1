# battery.ps1 - расход и режим «Без ограничений» через экран ColorOS.

function Open-BatteryScreen {
    param([string]$Package)
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000',
        '-a', 'android.settings.VIEW_ADVANCED_POWER_USAGE_DETAIL', '-d', ('package:' + $Package))
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'ColorOS не открыла экран батареи для этого приложения.' }
    Start-Sleep -Milliseconds 500
}

function Set-AppUnrestricted {
    param([string]$Package)
    Ensure-Device
    Write-Ui ('Батарея: ' + $Package) 'info'
    try {
        Open-BatteryScreen -Package $Package
        $xml = Get-UiXml -Packages @('com.android.settings')
        $bg = Find-UiNode -Xml $xml -Labels @('Разрешить использование в фоновом режиме', 'Allow background activity', '允许后台活动') -Scroll -Packages @('com.android.settings')
        if (-not $bg) { throw 'Не найден пункт «Разрешить использование в фоновом режиме».' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages @('com.android.settings')
        $unrestricted = Find-UiNode -Xml $xml -Labels @('Без ограничений', 'Unrestricted', '无限制')
        if (-not $unrestricted) { throw 'У этой версии нет режима «Без ограничений».' }
        $box = $null
        $p = $unrestricted
        for ($i = 0; $i -lt 6 -and $p; $i++) {
            $checks = $p.SelectNodes(".//node[@resource-id='android:id/checkbox']")
            if ($checks.Count -eq 1) { $box = $checks[0]; break }
            if ($checks.Count -gt 1) { break }
            $p = $p.ParentNode
        }
        if (-not $box) { throw 'Не найден переключатель режима «Без ограничений».' }
        if ([string]$box.GetAttribute('checked') -ne 'true') { Tap-UiNode -Node $box }

        # Повторная проверка.
        Open-BatteryScreen -Package $Package
        $xml = Get-UiXml -Packages @('com.android.settings')
        $bg = Find-UiNode -Xml $xml -Labels @('Разрешить использование в фоновом режиме', 'Allow background activity', '允许后台活动') -Scroll -Packages @('com.android.settings')
        if (-not $bg) { throw 'Повторная проверка: пункт фоновой работы не найден.' }
        Tap-UiNode -Node $bg
        $xml = Get-UiXml -Packages @('com.android.settings')
        $unrestricted = Find-UiNode -Xml $xml -Labels @('Без ограничений', 'Unrestricted', '无限制')
        if (-not $unrestricted) { throw 'Повторная проверка: режим не найден.' }
        $box = $null
        $p = $unrestricted
        for ($i = 0; $i -lt 6 -and $p; $i++) {
            $checks = $p.SelectNodes(".//node[@resource-id='android:id/checkbox']")
            if ($checks.Count -eq 1) { $box = $checks[0]; break }
            if ($checks.Count -gt 1) { break }
            $p = $p.ParentNode
        }
        if (-not $box -or [string]$box.GetAttribute('checked') -ne 'true') { throw 'Режим «Без ограничений» не подтвердился.' }
        Invoke-Sh 'input keyevent 3' | Out-Null
        Ok ('Разрешена работа без ограничений: ' + $Package)
    } catch {
        $err = $_.Exception.Message
        Warn ('  экран ColorOS не подтвердил режим: ' + $err)
        Write-Ui '  пробую запасной вариант: appops + whitelist' 'warn'
        Invoke-Sh ('cmd appops set ' + $Package + ' RUN_ANY_IN_BACKGROUND allow') -AllowFail | Out-Null
        Invoke-Sh ('cmd deviceidle whitelist +' + $Package) -AllowFail | Out-Null
        Warn ('  запасной вариант применён для ' + $Package + '; проверьте вручную в Настройки -> Батарея.')
        throw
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
