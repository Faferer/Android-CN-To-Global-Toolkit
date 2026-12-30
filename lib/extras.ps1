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
    Say ('  Прошивка:        ' + (Format-DeviceProfile $profile))
    Say ('  Android:         ' + $props['ro.build.version.release'] + '  (SDK ' + $props['ro.build.version.sdk'] + ')')
    Say ('  Патч:            ' + $props['ro.build.version.security_patch'])
    Say ('  Ядро:            ' + (Invoke-Sh 'uname -r').Trim())
    Say ('  Слот:            ' + $props['ro.boot.slot_suffix'])
    Say ('  Загрузчик:       verifiedbootstate=' + $props['ro.boot.verifiedbootstate'] + '  flash.locked=' + $props['ro.boot.flash.locked'])
    Say ('  ADB:             ' + ((Invoke-Adb @('version')) -split "`r?`n")[0])
    Say ('  Семейство:       ' + $profile.Family)
    Say ('  Регион:          ' + $(if ($profile.Region) { $profile.Region.ToUpperInvariant() } else { 'не определён' }))
    Say ('  Поддержка:       ' + $profile.LevelLabel + ' — ' + $profile.Detail)
    if ($profile.Family -eq 'OnePlus' -and (Get-Command -Name 'Get-OnePlusArbStatus' -ErrorAction SilentlyContinue)) {
        try {
            $arb = Get-OnePlusArbStatus -Profile $profile
            if ($arb) { Say ('  Anti-Rollback:   ' + $arb.StatusText) }
        } catch { }
    }
    $feat = Get-FeatureSupport -Profile $profile
    $on = New-Object System.Collections.Generic.List[string]
    if ($feat.Notifications) { $on.Add('уведомления') }
    if ($feat.Battery) { $on.Add('батарея') }
    if ($feat.PowerButton) { $on.Add('кнопка питания') }
    if ($feat.SearchDots) { $on.Add('поиск по точкам') }
    if ($feat.Ads) { $on.Add('реклама') }
    if ($feat.Autostart) { $on.Add('автозапуск') }
    Say ('  Доступно:        ' + $(if ($on.Count -gt 0) { $on -join ', ' } else { 'только анализ и APK' }))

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
    $secUsers = @(Get-SecondaryUsers)
    if ($secUsers.Count -gt 0) {
        Warn ('  Доп. профили:        ' + ($secUsers -join ', ') + ' — очистка затрагивает только профиль владельца (user 0)')
    }

    $notice = Get-UpdateNotice
    if ($notice -and $notice.HasUpdate) {
        Warn ('  Версия ' + $notice.CurrentVersion + ' устарела: на GitHub уже ' + $notice.LatestVersion + '. Обновление: toolkit.cmd update -Download')
    }
}

function Invoke-PlanCli {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force,
        [switch]$Remove
    )
    Invoke-Scan | Out-Null
    $steps = @(Get-PlanSteps -Tiers $Tiers -Recommend:$Recommend -All:$All -Packages $Packages -Freeze:$Freeze -Force:$Force -Remove:$Remove)
    if ($steps.Count -eq 0) { Warn 'По этим условиям нечего делать.'; return }
    Head ('План: ' + $steps.Count + ' действий')
    foreach ($s in $steps) {
        Say (('  ' + (Format-Action $s.Action)).PadRight(20) + $s.Package.PadRight(44) + $s.Name)
    }
    Say ''
    Say 'Выполнить: .\toolkit.ps1 debloat -Apply'
}

function Invoke-DebloatCli {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force,
        [switch]$Remove,
        [switch]$Apply,
        [switch]$Yes,
        [bool]$Fallback = $true
    )
    Invoke-Scan | Out-Null
    $steps = @(Get-PlanSteps -Tiers $Tiers -Recommend:$Recommend -All:$All -Packages $Packages -Freeze:$Freeze -Force:$Force -Remove:$Remove)
    Invoke-DebloatPlan -Steps $steps -Apply:$Apply -Yes:$Yes -Fallback:$Fallback -Reason 'debloat'
}

