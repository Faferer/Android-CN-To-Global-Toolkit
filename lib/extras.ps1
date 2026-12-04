# extras.ps1 - диагностика, Google, APK, часы, поиск, кнопка, root, ROM, отчёт.

function Invoke-Check {
    Initialize-Adb
    $device = Select-Device -Serial $script:OptSerial
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')

    Head 'Устройство'
    Say ('  Модель:          ' + $props['ro.product.model'] + '  (' + $props['ro.product.device'] + ')')
    Say ('  Сборка:          ' + $props['ro.build.display.id'])
    Say ('  ColorOS:         ' + $props['ro.build.version.oplusrom'] + '  ' + $props['ro.build.version.opporom'])
    Say ('  Android:         ' + $props['ro.build.version.release'] + '  (SDK ' + $props['ro.build.version.sdk'] + ')')
    Say ('  Патч:            ' + $props['ro.build.version.security_patch'])
    Say ('  Ядро:            ' + (Invoke-Sh 'uname -r').Trim())
    Say ('  Слот:            ' + $props['ro.boot.slot_suffix'])
    Say ('  Загрузчик:       verifiedbootstate=' + $props['ro.boot.verifiedbootstate'] + '  flash.locked=' + $props['ro.boot.flash.locked'])
    Say ('  ADB:             ' + ((Invoke-Adb @('version')) -split "`r?`n")[0])
    Say ('  Семейство:       ' + $profile.Family)
    Say ('  Поддержка:       ' + $profile.LevelLabel + ' — ' + $profile.Detail)

    Head 'Права'
    $su = (Invoke-Sh 'command -v su || which su || echo none').Trim()
    if ($su -match 'none|^$') { Warn 'su не найден — root сейчас нет (это нормально)' } else { Ok ('su: ' + $su) }
    $shz = Invoke-Sh 'pm list packages moe.shizuku' -AllowFail
    if ($shz -match 'shizuku') { Ok 'Shizuku установлен' } else { Say '  Shizuku не установлен' }

    Head 'Сервисы Google'
    foreach ($g in @('com.google.android.gms', 'com.google.android.gsf', 'com.android.vending', 'com.google.android.googlequicksearchbox')) {
        if ($disabled.ContainsKey($g)) { Warn ($g + ' — ОТКЛЮЧЁН') }
        elseif ($installed.ContainsKey($g)) { Ok ($g + ' — есть') }
        else { Bad ($g + ' — НЕТ') }
    }

    Head 'Пакеты'
    Say ('  В профиле владельца: ' + $installed.Count)
    Say ('  Отключено:           ' + $disabled.Count)
    Say ('  Модель:              ' + $device.Model)
}

function Invoke-PlanCli {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force
    )
    Invoke-Scan | Out-Null
    $steps = @(Get-PlanSteps -Tiers $Tiers -Recommend:$Recommend -All:$All -Packages $Packages -Freeze:$Freeze -Force:$Force)
    if ($steps.Count -eq 0) { Warn 'По этим условиям нечего делать.'; return }
    Head ('План: ' + $steps.Count + ' действий')
    foreach ($s in $steps) {
        Say (('  ' + (Format-Action $s.Action)).PadRight(20) + $s.Package.PadRight(44) + $s.Name)
    }
    Say ''
    Say 'Выполнить: .\op16.ps1 debloat -Apply'
}

function Invoke-DebloatCli {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force,
        [switch]$Apply,
        [switch]$Yes,
        [switch]$Fallback
    )
    Invoke-Scan | Out-Null
    $steps = @(Get-PlanSteps -Tiers $Tiers -Recommend:$Recommend -All:$All -Packages $Packages -Freeze:$Freeze -Force:$Force)
    Invoke-DebloatPlan -Steps $steps -Apply:$Apply -Yes:$Yes -Fallback:$Fallback
}

