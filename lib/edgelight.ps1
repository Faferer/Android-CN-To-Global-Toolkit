# edgelight.ps1 - «Световой сигнал на кромке» и AOD-уведомления на CN ColorOS.
# Список приложений хранится в Settings.Secure: settings_special_lights (JSON).
# Компонент: com.oplus.notificationmanager (SpecialLightSettingsActivity).

$script:EdgeLightDefaultPackages = @(
    'org.telegram.messenger',
    'com.exteragram.messenger',
    'com.whatsapp',
    'com.whatsapp.w4b',
    'org.thoughtcrime.securesms',
    'com.viber.voip',
    'com.discord',
    'com.facebook.orca',
    'ru.oneme.app',
    'com.max.messenger',
    'com.google.android.apps.messaging',
    'com.microsoft.teams',
    'com.slack',
    'com.instagram.android'
)

function Get-SpecialLightRaw {
    $raw = Invoke-Sh 'settings get secure settings_special_lights' -AllowFail
    $raw = ([string]$raw).Trim()
    if (-not $raw -or $raw -eq 'null') { return '' }
    return $raw
}

function Set-SpecialLightRaw {
    param([string]$Raw)
    $tmp = Join-Path $env:TEMP ('edgelight-' + [guid]::NewGuid().ToString('N') + '.json')
    $sh = $tmp + '.sh'
    try {
        [IO.File]::WriteAllText($tmp, $Raw, (New-Object Text.UTF8Encoding($false)))
        [IO.File]::WriteAllText($sh, "settings put secure settings_special_lights `"`$(cat /data/local/tmp/edgelight.json)`"`n", (New-Object Text.UTF8Encoding($false)))
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $tmp, '/data/local/tmp/edgelight.json') -AllowFail)
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $sh, '/data/local/tmp/edgelight.sh') -AllowFail)
        $out = Invoke-Sh 'sh /data/local/tmp/edgelight.sh' -AllowFail
        if ([string]$out -match 'Bad arguments|Exception|Error') {
            throw ('Не удалось записать settings_special_lights: ' + ([string]$out).Trim())
        }
        try { [void](Invoke-Sh 'rm -f /data/local/tmp/edgelight.json /data/local/tmp/edgelight.sh' -AllowFail) } catch { }
        $check = Get-SpecialLightRaw
        if (-not $check) { throw 'Настройка не сохранилась (пустой ответ settings).' }
        try { $null = $check | ConvertFrom-Json } catch { throw 'Настройка сохранилась, но JSON не читается.' }
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $sh -Force -ErrorAction SilentlyContinue
    }
}

function Set-SpecialLightValue {
    param($Map, [string]$Package, [int]$User, [bool]$Value)
    $key = $Package + ' ' + $User
    $prop = $Map.PSObject.Properties[$key]
    if ($prop) { $prop.Value = $Value }
    else { $Map | Add-Member -NotePropertyName $key -NotePropertyValue $Value }
}