function Invoke-NotifyCli {
    param(
        [string[]]$Packages,
        [string]$Preset = '',
        [switch]$All3rd,
        [switch]$Mute,
        [switch]$GrantOnly
    )
    $rows = Invoke-Scan
    $targets = New-Object System.Collections.Generic.List[string]
    if ($Packages -and $Packages.Count -gt 0) {
        foreach ($p in $Packages) { $targets.Add($p) }
    } elseif ($Preset) {
        if (-not (Get-AppPresetGroupById -GroupId $Preset)) {
            Warn ('Неизвестный шаблон приложений: ' + $Preset)
            return
        }
        $cands = @($rows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) } | ForEach-Object { $_.Package })
        foreach ($p in (Get-PresetMatchedPackages -GroupId $Preset -CandidatePackages $cands)) { $targets.Add($p) }
    } elseif ($All3rd) {
        foreach ($p in (Get-PackageSet @('-3')).Keys) { $targets.Add($p) }
    } else {
        foreach ($p in $script:ImportantPackages) {
            if ($rows[$p] -and $rows[$p].Installed -and -not $rows[$p].Disabled) { $targets.Add($p) }
        }
    }
    if ($targets.Count -eq 0) { Warn 'Нет подходящих приложений.'; return }
    Head ('Уведомления: ' + $targets.Count + ' приложений')
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'notify' -Packages @($targets) } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    $bundle = Get-NotificationStateBundle
    $permMap = Get-NotificationPermissions
    $failed = 0
    try {
        foreach ($p in ($targets | Sort-Object -Unique)) {
            try {
                if ($Mute) { Mute-AppNotifications -Package $p -PermMap $permMap -NoHome }
                elseif ($GrantOnly) {
                    Set-NotificationScreen -Package $p -NoHome
                    if ($script:LastNotifyLocked) {
                        Warn ('Уведомления заблокированы системой: ' + $p)
                        continue
                    }
                    $perm = Get-NotificationPermissions
                    if ($perm.ContainsKey($p)) {
                        if ($perm[$p] -ne $true) { throw 'Разрешение не подтвердилось.' }
                    } else {
                        $opNow = Get-PostNotificationOpMode -Package $p
                        if ($opNow -eq 'ignore' -or $opNow -eq 'deny') { throw 'Разрешение не подтвердилось (appops).' }
                    }
                    Ok ('Разрешение выдано: ' + $p)
                } else { Enable-AppNotifications -Package $p -Bundle $bundle -PermMap $permMap -NoHome }
            } catch {
                $failed++
                Bad ($p + ' — ' + (Format-AdbError $_.Exception.Message))
            }
        }
    } finally {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
        Start-Sleep -Milliseconds 200
    }
    Say ''
    if ($failed -eq 0) { Ok 'Готово.' } else { Warn ('Не удалось: ' + $failed + '. Смотрите журнал.') }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-BatteryCli {
    param(
        [string[]]$Packages,
        [string]$Preset = '',
        [switch]$Apply,
        [switch]$Restrict,
        [switch]$Stop,
        [switch]$Optimize,
        [switch]$FreezeCached,
        [switch]$Timeout60,
        [switch]$AutoRefresh
    )
    if ($Optimize) {
        Invoke-BatteryOptimize -Apply:$Apply -FreezeCached:$FreezeCached -Timeout60:$Timeout60 -AutoRefresh:$AutoRefresh
        return
    }
    $resolvedPackages = @($Packages | Where-Object { $_ } | Sort-Object -Unique)
    if ($Preset -and $resolvedPackages.Count -eq 0) {
        if (-not (Get-AppPresetGroupById -GroupId $Preset)) {
            Warn ('Неизвестный шаблон приложений: ' + $Preset)
            return
        }
        $rows = if ($script:ScanRows) { $script:ScanRows } else { Invoke-Scan -Quiet }
        $cands = @($rows.Values | Where-Object { $_.Installed -and -not $_.Disabled } | ForEach-Object { $_.Package })
        $resolvedPackages = @(Get-PresetMatchedPackages -GroupId $Preset -CandidatePackages $cands)
        if ($resolvedPackages.Count -eq 0) { Warn 'Нет подходящих приложений.'; return }
    }
    if ($Restrict) {
        if ($resolvedPackages.Count -eq 0) { throw 'Укажите пакеты: .\toolkit.ps1 battery -Restrict -Package com.example.app' }
        Head ('Ограничение фона: ' + $resolvedPackages.Count + ' приложений')
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'battery-restrict' -Packages $resolvedPackages } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
        foreach ($p in $resolvedPackages) {
            if ($Stop) { Stop-AppProcess -Package $p }
            Set-AppRestricted -Package $p -NoSnapshot
        }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        return
    }
    if ($Stop) {
        if ($resolvedPackages.Count -eq 0) { throw 'Укажите пакеты: .\toolkit.ps1 battery -Stop -Package com.example.app' }
        Head ('Остановка процессов: ' + $resolvedPackages.Count + ' приложений')
        foreach ($p in $resolvedPackages) {
            Stop-AppProcess -Package $p
        }
        return
    }
    if (-not $Apply) { Show-BatteryReport; return }
    if ($resolvedPackages.Count -eq 0) {
        Warn 'Укажите пакеты: .\toolkit.ps1 battery -Apply -Package com.example.app'
        Show-BatteryReport
        return
    }
    Head ('Батарея: ' + $resolvedPackages.Count + ' приложений')
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'battery-unrestrict' -Packages $resolvedPackages } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    $battState = try { Get-BatteryStateMap } catch { $null }
    $failed = 0
    try {
        foreach ($p in $resolvedPackages) {
            try { Set-AppUnrestricted -Package $p -NoSnapshot -NoHome -BatteryState $battState } catch { $failed++; Bad ($p + ' — ' + $_.Exception.Message) }
        }
    } finally {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
        Start-Sleep -Milliseconds 200
    }
    if ($failed -eq 0) { Ok 'Готово.' } else { Warn ('Не удалось: ' + $failed) }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Enable-Gms {
    Ensure-Device
    $profile = Get-DeviceProfile
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Сервисы Google'
    $steps = @()
    foreach ($g in @('com.google.android.gms', 'com.google.android.gsf', 'com.android.vending')) {
        if ($disabled.ContainsKey($g)) {
            $steps += [pscustomobject]@{ Package = $g; Action = 'Restore'; Name = $g; Note = 'включить' }
        } elseif ($installed.ContainsKey($g)) {
            Ok ($g + ' уже включён')
        } else {
            Bad ($g + ' отсутствует в системе')
        }
    }
    if ($steps.Count -gt 0) {
        Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason 'gms'
        $installed = Get-PackageSet
        $disabled = Get-PackageSet @('-d')
    }
    if ($profile.IsColorOs -and $profile.IsCn) {
        try {
            $null = Set-ToolSetting -Namespace 'global' -Key 'oplus_gms_enable' -Value '1'
            Ok '  global/oplus_gms_enable = 1'
        } catch { }
    }
    foreach ($gp in @('com.google.android.gms', 'com.android.vending')) {
        if ($installed.ContainsKey($gp) -and -not $disabled.ContainsKey($gp)) {
            try {
                [void](Set-ToolDeviceIdle -Package $gp)
                Ok ($gp + ' — добавлен в белый список Doze')
            } catch { }
        }
    }
    if (-not $installed.ContainsKey('com.android.vending')) {
        Warn 'Play Store не установлен'
        Say '  Поставьте APK: .\toolkit.ps1 install  (файлы в apks\)'
    } else {
        Ok 'Play Store установлен'
    }
    Say ''
    Say '  Дальше на телефоне:'
    if ($profile.IsXiaomi) {
        Say '   1. Настройки -> Аккаунты и синхронизация -> Базовые сервисы Google -> включить.'
        Say '   2. Открыть Play Store и войти в аккаунт.'
        Say '   3. Play Store -> аватар -> Настройки -> «Сертификация Play Защиты».'
    } elseif ($profile.IsVivo) {
        Say '   1. Настройки -> Аккаунты (Пользователи и аккаунты) -> Базовые сервисы Google -> включить.'
        Say '   2. Открыть Play Store и войти в аккаунт.'
        Say '   3. Play Store -> аватар -> Настройки -> «Сертификация Play Защиты».'
    } else {
        Say '   1. Настройки -> поиск «Google» -> «Базовые сервисы Google» -> включить.'
        Say '   2. Открыть Play Store и войти в аккаунт.'
        Say '   3. Play Store -> аватар -> Настройки -> «Сертификация Play Защиты».'
    }
}