function Invoke-NotifyCli {
    param(
        [string[]]$Packages,
        [switch]$All3rd,
        [switch]$Mute,
        [switch]$GrantOnly
    )
    $rows = Invoke-Scan
    $targets = New-Object System.Collections.Generic.List[string]
    if ($Packages -and $Packages.Count -gt 0) {
        foreach ($p in $Packages) { $targets.Add($p) }
    } elseif ($All3rd) {
        foreach ($p in (Get-PackageSet @('-3')).Keys) { $targets.Add($p) }
    } else {
        foreach ($p in $script:ImportantPackages) {
            if ($rows[$p] -and $rows[$p].Installed -and -not $rows[$p].Disabled) { $targets.Add($p) }
        }
    }
    if ($targets.Count -eq 0) { Warn 'Нет подходящих приложений.'; return }
    Head ('Уведомления: ' + $targets.Count + ' приложений')
    $failed = 0
    foreach ($p in ($targets | Sort-Object -Unique)) {
        try {
            if ($Mute) { Mute-AppNotifications -Package $p }
            elseif ($GrantOnly) {
                Set-NotificationScreen -Package $p
                $perm = Get-NotificationPermissions
                if ($perm[$p] -ne $true) { throw 'Разрешение не подтвердилось.' }
                Invoke-Sh 'input keyevent 3' | Out-Null
                Ok ('Разрешение выдано: ' + $p)
            } else { Enable-AppNotifications -Package $p }
        } catch {
            $failed++
            Bad ($p + ' — ' + $_.Exception.Message)
        }
    }
    Say ''
    if ($failed -eq 0) { Ok 'Готово.' } else { Warn ('Не удалось: ' + $failed + '. Смотрите журнал.') }
}

function Invoke-BatteryCli {
    param(
        [string[]]$Packages,
        [switch]$Apply
    )
    if (-not $Apply) { Show-BatteryReport; return }
    if (-not $Packages -or $Packages.Count -eq 0) {
        Warn 'Укажите пакеты: .\op16.ps1 battery -Apply -Package com.example.app'
        Show-BatteryReport
        return
    }
    Head ('Батарея: ' + $Packages.Count + ' приложений')
    $failed = 0
    foreach ($p in ($Packages | Sort-Object -Unique)) {
        try { Set-AppUnrestricted -Package $p } catch { $failed++; Bad ($p + ' — ' + $_.Exception.Message) }
    }
    if ($failed -eq 0) { Ok 'Готово.' } else { Warn ('Не удалось: ' + $failed) }
}

function Enable-Gms {
    Ensure-Device
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Сервисы Google'
    foreach ($g in @('com.google.android.gms', 'com.google.android.gsf')) {
        if ($disabled.ContainsKey($g)) { Ok ($g + ' -> ' + (Invoke-Sh ('pm enable ' + $g)).Trim()) }
        elseif ($installed.ContainsKey($g)) { Ok ($g + ' уже включён') }
        else { Bad ($g + ' отсутствует в системе') }
    }
    if (-not $installed.ContainsKey('com.android.vending')) {
        Warn 'Play Store не установлен'
        Say '  Поставьте APK: .\op16.ps1 install  (файлы в apks\)'
    } else {
        Ok 'Play Store установлен'
    }
    Say ''
    Say '  Дальше на телефоне:'
    Say '   1. Настройки -> поиск «Google» -> «Базовые сервисы Google» -> включить.'
    Say '   2. Открыть Play Store и войти в аккаунт.'
    Say '   3. Play Store -> аватар -> Настройки -> «Сертификация Play Защиты».'
}

function Install-Apks {
    Ensure-Device
    $single = @(Get-ChildItem -LiteralPath $script:ApkDir -Filter '*.apk' -File -ErrorAction SilentlyContinue)
    $dirs = @(Get-ChildItem -LiteralPath $script:ApkDir -Directory -ErrorAction SilentlyContinue)
    if ($single.Count -eq 0 -and $dirs.Count -eq 0) { Warn ('В папке ' + $script:ApkDir + ' нет APK.'); return }
    Head 'Установка APK'
    foreach ($a in $single) {
        $out = Invoke-Adb -Arguments @('install', '-r', '-d', $a.FullName) -AllowFail
        if ($out -match 'Success') { Ok $a.Name } else { Warn ($a.Name + ' -> ' + $out) }
    }
    foreach ($d in $dirs) {
        $parts = @(Get-ChildItem -LiteralPath $d.FullName -Filter '*.apk' -File -ErrorAction SilentlyContinue)
        if ($parts.Count -eq 0) { continue }
        $cmdArgs = @('install-multiple', '-r')
        foreach ($p in $parts) { $cmdArgs += $p.FullName }
        $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
        if ($out -match 'Success') { Ok ($d.Name + ' (split, ' + $parts.Count + ' файлов)') } else { Warn ($d.Name + ' -> ' + $out) }
    }
}