function Invoke-EdgeLightCli {
    param(
        [string]$Action = 'status',
        [string[]]$Packages = @()
    )
    Ensure-Device
    Head 'Световой сигнал на кромке / AOD-уведомления'
    $raw = Get-SpecialLightRaw
    if (-not $raw) {
        Warn 'settings_special_lights не найден. Похоже, это не ColorOS/OPPO.'
        return
    }
    try { $map = $raw | ConvertFrom-Json } catch { Warn 'settings_special_lights не является JSON.'; return }

    $backup = Join-Path $script:DataDir 'edgelight-backup.json'
    $act = $Action.ToLowerInvariant()
    if ($act -eq 'status') {
        $sw1 = ([string](Invoke-Sh 'settings get secure oplus_customize_aod_curved_display_notification_switch' -AllowFail)).Trim()
        $sw2 = ([string](Invoke-Sh 'settings get secure oplus_customize_aod_display_notification_msg_switch' -AllowFail)).Trim()
        $sw3 = ([string](Invoke-Sh 'settings get secure Setting_AodSwitchEnable' -AllowFail)).Trim()
        $sw4 = ([string](Invoke-Sh 'settings get secure aod_curved_notification_switch' -AllowFail)).Trim()
        Say ('  Переключатели: curved=' + $sw1 + ', msg=' + $sw2 + ', AOD=' + $sw3 + ', aod_curved=' + $sw4)
        $trueKeys = @($map.PSObject.Properties | Where-Object { $_.Name -match ' 0$' -and [bool]$_.Value } | ForEach-Object { $_.Name -replace ' 0$', '' })
        Say ('  Включено для пользователя 0: ' + $trueKeys.Count + ' пакетов')
        foreach ($p in $script:EdgeLightDefaultPackages) {
            $prop = $map.PSObject.Properties[($p + ' 0')]
            $v = if ($prop) { [bool]$prop.Value } else { $false }
            Say ('    ' + $(if ($v) { '[x]' } else { '[ ]' }) + ' ' + $p)
        }
        Say ''
        Say '  CN SystemUI рисует кромку только для array/aod_show_packages:'
        Say '    com.tencent.mobileqq, com.tencent.mm, com.android.mms, com.android.contacts'
        Say '  Остальные пакеты в settings_special_lights кромка игнорирует: нужен root/LSPosed или сторонний edge-light.'
        Say '  Откройте: Настройки → Главный экран → Световой сигнал на кромке.'
        Say '  Если приложение не появилось в списке — ColorOS фильтрует по типу уведомления.'
        return
    }

    if ($act -eq 'restartui') {
        [void](Invoke-Sh 'am crash com.android.systemui' -AllowFail)
        Ok 'SystemUI перезапущен. Если кромка не появилась — перезагрузите телефон.'
        return
    }

    if ($act -eq 'backup') {
        [IO.File]::WriteAllText($backup, $raw, (New-Object Text.UTF8Encoding($false)))
        Ok ('Бэкап списка: ' + $backup)
        return
    }

    if ($act -eq 'restore') {
        if (-not (Test-Path -LiteralPath $backup)) { Warn 'Бэкапа нет. Сначала: edgelight -Action backup'; return }
        $restored = [IO.File]::ReadAllText($backup)
        Set-SpecialLightRaw $restored
        Ok 'Список восстановлен из бэкапа.'
        return
    }

    $list = @($Packages | Where-Object { $_ })
    if ($list.Count -eq 0) { $list = @($script:EdgeLightDefaultPackages) }
    $value = $true
    if ($act -eq 'disable') { $value = $false }
    if ($act -notin @('enable', 'add', 'disable')) {
        Warn ('Неизвестное действие: ' + $Action + '. Используйте status, enable, disable, backup, restore, restartui.')
        return
    }

    if (-not (Test-Path -LiteralPath $backup)) {
        [IO.File]::WriteAllText($backup, $raw, (New-Object Text.UTF8Encoding($false)))
        Say ('  Бэкап исходного списка: ' + $backup)
    }
    foreach ($p in $list) {
        Set-SpecialLightValue $map $p 0 $value
        Set-SpecialLightValue $map $p 999 $value
    }
    $new = $map | ConvertTo-Json -Compress -Depth 10
    Set-SpecialLightRaw $new
    if ($value) {
        [void](Invoke-Sh 'settings put system notification_light_pulse 1' -AllowFail)
        foreach ($k in @('oplus_customize_aod_curved_display_notification_switch', 'oplus_customize_aod_display_notification_msg_switch', 'aod_curved_notification_switch')) {
            [void](Invoke-Sh ('settings put secure ' + $k + ' 1') -AllowFail)
            [void](Invoke-Sh ('settings put system ' + $k + ' 1') -AllowFail)
        }
        [void](Invoke-Sh 'settings put secure Setting_AodSwitchEnable 1' -AllowFail)
        [void](Invoke-Sh 'settings put secure Setting_AodEnableNotification 1' -AllowFail)
        foreach ($k in @('support_notification_light_app', 'support_custom_notification_light_app')) {
            [void](Invoke-Sh ('settings put secure ' + $k + ' 1') -AllowFail)
            [void](Invoke-Sh ('settings put system ' + $k + ' 1') -AllowFail)
            [void](Invoke-Sh ('settings put global ' + $k + ' 1') -AllowFail)
        }
        $color = ([string](Invoke-Sh 'settings get secure oplus_customize_comm_incallui_curved_display_notification_color' -AllowFail)).Trim()
        if (-not $color -or $color -eq 'null' -or $color -eq 'none') {
            [void](Invoke-Sh 'settings put secure oplus_customize_comm_incallui_curved_display_notification_color blue' -AllowFail)
        }
        Ok ('Включено для ' + $list.Count + ' пакетов (пользователи 0 и 999).')
        Say '  Переключатели кромки и AOD включены.'
        Warn 'CN SystemUI рисует кромку только для QQ/WeChat/SMS/Контактов. Telegram/exteraGram в settings_special_lights кромка игнорирует — нужен root/LSPosed или сторонний edge-light.'
        Say '  Перезагрузите телефон или выполните: toolkit.cmd edgelight -Action restartui'
        Say '  Проверьте: Настройки → Главный экран → Световой сигнал на кромке.'
    } else {
        Ok ('Выключено для ' + $list.Count + ' пакетов.')
    }
    Say '  Вернуть исходный список: toolkit.cmd edgelight -Action restore'
}