function Install-Apks {
    param([string[]]$Paths)
    Ensure-Device
    $targets = @()
    if ($Paths -and $Paths.Count -gt 0) {
        $targets = @($Paths)
    } else {
        $files = @(Get-ChildItem -LiteralPath $script:ApkDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.apk', '.apks', '.xapk', '.apkm', '.zip') })
        $dirs = @(Get-ChildItem -LiteralPath $script:ApkDir -Directory -ErrorAction SilentlyContinue)
        $targets = @($files.FullName) + @($dirs.FullName)
    }
    if ($targets.Count -eq 0) { Warn ('В папке ' + $script:ApkDir + ' нет .apk, .apks, .apkm, .xapk или папок split-APK.'); return }
    Head 'Установка APK / бандлов (.apks / .apkm / .xapk)'
    foreach ($t in $targets) {
        $name = [IO.Path]::GetFileName($t)
        try {
            $res = Install-LocalPackageBundle -Path $t
            if ($res.Kind -eq 'apk') {
                Ok $name
            } else {
                $obbNote = if ($res.Obb -gt 0) { ', OBB: ' + $res.Obb } else { '' }
                Ok ($name + ' (' + $res.Kind + ', ' + $res.Parts + ' APK' + $obbNote + ')')
            }
        } catch {
            Warn ($name + ' -> ' + $_.Exception.Message)
        }
    }
}

function Show-WearInfo {
    Ensure-Device
    $profile = Get-DeviceProfile
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Часы, браслеты и наушники'
    $huawei = @('com.huawei.health', 'com.huawei.hwid')
    $wearOs = @('com.google.android.apps.wearables.maestro.companion', 'com.google.android.wearable.app')
    $oppo = @('com.heytap.health', 'com.oplus.health', 'com.realme.link')
    $vivoWear = @('com.vivo.health', 'com.vivo.healthservice', 'com.android.vivo.tws.vivotws')
    $xiaomiWear = @('com.xiaomi.wearable', 'com.mi.health', 'com.xiaomi.hm.health', 'com.huami.watch.hmwatchmanager')
    $samsungWear = @('com.samsung.android.app.watchmanager', 'com.sec.android.app.shealth')
    $sportWear = @('com.garmin.android.apps.connectmobile', 'com.hihonor.health', 'fi.polar.polarflow', 'com.stt.android.suunto', 'com.yf.smart.coros.tsport', 'com.whoop.android', 'com.oceanwing.soundcore')
    $allWear = $huawei + $wearOs + $oppo + $vivoWear + $xiaomiWear + $samsungWear + $sportWear
    $present = @()
    foreach ($p in $allWear) {
        if ($installed.ContainsKey($p)) { Ok ($p + ' установлен'); $present += $p }
    }
    if ($present.Count -eq 0) { Warn 'Приложения часов и фитнеса (Huawei, Xiaomi/Zepp, Garmin, Wear OS, vivo Health, OHealth) не найдены.' }

    $apply = $false
    if ($present.Count -gt 0) {
        if ($script:GuiActive) {
            $ans = [Windows.Forms.MessageBox]::Show(
                ('Найдено приложений: ' + $present.Count + '. Снять ограничения батареи и добавить в белый список?'),
                'Часы', 'YesNo', 'Question')
            $apply = ($ans -eq 'Yes')
        } else {
            $ans = Read-Host 'Снять ограничения батареи для найденных приложений? Введите yes'
            $apply = ($ans -eq 'yes')
        }
    }

    if ($apply -and $present.Count -gt 0) {
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'wear' -Packages $present } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
        foreach ($p in $present) {
            try {
                Set-ToolDeviceIdle -Package $p
                Set-ToolAppOps -Package $p -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow'
                Set-ToolAppOps -Package $p -Op 'WAKE_LOCK' -Mode 'allow'
                Ok ($p + ' — ограничения сняты')
            } catch {
                Bad ($p + ' — ' + (Format-AdbError $_.Exception.Message))
            }
        }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
    } elseif ($present.Count -gt 0) {
        Say 'Ограничения батареи не менялись.'
    }

    if ($present | Where-Object { $_ -like 'com.huawei.*' }) {
        Say ''
        Say '  Huawei (GT / Watch / Band):'
        Say '   - Нужны Huawei Health + HMS Core (com.huawei.hwid).'
        Say '   - Настройки -> Уведомления -> Доступ к уведомлениям -> Huawei Health вкл.'
        Say '   - Huawei Health и HMS Core -> Батарея -> «Без ограничений» + автозапуск.'
        Say '   - Разрешения: «Устройства поблизости», «Местоположение — всегда», Bluetooth.'
    }
    if ($present | Where-Object { $_ -in $xiaomiWear }) {
        Say ''
        Say '  Xiaomi / Amazfit (Mi Fitness / Zepp / Zepp Life):'
        Say '   - Дайте «Доступ к уведомлениям», «Устройства поблизости», Автозапуск и «Без ограничений» в батарее.'
    }
    if ($present | Where-Object { $_ -in $samsungWear }) {
        Say ''
        Say '  Samsung Galaxy Watch:'
        Say '   - Отключите оптимизацию батареи для Galaxy Wearable, Samsung Health и плагина часов + дайте доступ к уведомлениям.'
    }
    if ($present | Where-Object { $_ -in $sportWear }) {
        Say ''
        Say '  Garmin / Honor / Polar / Suunto / COROS / WHOOP:'
        Say '   - Включите Автозапуск, Доступ к уведомлениям, «Устройства поблизости» и фон без ограничений.'
    }
    if ($present | Where-Object { $_ -like 'com.google.android*' }) {
        if ($disabled.ContainsKey('com.google.android.gms')) { Bad 'GMS отключён — Wear OS не будет работать' }
        else { Ok 'GMS активен' }
        Say ''
        Say '  Wear OS: нужны GMS, «Устройства поблизости» и отключённая экономия батареи.'
    }
    if ($present | Where-Object { $_ -in $oppo }) {
        Say ''
        Say '  Часы OPPO/OnePlus/realme: привязка штатная, нужен автозапуск и «Без ограничений».'
    }
    if ($profile -and $profile.IsVivo) {
        Say ''
        Say '  Дополнительно для vivo OriginOS (чтобы часы не отваливались):'
        Say '   - Включите Автозапуск и Связанный запуск для приложения часов (.\toolkit.ps1 vivo -Action autostart).'
        Say '   - Выключите «Оптимизацию режима ожидания во сне» (.\toolkit.ps1 vivo -Action battery) и повесьте замочек в недавних.'
    }
}