function Show-WearInfo {
    Ensure-Device
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Часы'
    $huawei = @('com.huawei.health', 'com.huawei.hwid')
    $wearOs = @('com.google.android.apps.wearables.maestro.companion', 'com.google.android.wearable.app')
    $oppo = @('com.heytap.health', 'com.oplus.health')
    $present = @()
    foreach ($p in ($huawei + $wearOs + $oppo)) {
        if ($installed.ContainsKey($p)) { Ok ($p + ' установлен'); $present += $p }
    }
    if ($present.Count -eq 0) { Warn 'Huawei Health, Wear OS и OHealth не найдены.' }

    foreach ($p in $present) {
        Invoke-Sh ('cmd deviceidle whitelist +' + $p) -AllowFail | Out-Null
        Invoke-Sh ('cmd appops set ' + $p + ' RUN_ANY_IN_BACKGROUND allow') -AllowFail | Out-Null
        Invoke-Sh ('cmd appops set ' + $p + ' WAKE_LOCK allow') -AllowFail | Out-Null
    }

    if ($present | Where-Object { $_ -like 'com.huawei.*' }) {
        Say ''
        Say '  Huawei (GT 5 и другие):'
        Say '   - Нужны Huawei Health + HMS Core (com.huawei.hwid).'
        Say '   - Настройки -> Уведомления -> Доступ к уведомлениям -> Huawei Health вкл.'
        Say '   - Huawei Health -> Батарея -> «Без ограничений» + автозапуск.'
        Say '   - Разрешения: «Устройства поблизости», «Местоположение — всегда», Bluetooth.'
        Say '   - HMS Core тоже не ограничивать по батарее.'
    }
    if ($present | Where-Object { $_ -like 'com.google.android*' }) {
        if ($disabled.ContainsKey('com.google.android.gms')) { Bad 'GMS отключён — Wear OS не будет работать' }
        else { Ok 'GMS активен' }
        Say ''
        Say '  Wear OS: нужны GMS, «Устройства поблизости» и отключённая экономия батареи.'
    }
    if ($present | Where-Object { $_ -like 'com.heytap.health' -or $_ -like 'com.oplus.health' }) {
        Say ''
        Say '  Часы OPPO/OnePlus: привязка штатная, нужен автозапуск и «Без ограничений».'
    }
}

function Show-CircleInfo {
    Ensure-Device
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Circle to Search'
    $ga = 'com.google.android.googlequicksearchbox'
    if (-not $installed.ContainsKey($ga)) { Bad 'Приложение Google не установлено' }
    elseif ($disabled.ContainsKey($ga)) { Warn 'Приложение Google отключено — включите: pm enable ' + $ga }
    else { Ok 'Приложение Google установлено' }
    if ($disabled.ContainsKey('com.google.android.gms')) { Bad 'GMS отключён — сначала .\op16.ps1 gms' }
    else { Ok 'GMS активен' }

    Say ''
    Say '  Шаги на телефоне:'
    Say '   1. Настройки -> Приложения -> Приложения по умолчанию ->'
    Say '      «Помощник и голосовой ввод» -> Google.'
    Say '   2. Приложение Google -> аватар -> Настройки -> «Ассистент» -> включить.'
    Say '   3. Проверка: удержание кнопки «Домой» или полосы жестов.'
    Say ''
    Warn 'На CN-прошивке жест часто занят Breeno Touch.'
    Say '  Если открывается Breeno: отключите Breeno Touch в спец. возможностях'
    Say '  или верните навигацию кнопками.'
    Invoke-Sh 'am start -a android.settings.VOICE_INPUT_SETTINGS' -AllowFail | Out-Null
    Ok 'Открыл настройки помощника на телефоне.'
}

function Enable-Search {
    Ensure-Device
    Head 'Поиск по точкам'
    $old = (Invoke-Sh 'settings get global supportIndicatorEntryMenu').Trim()
    try {
        if ($old -ne '1') {
            Invoke-Sh 'settings put global supportIndicatorEntryMenu 1' | Out-Null
            Invoke-Sh 'am force-stop com.android.launcher' -AllowFail | Out-Null
        }
        Invoke-Sh 'input keyevent 3' | Out-Null
        Start-Sleep -Milliseconds 500
        $xml = Get-UiXml
        $node = $xml.SelectSingleNode("//node[contains(@resource-id,'page_indicator')]")
        if (-not $node) { throw 'Не найден индикатор страниц рабочего стола.' }
        Tap-UiNode -Node $node
        Start-Sleep -Milliseconds 500
        $xml2 = Get-UiXml
        $ok = $xml2.SelectSingleNode("//node[@package='com.heytap.quicksearchbox' or @package='com.oppo.quicksearchbox']")
        Invoke-Sh 'input keyevent 3' | Out-Null
        if (-not $ok) { throw 'Нажатие на точки не открыло поиск.' }
        Ok 'Поиск открывается нажатием на точки.'
    } catch {
        if ($old -ne '1') {
            if ($old -eq 'null' -or -not $old) { Invoke-Sh 'settings delete global supportIndicatorEntryMenu' -AllowFail | Out-Null }
            else { Invoke-Sh ('settings put global supportIndicatorEntryMenu ' + $old) -AllowFail | Out-Null }
        }
        throw
    }
}

function Disable-PowerAssistant {
    Ensure-Device
    Head 'Кнопка питания'
    $flag = (Invoke-Sh 'settings get secure speech_assist_power_wakeup').Trim()
    if ($flag -notin @('0', '1')) { throw 'Эта сборка не подтверждает привязку кнопки питания к Breeno.' }
    $feature = Get-OplusFeatureXml
    if ($feature -notmatch 'name="oplus\.software\.speech_assist_for_breeno"') { throw 'В feature-XML нет привязки Breeno к кнопке питания.' }
    if ($flag -ne '0') { Invoke-Sh 'settings put secure speech_assist_power_wakeup 0' | Out-Null }
    $now = (Invoke-Sh 'settings get secure speech_assist_power_wakeup').Trim()
    if ($now -ne '0') { throw 'Выключение вызова Breeno не подтвердилось.' }
    Ok 'Долгое удержание кнопки питания больше не вызывает Breeno.'
}

function Show-RootInfo {
    Ensure-Device
    $kernel = (Invoke-Sh 'uname -r').Trim()
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    Head 'Временный root'
    Say ('  Ядро:   ' + $kernel)
    Say ('  Сборка: ' + $props['ro.build.display.id'])
    Say ('  Модель: ' + (Format-DeviceProfile $profile))
    if (-not $profile.IsTested) {
        Warn '  Инструменты временного root описаны только для OnePlus 16 (PYB110).'
        Warn '  Для другой модели совместимость не проверялась — не применяйте чужой эксплойт.'
        return
    }
    $expected = '6.18.21-android17-5-gf957accaf563-ab15926176-4k'
    if ($kernel -eq $expected) { Ok 'Ядро совпадает с поддерживаемым CVE-2026-98260' }
    else { Warn ('Ядро не совпадает с проверенным: ' + $expected) }
    $su = (Invoke-Sh 'command -v su || echo none').Trim()
    if ($su -notmatch 'none') { Ok ('su уже доступен: ' + $su) }
    Say ''
    Say '  Вариант A (без ПК): https://github.com/xingranya/OnePlus16-Jailbreak'
    Say '  Вариант B (ПК):     https://github.com/AzirX1337/CVE-2026-98260-OnePlus16-PYB110-Jailbreak'
    Say ''
    Warn 'Root временный: пропадает после перезагрузки.'
    Warn 'Банковские приложения и Play Integrity могут отказать.'
}