function Show-CircleInfo {
    Ensure-Device
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    Head 'Circle to Search'
    $ga = 'com.google.android.googlequicksearchbox'
    if (-not $installed.ContainsKey($ga)) { Bad 'Приложение Google не установлено' }
    elseif ($disabled.ContainsKey($ga)) { Warn ('Приложение Google отключено — включите: pm enable ' + $ga) }
    else {
        Ok 'Приложение Google установлено'
        try {
            [void](Set-ToolDeviceIdle -Package $ga)
            [void](Set-ToolAppOps -Package $ga -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
            Ok 'Google (googlequicksearchbox) добавлен в Doze whitelist + разрешён фон [Постоянно]'
        } catch {
            Warn ('Doze whitelist для Google: ' + (Format-AdbError $_.Exception.Message))
        }
    }
    if ($disabled.ContainsKey('com.google.android.gms')) { Bad 'GMS отключён — сначала .\toolkit.ps1 gms' }
    else { Ok 'GMS активен' }

    foreach ($k in @('assist_screenshot_enabled', 'assist_structure_enabled', 'assist_long_press_home_enabled', 'assist_touch_gesture_enabled')) {
        [void](Invoke-Sh ('settings put secure ' + $k + ' 1') -AllowFail)
    }
    Ok 'Флаги assist_screenshot/structure/long_press_home включены'

    $ctxSvc = (Invoke-Sh 'service check contextual_search' -AllowFail | Out-String)
    if ($ctxSvc -match 'not found') {
        Warn 'На CN-прошивке системная служба contextual_search отключена: штатное удержание Home/полосы не вызовет Circle to Search ни на 3 кнопках, ни на жестах.'
    }

    Say ''
    Say '  Способ 1 (Штатный — работает на Global / при наличии contextual_search):'
    Say '   1. Настройки -> Приложения -> Приложения по умолчанию -> «Помощник и голосовой ввод» -> Google.'
    Say '   2. Приложение Google -> аватар -> Настройки -> «Ассистент» -> включить.'
    Say '   3. Проверка: удержание кнопки «Домой» или полосы жестов (на CN отключите Breeno Touch).'
    Say ''
    Say '  Способ 2 (CN ColorOS 16/17 без задержки 3–5 сек: Key Mapper + MiCTS + Vivid N.G.):'
    Say '   - COS 16/17 усыпляет Google, из-за чего MiCTS думает 3–5 сек (для MiCTS без contextual_search нужен триггер или Xposed/LSPosed).'
    Say '   - Решение: в Key Mapper создайте скрипт из 2 действий (раздел Apps):'
    Say '     1) Launch voice assistant (будит Google)  ->  2) запуск MiCTS (или Google Lens).'
    Say '   - В Vivid N.G.: Bottom Center -> Hold -> Shortcut -> Perform actions -> ваш скрипт Key Mapper.'
    Say ''
    Say '  Способ 3 (Gemini на кнопку Плюс / Питания на CN ColorOS через MacroDroid, без root):'
    Say '   - На кнопке Плюс можно назначить «Фонарик» / «Не беспокоить» / «Запись», а в MacroDroid поймать это событие -> запустить Gemini (com.google.android.apps.bard).'
    Say '   - Либо выберите MacroDroid в «Цифровой помощник» по умолчанию: триггер «Запрос помощника» (удержание питания) -> «Запуск приложения -> Gemini».'
    Say ''
    Say '  Для vivo OriginOS:'
    Say '   - Удерживайте полосу жестов или назначьте жест в Key Mapper + MiCTS; при перехвате BlueLM отключите жест помощника в Настройках Jovi/BlueLM.'
    Invoke-Sh 'am start -a android.settings.VOICE_INPUT_SETTINGS' -AllowFail | Out-Null
    Ok 'Открыл настройки помощника на телефоне.'
}

function Test-AmStartOk {
    param([string]$Output)
    return ($Output -match 'Status:\s*ok' -and $Output -notmatch '(?i)Error:|Exception|Permission Denial|unable to resolve')
}

function Invoke-VivoQuickScreen {
    param(
        [ValidateSet('autostart', 'battery', 'nfc', 'defaults', 'aod', 'setedit')][string]$Action = 'autostart'
    )
    Ensure-Device
    switch ($Action) {
        'autostart' {
            Invoke-Autostart
        }
        'battery' {
            Head 'Питание и режим ожидания во сне (vivo OriginOS)'
            $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-n', 'com.iqoo.powersaving/.PowerSavingManagerActivity') -AllowFail
            if (-not (Test-AmStartOk $out)) {
                $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.settings.BATTERY_SAVER_SETTINGS') -AllowFail
            }
            if (-not (Test-AmStartOk $out)) {
                $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.intent.action.POWER_USAGE_SUMMARY') -AllowFail
            }
            if (Test-AmStartOk $out) {
                Ok 'Экран управления батареей открыт.'
            } else {
                Warn 'Не удалось автоматически открыть экран батареи — откройте вручную в Настройках.'
            }
            Say '  Проверьте: Управление энергосбережением -> выкл. «Оптимизация режима ожидания во сне».'
        }
        'nfc' {
            Head 'Настройки NFC-оплаты (vivo OriginOS)'
            $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.settings.NFC_PAYMENT_SETTINGS') -AllowFail
            if (-not (Test-AmStartOk $out)) {
                $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.settings.NFC_SETTINGS') -AllowFail
            }
            if (Test-AmStartOk $out) {
                Ok 'Экран NFC-оплаты открыт. Выберите Mir Pay / SberPay / T-Pay.'
            } else {
                Warn 'Не удалось открыть экран NFC — откройте: Настройки -> Другие сети и подключения -> NFC.'
            }
        }
        'defaults' {
            Head 'Приложения по умолчанию (vivo OriginOS)'
            $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.settings.MANAGE_DEFAULT_APPS_SETTINGS') -AllowFail
            if (Test-AmStartOk $out) { Ok 'Экран приложений по умолчанию открыт.' }
            else { Warn 'Не удалось открыть экран приложений по умолчанию.' }
        }
        'aod' {
            Head 'Настройки экрана и AOD (vivo OriginOS)'
            $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.settings.DISPLAY_SETTINGS') -AllowFail
            if (Test-AmStartOk $out) { Ok 'Экран настроек дисплея открыт.' }
            else { Warn 'Не удалось открыть настройки дисплея.' }
            Say '  Путь на OriginOS: Экран блокировки и обои -> AOD -> Уведомления на выключенном экране.'
        }
        'setedit' {
            Head 'Разрешение WRITE_SECURE_SETTINGS для SetEdit'
            $installed = Get-PackageSet
            $pkg = 'io.github.muntashirakon.setedit'
            if (-not $installed.ContainsKey($pkg)) {
                $pkg = 'by4a.setedit22'
            }
            if (-not $installed.ContainsKey($pkg)) {
                Warn 'SetEdit не установлен на телефоне (установите io.github.muntashirakon.setedit из Каталога / GitHub).'
                return
            }
            $grantOut = (Invoke-Sh ('pm grant ' + $pkg + ' android.permission.WRITE_SECURE_SETTINGS') -AllowFail).Trim()
            if ($grantOut -match '(?i)Exception|Error|SecurityException|Operation not allowed') {
                Warn ('Не удалось выдать разрешение SetEdit: ' + (Format-AdbError $grantOut))
            } else {
                Ok ('Разрешение WRITE_SECURE_SETTINGS выдано: ' + $pkg)
            }
        }
    }
}

function Invoke-Ads {
    param(
        [switch]$Apply,
        [switch]$Remove
    )
    Ensure-Device
    $profile = Get-DeviceProfile
    if ($profile.IsColorOs) {
        Invoke-ColorOsAds -Apply:$Apply -Remove:$Remove
        return
    }
    if ($profile.IsVivo -or $profile.RomFamily -eq 'oneui') {
        Invoke-SmartAdCleaner -Apply:$Apply -MuteChannels:$Apply -Remove:$Remove
        return
    }
    if (-not $profile.IsXiaomi) {
        Warn 'Команда применима к прошивкам ColorOS, Xiaomi (HyperOS/MIUI), vivo (OriginOS/FuntouchOS) и Samsung (One UI).'
        return
    }
    Head 'Реклама и аналитика'
    Say '  Сначала попробуйте убрать рекламу без отключения пакетов:'
    Say '   1. Настройки -> Пароли и безопасность -> Авторизация и отзыв: выключите msa и MiuiDaemon.'
    Say '   2. Настройки -> Пароли и безопасность -> Конфиденциальность -> Рекламные сервисы:'
    Say '      выключите персональные рекомендации.'
    Say '   3. В приложениях «Безопасность», «Проводник», «Темы», «Загрузки» выключите рекомендации.'
    if (-not $Apply) {
        Say ''
        Say '  Отключить рекламные пакеты: .\toolkit.ps1 ads -Apply'
        Say '  Удалить их: .\toolkit.ps1 ads -Apply -Remove'
        return
    }
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $targets = @('com.miui.msa.global', 'com.miui.systemAdSolution', 'com.miui.analytics')
    $steps = @()
    foreach ($p in $targets) {
        $row = $rows[$p]
        if (-not $row) { continue }
        if (-not $row.Installed -or $row.Disabled) { continue }
        if ($row.HardBlock) { continue }
        $steps += [pscustomobject]@{
            Package = $p
            Action  = $(if ($Remove) { 'Remove' } else { 'Disable' })
            Name    = $row.Name
            Note    = 'реклама и аналитика'
        }
    }
    if ($steps.Count -eq 0) { Ok 'Рекламные пакеты уже отключены или отсутствуют.'; return }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason 'ads'
}

function Invoke-Autostart {
    Ensure-Device
    $profile = Get-DeviceProfile
    if ($profile.IsVivo -or $profile.Family -eq 'vivo / iQOO') {
        Head 'Автозапуск (vivo OriginOS / FuntouchOS)'
        Say '  vivo не даёт выдать автозапуск через adb: этим управляет менеджер разрешений.'
        Say '  Откройте список на телефоне и включите «Автозапуск» и «Связанный запуск» для нужных программ.'
        $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-n',
            'com.vivo.permissionmanager/.activity.BgStartUpManagerActivity') -AllowFail
        if (Test-AmStartOk $out) {
            Ok 'Экран автозапуска vivo открыт на телефоне.'
        } else {
            $out2 = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', 'android.intent.action.MAIN', '-c', 'android.intent.category.LAUNCHER', '-p', 'com.iqoo.secure') -AllowFail
            if (Test-AmStartOk $out2) {
                Ok 'Открыт iManager (выберите Управление приложениями -> Автозапуск).'
            } else {
                Warn 'Не удалось открыть экран автозапуска.'
                Say '  Путь вручную: Настройки -> Приложения -> Диспетчер приложений -> приложение -> Разрешения -> Автозапуск.'
            }
        }
        Say ''
        Say '  Чтобы уведомления на OriginOS приходили вовремя, дополнительно проверьте:'
        Say '   - Настройки -> Батарея -> Потребление энергии в фоновом режиме -> «Высокое фоновое энергопотребление».'
        Say '   - Настройки -> Батарея -> Управление энергосбережением -> выкл. «Оптимизация режима ожидания во сне».'
        Say '   - Закрепите приложение «замочком» в меню недавних.'
        return
    }
    if (-not $profile.IsXiaomi) {
        Warn 'Команда применима к прошивкам Xiaomi (HyperOS / MIUI) и vivo / iQOO (OriginOS / FuntouchOS).'
        return
    }
    Head 'Автозапуск'
    Say '  Xiaomi не даёт выдать автозапуск через adb: этим управляет приложение «Безопасность».'
    Say '  Откройте список на телефоне и включите нужные приложения вручную.'
    $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-n',
        'com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity') -AllowFail
    if (Test-AmStartOk $out) {
        Ok 'Экран автозапуска открыт на телефоне.'
    } else {
        Warn 'Не удалось открыть экран автозапуска.'
        Say '  Путь вручную: Настройки -> Приложения -> Настройки приложений -> Автозапуск.'
    }
    Say ''
    Say '  Чтобы уведомления приходили вовремя, для мессенджеров additionally:'
    Say '   - Настройки -> Приложения -> приложение -> Батарея -> Без ограничений.'
    Say '   - Настройки -> Уведомления -> Фильтр уведомлений: не ограничивать.'
}