function Show-UnlockInfo {
    Head 'Разблокировка загрузчика'
    $profile = $null
    if ($script:Serial) { try { $profile = Get-DeviceProfile } catch { } }
    if ($profile -and -not $profile.IsTested) {
        Warn ('  Инструкция ниже написана для OnePlus 16 (PYB110). Для ' + (Format-DeviceProfile $profile) + ' условия и Deep Testing могут отличаться.')
        Say ''
    }
    $file = Join-Path $script:Root 'docs\unlock.md'
    if (Test-Path -LiteralPath $file) {
        Get-Content -LiteralPath $file -Encoding UTF8 | ForEach-Object { Say $_ }
    } else {
        Say '  Нужен аккаунт OnePlus старше 60 дней, китайская модель и Deep Testing.'
    }
}

function Invoke-RomWatch {
    param([string[]]$Arguments)
    $scriptFile = Join-Path $script:Root 'romwatch.ps1'
    if (-not (Test-Path -LiteralPath $scriptFile)) { throw 'romwatch.ps1 не найден.' }
    if ($script:GuiActive) {
        $tmp = [IO.Path]::GetTempFileName()
        $err = $tmp + '.err'
        $argLine = '-NoProfile -ExecutionPolicy Bypass -File "' + $scriptFile + '"'
        if ($Arguments -and $Arguments.Count -gt 0) {
            $argLine += ' ' + (($Arguments | ForEach-Object { ConvertTo-WinArg ([string]$_) }) -join ' ')
        }
        $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $argLine -NoNewWindow -Wait -PassThru -RedirectStandardOutput $tmp -RedirectStandardError $err
        $out = ''
        if (Test-Path -LiteralPath $tmp) { $out = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $err) {
            $e = Get-Content -LiteralPath $err -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($e) { $out += "`r`n" + $e }
        }
        Remove-Item -LiteralPath $tmp, $err -ErrorAction SilentlyContinue
        if ($out) { $out -split "`n" | ForEach-Object { if ($_.Trim()) { Write-Ui $_.TrimEnd() 'info' } } }
        if ($p.ExitCode -ne 0) { throw ('romwatch завершился с кодом ' + $p.ExitCode) }
    } else {
        & $scriptFile @Arguments
    }
}

function New-Report {
    Ensure-Device
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $file = Join-Path $script:ReportsDir ('report-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.txt')
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('OnePlus 16 Toolkit ' + $script:Version)
    $lines.Add('Дата: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    $lines.Add('Устройство: ' + $script:DeviceHash + ' (' + $props['ro.product.model'] + ')')
    $lines.Add('Профиль: ' + (Format-DeviceProfile $profile))
    $lines.Add('Поддержка: ' + $profile.LevelLabel)
    $lines.Add('Сборка: ' + $props['ro.build.display.id'])
    $lines.Add('Android: ' + $props['ro.build.version.release'] + ' SDK ' + $props['ro.build.version.sdk'])
    $lines.Add('Ядро: ' + (Invoke-Sh 'uname -r').Trim())
    $lines.Add('Пакетов в профиле: ' + $installed.Count + ', отключено: ' + $disabled.Count)
    $lines.Add('GMS: ' + $(if ($installed.ContainsKey('com.google.android.gms')) { 'есть' } else { 'нет' }))
    $lines.Add('su: ' + (Invoke-Sh 'command -v su || echo none').Trim())
    $lines.Add('')
    $lines.Add('Последние записи журнала:')
    if (Test-Path -LiteralPath $script:JournalFile) {
        $tail = @(Get-Content -LiteralPath $script:JournalFile -Encoding UTF8 -Tail 40)
        foreach ($l in $tail) { $lines.Add($l) }
    } else { $lines.Add('  журнал пуст') }
    $lines | Set-Content -LiteralPath $file -Encoding UTF8
    Ok ('Отчёт сохранён: ' + $file)
    return $file
}