function Enable-Search {
    Ensure-Device
    $profile = Get-DeviceProfile
    $feat = Get-FeatureSupport -Profile $profile
    if (-not $feat.SearchDots) {
        Warn 'Поиск по точкам есть только на ColorOS, OxygenOS и Realme UI.'
        Say '  На этой прошивке включите поиск вручную: Настройки -> Рабочий стол -> Глобальный поиск.'
        return
    }
    Head 'Поиск по точкам'
    $curSrch = (Invoke-Sh 'settings get global supportIndicatorEntryMenu' -AllowFail).Trim()
    $installed = Get-PackageSet
    $hasQs = ($installed.ContainsKey('com.heytap.quicksearchbox') -or $installed.ContainsKey('com.oppo.quicksearchbox'))
    if (-not $profile.IsCn -and $curSrch -notin @('0', '1') -and -not $hasQs) {
        Ok 'На этой сборке OxygenOS/Global параметр supportIndicatorEntryMenu не используется — действие не требуется (глобальный поиск настраивается в Настройках рабочего стола).'
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'search' } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    try {
        Set-ToolSetting -Namespace 'global' -Key 'supportIndicatorEntryMenu' -Value '1' | Out-Null
    } catch {
        Warn 'Эта сборка лаунчера игнорирует supportIndicatorEntryMenu (на Global/новых версиях поиск настраивается в Настройках рабочего стола).'
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        return
    }
    Invoke-Sh 'am force-stop com.android.launcher' -AllowFail | Out-Null
    Invoke-Sh 'input keyevent 3' | Out-Null
    Start-Sleep -Milliseconds 500

    $disabled = Get-PackageSet @('-d')
    $installed = Get-PackageSet
    foreach ($qs in @('com.heytap.quicksearchbox', 'com.oppo.quicksearchbox')) {
        if ($disabled.ContainsKey($qs)) {
            Warn ('Пакет глобального поиска отключён (' + $qs + ') — включите: toolkit.cmd unfreeze ' + $qs)
        }
    }
    if (-not $installed.ContainsKey('com.heytap.quicksearchbox') -and -not $installed.ContainsKey('com.oppo.quicksearchbox')) {
        Warn 'Пакет глобального поиска (quicksearchbox) не найден на устройстве.'
    }

    $verified = $false
    try {
        $xml = Get-UiXml
        $node = $xml.SelectSingleNode("//node[contains(@resource-id,'page_indicator')]")
        if ($node) {
            Tap-UiNode -Node $node
            Start-Sleep -Milliseconds 500
            $xml2 = Get-UiXml
            $ok = $xml2.SelectSingleNode("//node[@package='com.heytap.quicksearchbox' or @package='com.oppo.quicksearchbox']")
            Invoke-Sh 'input keyevent 3' | Out-Null
            if ($ok) {
                $verified = $true
                Ok 'Поиск открывается нажатием на точки.'
            } else {
                Warn 'Настройка supportIndicatorEntryMenu=1 включена, но нажатие на точки не открыло поиск.'
                Say '  Проверьте: Настройки -> Рабочий стол -> Глобальный поиск.'
            }
        } else {
            Ok 'Настройка поиска по точкам включена (supportIndicatorEntryMenu=1).'
            Warn 'Точки рабочего стола не видны на экране — проверка нажатием пропущена.'
            Say '  Чтобы появились точки, должно быть минимум 2 рабочих стола и разблокированный экран.'
        }
    } catch {
        Ok 'Настройка поиска по точкам включена (supportIndicatorEntryMenu=1).'
        Warn ('Автопроверка не удалась: ' + $_.Exception.Message)
        Say '  Разблокируйте экран и проверьте нажатием на точки рабочего стола.'
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Disable-PowerAssistant {
    Ensure-Device
    $profile = Get-DeviceProfile
    $feat = Get-FeatureSupport -Profile $profile
    if (-not $feat.PowerButton) {
        Warn 'Привязка кнопки питания к Breeno есть только на ColorOS, OxygenOS и Realme UI.'
        Say '  На Xiaomi: Настройки -> Дополнительные настройки -> Кнопки -> Долгое нажатие кнопки питания.'
        return
    }
    Head 'Кнопка питания'
    $flag = (Invoke-Sh 'settings get secure speech_assist_power_wakeup').Trim()
    if ($flag -notin @('0', '1')) {
        Ok 'На этой сборке кнопка питания не привязана к Breeno — действие не требуется.'
        return
    }
    $feature = Get-OplusFeatureXml
    if ($feature -notmatch 'name="oplus\.software\.speech_assist_for_breeno"') {
        Ok 'В этой прошивке нет привязки Breeno к кнопке питания — действие не требуется.'
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'power' } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    Set-ToolSetting -Namespace 'secure' -Key 'speech_assist_power_wakeup' -Value '0'
    Ok 'Долгое удержание кнопки питания больше не вызывает Breeno.'
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Show-RootInfo {
    Ensure-Device
    $kernel = (Invoke-Sh 'uname -r' -AllowFail).Trim()
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    $bl = [string]$props['ro.boot.verifiedbootstate']
    $blText = if ($bl -eq 'orange') { 'разблокирован (orange)' } elseif ($bl -eq 'green') { 'заблокирован (green)' } else { 'неизвестно (' + $(if ($bl) { $bl } else { '-' }) + ')' }
    $su = (Invoke-Sh 'command -v su || echo none' -AllowFail).Trim()

    Head 'Совместимость Root / Temp-Root и GKI'
    Say ('  Устройство: ' + (Format-DeviceProfile $profile) + '  (' + $profile.Device + ')')
    Say ('  Сборка:     ' + $props['ro.build.display.id'])
    Say ('  Ядро:       ' + $kernel)
    Say ('  Загрузчик:  ' + $blText)
    if ($su -and $su -notmatch 'none') { Ok ('su уже доступен: ' + $su) } else { Say '  su:         не обнаружен (сток)' }
    Say ''

    $gkiInfo = if (Get-Command -Name 'Get-GkiKernelInfo' -ErrorAction SilentlyContinue) {
        Get-GkiKernelInfo -Kernel $kernel
    } else {
        [pscustomobject]@{ IsGki = $false; Label = '' }
    }
    if ($gkiInfo.IsGki) {
        Ok ('GKI-совместимое ядро (' + $gkiInfo.Label + '): после разблокировки загрузчика подходит KernelSU / KernelSU-Next / SukiSU Nova / APatch / Magisk.')
    } else {
        Warn 'GKI-тег в uname -r не обнаружен: для постоянных root-прав используйте APatch или Magisk (патч init_boot/boot после unlock).'
    }

    if ($profile.Model -eq 'PYB110') {
        $supportedPybKernels = @(
            '6.18.21-android17-5-gf957accaf563-ab15926176-4k',
            '6.18.21-android17-5-g7fcbffcad3e1-ab16353812-4k'
        )
        if ($supportedPybKernels -contains $kernel) { Ok 'Ядро PYB110 совпадает с проверенным Temp-Root CVE-2026-98260.' }
        else { Warn ('Ядро PYB110 отличается от проверенных в эксплойте CVE-2026-98260: ' + $supportedPybKernels[0]) }
        Say '  OnePlus 16 Temp-Root (3 APK):  Stellar (roro2239/Stellar) + SukiSU Nova (установить, не открывая) + Shark-en -> OneClick Root'
        Say '  OnePlus 16 Temp-Root (без ПК): https://github.com/xingranya/OnePlus16-Jailbreak'
        Say '  OnePlus 16 Temp-Root (ПК):     https://github.com/AzirX1337/CVE-2026-98260-OnePlus16-PYB110-Jailbreak'
        Say '  OnePlus 16 Jailbreak (обзор):  https://github.com/Sulisong/OnePlus16-Jailbreak'
    } elseif ($profile.Family -eq 'OnePlus' -and -not $profile.IsCn) {
        Say '  OnePlus (Global / EU / IN): Deep Testing не нужен — включите OEM Unlock -> fastboot flashing unlock -> патч init_boot/boot (Magisk / KernelSU / APatch).'
    } elseif ($profile.IsColorOs -or $profile.Family -in @('OnePlus', 'OPPO', 'realme')) {
        Say '  OPPO / realme / CN OnePlus: для постоянного root нужна заявка Deep Testing + разблокировка загрузчика, затем патч init_boot/boot (KernelSU / APatch / Magisk).'
    } elseif ($profile.IsXiaomi -or $profile.Family -eq 'Xiaomi') {
        Say '  Xiaomi / Redmi / POCO (HyperOS / MIUI): разблокируйте загрузчик (Mi Unlock / HyperOS Bypass) и прошейте KernelSU / APatch / Magisk.'
        Say '  Гайд HyperOS Bootloader: https://github.com/MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass'
    } elseif ($profile.Family -in @('vivo / iQOO', 'Honor')) {
        Warn ('  ' + $profile.Family + ': официальная разблокировка загрузчика закрыта производителем — используйте ADB / Shizuku (или Temp-Root Shark-en для поддерживаемых ядер).')
    } else {
        Say ('  Универсальный путь для ' + $profile.Family + ': Shizuku (без root) или KernelSU / APatch / Magisk при разблокированном загрузчике.')
    }

    Say ''
    Say '  • Temp-Root (без unlock): Stellar + SukiSU Nova + Shark-en (https://github.com/kpgc10kai/Shark-en)'
    Say '  • Stellar (Shizuku-форк): https://github.com/roro2239/Stellar'
    Say '  • SukiSU Nova (KernelSU): https://github.com/SukiSU-Nova/SukiSU-Nova'
    Say '  • KernelSU: https://github.com/tiann/KernelSU'
    Say '  • APatch:   https://github.com/bmax121/APatch'
    Say '  • Magisk:   https://github.com/topjohnwu/Magisk'
    Say '  • Shizuku:  https://github.com/RikkaApps/Shizuku (права shell без root и без разблокировки)'
    Warn 'Помните: root и разблокировка могут нарушить Play Integrity и работу банковских приложений.'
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
    if ((Get-Lang) -eq 'en') {
        $en = Join-Path $script:Root 'docs\unlock.en.md'
        if (Test-Path -LiteralPath $en) { $file = $en }
    }
    if (Test-Path -LiteralPath $file) {
        Get-Content -LiteralPath $file -Encoding UTF8 | ForEach-Object { Say $_ }
    } else {
        Say '  Нужен аккаунт OnePlus старше 60 дней, китайская модель и Deep Testing.'
    }
}

function Invoke-RomWatch {
    param([string[]]$Arguments)
    $scriptFile = Join-Path $script:Root 'tools\romwatch.ps1'
    if (-not (Test-Path -LiteralPath $scriptFile)) { throw 'tools\romwatch.ps1 не найден.' }
    $finalArgs = New-Object System.Collections.Generic.List[string]
    if ($Arguments) { foreach ($a in $Arguments) { $finalArgs.Add([string]$a) } }
    $hasModeSwitch = $false
    foreach ($a in $finalArgs) {
        if ($a -in @('-Register', '-Unregister', '-Test', '-Model', '-Device')) { $hasModeSwitch = $true }
    }
    $prof = $script:DeviceProfile
    if (-not $prof -and -not $hasModeSwitch) {
        try {
            if ($script:Serial -or @(Get-Devices).Count -gt 0) {
                Ensure-Device
                $prof = Get-DeviceProfile
            }
        } catch { }
    }
    if ($prof -and (-not ($finalArgs -contains '-Model'))) {
        if ($prof.Model)  { $finalArgs.Add('-Model');  $finalArgs.Add([string]$prof.Model) }
        if ($prof.Device) { $finalArgs.Add('-Device'); $finalArgs.Add([string]$prof.Device) }
        if ($prof.Family) { $finalArgs.Add('-Family'); $finalArgs.Add([string]$prof.Family) }
    }
    if ($script:GuiActive) {
        $tmp = [IO.Path]::GetTempFileName()
        $err = $tmp + '.err'
        $argLine = '-NoProfile -ExecutionPolicy Bypass -File "' + $scriptFile + '"'
        if ($finalArgs.Count -gt 0) {
            $argLine += ' ' + (($finalArgs | ForEach-Object { ConvertTo-WinArg ([string]$_) }) -join ' ')
        }
        $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $argLine -NoNewWindow -Wait -PassThru -RedirectStandardOutput $tmp -RedirectStandardError $err
        $out = ''
        if (Test-Path -LiteralPath $tmp) { $out = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $err) {
            $e = Get-Content -LiteralPath $err -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($e) { $out += "`r`n" + $e }
        }
        Remove-Item -LiteralPath $tmp, $err -ErrorAction SilentlyContinue
        if ($out) {
            $out -split "`n" | ForEach-Object {
                $ln = $_.TrimEnd()
                if (-not $ln.Trim()) { return }
                if ($ln -match '^\s*\[(?:ok|new)\]\s*(.+)$') { Write-Ui $Matches[1] 'ok' }
                else { Write-Ui $ln 'info' }
            }
        }
        if ($p.ExitCode -ne 0) { throw ('romwatch завершился с кодом ' + $p.ExitCode) }
    } else {
        $argArr = $finalArgs.ToArray()
        & $scriptFile @argArr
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
    $lines.Add('Android CN-to-Global Toolkit ' + $script:Version)
    $lines.Add('Дата: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    $lines.Add('Устройство: ' + $script:DeviceHash + ' | Brand: ' + $props['ro.product.brand'] + ' | Model: ' + $props['ro.product.model'] + ' (' + $props['ro.product.device'] + ')')
    $lines.Add('Профиль: ' + (Format-DeviceProfile $profile))
    $lines.Add('Поддержка: ' + $profile.LevelLabel + ' — ' + $profile.Detail)
    $lines.Add('Сборка: ' + $props['ro.build.display.id'])
    $lines.Add('Android: ' + $props['ro.build.version.release'] + ' SDK ' + $props['ro.build.version.sdk'] + ' | ABI: ' + $props['ro.product.cpu.abi'] + ' | Patch: ' + $props['ro.build.version.security_patch'])
    $lines.Add('Ядро: ' + (Invoke-Sh 'uname -r' -AllowFail).Trim() + ' | Bootloader: ' + $(if ($props['ro.boot.verifiedbootstate']) { $props['ro.boot.verifiedbootstate'] } else { '?' }))
    $lines.Add('Пакетов в профиле: ' + $installed.Count + ', отключено: ' + $disabled.Count)
    $lines.Add('GMS: ' + $(if ($installed.ContainsKey('com.google.android.gms')) { 'есть' } else { 'нет' }))
    $lines.Add('su: ' + (Invoke-Sh 'command -v su || echo none' -AllowFail).Trim())
    $lines.Add('')
    $lines.Add('Ключевые системные свойства (без личных данных):')
    foreach ($pk in @($props.Keys | Where-Object { $_ -match '^(ro\.product\.brand|ro\.product\.manufacturer|ro\.product\.model|ro\.product\.device|ro\.build\.version\.(oplus|oppo|realme|magic|release|sdk|incremental)|ro\.mi\.os\.|ro\.miui\.|ro\.vivo\.|ro\.boot\.verifiedbootstate)' } | Sort-Object)) {
        $lines.Add('  ' + $pk + ' = ' + $props[$pk])
    }
    $lines.Add('')
    $lines.Add('Системные менеджеры (для адаптации неизвестных прошивок):')
    foreach ($svc in @('notification', 'deviceidle', 'power', 'batterystats', 'role', 'appops')) {
        $chkSvc = (Invoke-Sh ('dumpsys -l 2>/dev/null | grep -i "' + $svc + '" | head -n 5 || true') -AllowFail).Trim()
        if ($chkSvc) { $lines.Add('  [' + $svc + '] ' + ($chkSvc -replace "`r?`n", ' | ')) }
    }
    $lines.Add('')
    $lines.Add('Последние записи журнала:')
    $entries = @(Get-JournalEntries)
    $settingEntries = @($entries | Where-Object { $_.event -eq 'settings' })
    if ($settingEntries.Count -gt 0) {
        $notExposed = @($settingEntries | Where-Object { $_.result -eq 'not-exposed' }).Count
        $unknown = @($settingEntries | Where-Object { $_.result -eq 'unknown' }).Count
        $applied = @($settingEntries | Where-Object { $_.result -eq 'ok' }).Count
        $lines.Add('Применение настроек: применено ' + $applied + ', не поддерживается ' + $notExposed + ', неизвестно ' + $unknown + '.')
        $lines.Add('')
    }
    if ($entries.Count -gt 0) {
        foreach ($j in ($entries | Select-Object -Last 40)) { $lines.Add(($j | ConvertTo-Json -Compress)) }
    } else { $lines.Add('  журнал пуст') }
    $lines | Set-Content -LiteralPath $file -Encoding UTF8
    Ok ('Отчёт сохранён: ' + $file)
    return $file
}
