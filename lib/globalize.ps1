# globalize.ps1 - глобализация ColorOS (без root), локали, сеть, беспроводной ADB.

$script:DeepTestingServices = @(
    @{ Package = 'com.oplus.account';      Note = 'Аккаунт OPPO / OnePlus' }
    @{ Package = 'com.heytap.vip';         Note = 'Служба HeyTap VIP' }
    @{ Package = 'com.heytap.cloud';       Note = 'Облако HeyTap' }
    @{ Package = 'com.heytap.openid';      Note = 'HeyTap OpenID' }
    @{ Package = 'com.heytap.htms';        Note = 'HeyTap Mobile Services' }
    @{ Package = 'com.heytap.mcs';         Note = 'HeyTap Push / MCS' }
    @{ Package = 'com.heytap.market';      Note = 'App Market' }
    @{ Package = 'com.coloros.findmyphone'; Note = 'Поиск устройства' }
    @{ Package = 'com.oplus.ota';          Note = 'Служба обновлений OTA' }
    @{ Package = 'com.oplus.sau';          Note = 'System App Update (SAU)' }
    @{ Package = 'com.oplus.sauhelper';    Note = 'SAU Helper' }
    @{ Package = 'com.coloros.deeptesting'; Note = 'Deep Testing' }
)

$script:ColorOsAdPackages = @(
    'com.opos.ads',
    'com.oplus.statistics.rom',
    'com.oplus.metis',
    'com.oplus.logkit',
    'com.oplus.crashbox',
    'com.oplus.commercial',
    'com.nearme.instant.platform',
    'com.oppo.instant.local.service'
)

function Set-SettingsSafe {
    param([object[]]$Items)
    $ok = 0
    $fail = 0
    Reset-TweakStatus
    foreach ($item in $Items) {
        try {
            $res = Set-ToolSetting -Namespace $item.Ns -Key $item.Key -Value $item.Val
            Ok ('  ' + $item.Ns + '/' + $item.Key + ' = ' + $res)
            $ok++
        } catch {
            Warn ('  ' + $item.Ns + '/' + $item.Key + ' — ' + $_.Exception.Message)
            $fail++
        }
    }
    $script:LastSettingsResult = [pscustomobject]@{
        Total  = @($Items).Count
        Ok     = $ok
        Failed = $fail
    }
    $sum = Get-TweakStatusSummary
    if (($sum['not-exposed'] + $sum['unknown']) -gt 0) {
        Say ('  Итог: применено ' + $sum['applied'] + ', уже было ' + $sum['noop'] + ', не поддерживается ' + $sum['not-exposed'] + ', неизвестно ' + $sum['unknown'] + '.')
    }
}

function Invoke-PackageToggleBatch {
    param(
        [string[]]$Packages,
        [string]$Action = 'Disable',
        [string]$Reason = 'globalize',
        [string]$Note = '',
        [switch]$NoSnapshot
    )
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $steps = New-Object System.Collections.Generic.List[object]
    foreach ($p in $Packages) {
        $row = $rows[$p]
        if ($row -and $row.HardBlock) {
            Warn ($p + ' — запрещено: ' + $row.HardBlock)
            continue
        }
        if ($Action -eq 'Restore') {
            if ($installed.ContainsKey($p) -and -not $disabled.ContainsKey($p)) { continue }
            if (-not $row -and -not $disabled.ContainsKey($p)) { continue }
        } else {
            if (-not $installed.ContainsKey($p) -or $disabled.ContainsKey($p)) { continue }
        }
        $steps.Add([pscustomobject]@{
            Package = $p
            Action  = $Action
            Name    = $(if ($row) { $row.Name } else { $p })
            Note    = $(if ($Note) { T $Note } else { '' })
        })
    }
    $script:LastBatchStepCount = $steps.Count
    if ($steps.Count -eq 0) { return $false }
    Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$true -Reason $Reason -NoSnapshot:$NoSnapshot
    return ($null -ne $script:LastPlanSummary -and $script:LastPlanSummary.Verified -gt 0)
}

function Invoke-ApkCheckTweak {
    Ensure-Device
    $profile = Get-DeviceProfile
    Head 'Проверка установки APK'
    if (-not $profile.IsColorOs) {
        Ok 'На этой прошивке нет китайской проверки APK ColorOS (appdetail) — применение не требуется.'
        return
    }
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    if (-not $profile.IsCn -and (-not $installed.ContainsKey('com.oplus.appdetail') -or $disabled.ContainsKey('com.oplus.appdetail'))) {
        Ok 'На Global-прошивке китайская проверка APK ColorOS отсутствует — действие не требуется.'
        return
    }
    $sdkInt = 0
    [void][int]::TryParse([string]$profile.Sdk, [ref]$sdkInt)
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'apkcheck' -Packages @('com.oplus.appdetail') } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    $settingKeys = @(
        @{ Ns = 'global'; Key = 'package_verifier_enable'; Val = '0' }
        @{ Ns = 'global'; Key = 'verifier_verify_adb_installs'; Val = '0' }
    )
    if ($profile.IsCn) {
        $settingKeys += @{ Ns = 'secure'; Key = 'oplus_app_install_check'; Val = '0' }
    }
    foreach ($item in $settingKeys) {
        try {
            $res = Set-ToolSetting -Namespace $item.Ns -Key $item.Key -Value $item.Val
            Ok ('  ' + $item.Ns + '/' + $item.Key + ' = ' + $res)
        } catch {
            Say ('  ' + $item.Ns + '/' + $item.Key + ' — ' + 'ограничено политикой Android или не используется на этой сборке (не критично).')
        }
    }
    if ($sdkInt -ge 37) {
        Say '  ColorOS 17 / Android 17: оставляю com.oplus.appdetail включённым, чтобы в окне Smart Shield не пропадала кнопка «Установить» при установке APK с особыми правами.'
    } else {
        $changed = Invoke-PackageToggleBatch -Packages @('com.oplus.appdetail') -Action 'Disable' -Reason 'apkcheck' -Note 'проверка APK ColorOS'
        if (-not $changed -and $script:LastBatchStepCount -eq 0) { Say '  com.oplus.appdetail уже отключён или отсутствует.' }
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-NfcTweak {
    param([switch]$NoSnapshot)
    Ensure-Device
    $profile = Get-DeviceProfile
    Head 'NFC-оплата (Mir Pay / SberPay / T-Pay)'
    $targets = @('com.finshell.wallet', 'com.unionpay.tsmservice')
    if ($profile -and $profile.IsVivo) {
        $targets += @('com.vivo.pay', 'com.vivo.quickpay')
    }
    $snap = $null
    if (-not $NoSnapshot) {
        try { $snap = New-RestorePoint -Reason 'nfc' -Packages $targets } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    }
    Set-SettingsSafe @(
        @{ Ns = 'secure'; Key = 'nfc_payment_foreground'; Val = '1' }
    )
    $changed = Invoke-PackageToggleBatch -Packages $targets -Action 'Disable' -Reason 'nfc' -Note 'конфликт NFC-оплаты' -NoSnapshot:$NoSnapshot
    if (-not $changed -and $script:LastBatchStepCount -eq 0) { Say '  Конфликтные платёжные сервисы (FinShell / UnionPay TSM / vivo Pay) уже отключены или отсутствуют.' }
    if ($profile -and $profile.IsVivo) {
        Say '  На телефоне (OriginOS): Настройки -> Другие сети и подключения -> NFC -> Бесконтактная оплата -> выберите Mir Pay или ваш банк.'
    } else {
        Say '  На телефоне: Настройки -> Подключение и общий доступ -> NFC -> Бесконтактная оплата -> выберите ваш банк.'
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-LinkWindowsTweak {
    param([switch]$NoSnapshot)
    Ensure-Device
    $profile = Get-DeviceProfile
    Head 'Link to Windows (Связь с ПК)'
    $targets = if ($profile -and $profile.IsColorOs) {
        @('com.oplus.heysynergy', 'com.oplus.synergy', 'com.microsoft.appmanager')
    } else {
        @('com.microsoft.appmanager')
    }
    $snap = $null
    if (-not $NoSnapshot) {
        try { $snap = New-RestorePoint -Reason 'linkwin' -Packages $targets } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    }
    if ($profile -and $profile.IsColorOs) {
        $changed = Invoke-PackageToggleBatch -Packages @('com.oplus.heysynergy', 'com.oplus.synergy') -Action 'Disable' -Reason 'linkwin' -Note 'китайский перехватчик связи с ПК' -NoSnapshot:$NoSnapshot
        if (-not $changed -and $script:LastBatchStepCount -eq 0) { Say '  HeySynergy / Synergy уже отключены или отсутствуют.' }
    }

    $installed = Get-PackageSet
    if ($installed.ContainsKey('com.microsoft.appmanager')) {
        try {
            Grant-NotificationPermission -Package 'com.microsoft.appmanager'
            [void](Set-ToolAppOps -Package 'com.microsoft.appmanager' -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
            [void](Set-ToolAppOps -Package 'com.microsoft.appmanager' -Op 'WAKE_LOCK' -Mode 'allow')
            [void](Set-ToolDeviceIdle -Package 'com.microsoft.appmanager')
            Ok 'Microsoft Link to Windows (com.microsoft.appmanager): фон и белый список включены.'
            if ($profile -and $profile.IsVivo) {
                Say '  Для OriginOS также включите Автозапуск для «Связь с Windows» (.\toolkit.ps1 vivo -Action autostart).'
            }
        } catch {
            Warn ('Link to Windows: ' + (Format-AdbError $_.Exception.Message))
        }
    } else {
        Warn 'Microsoft Link to Windows (com.microsoft.appmanager) не установлен — поставьте из Play Store.'
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-ColorOsAds {
    param(
        [switch]$Apply,
        [switch]$Remove
    )
    Head 'Реклама и телеметрия ColorOS'
    Say '  Что отключается:'
    Say '   - Флаги системной рекламы (oplus_customize_ad_switch=0, ad_switch=0).'
    Say '   - Рекламные и телеметрические сервисы: opos.ads, statistics.rom, metis, logkit, crashbox, commercial, instant.platform.'
    if (-not $Apply) {
        Say ''
        Say '  Применить: .\toolkit.ps1 ads -Apply'
        Say '  Удалить для профиля (где разрешено): .\toolkit.ps1 ads -Apply -Remove'
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'ads-coloros' -Packages $script:ColorOsAdPackages } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    foreach ($item in @(
        @{ Ns = 'system'; Key = 'oplus_customize_ad_switch'; Val = '0' }
        @{ Ns = 'secure'; Key = 'ad_switch'; Val = '0' }
    )) {
        try {
            $res = Set-ToolSetting -Namespace $item.Ns -Key $item.Key -Value $item.Val
            Ok ('  ' + $item.Ns + '/' + $item.Key + ' = ' + $res)
        } catch {
            Say ('  ' + $item.Ns + '/' + $item.Key + ' — флаг на этой сборке не используется (опираемся на отключение рекламных сервисов).')
        }
    }
    $act = if ($Remove) { 'Remove' } else { 'Disable' }
    $changed = Invoke-PackageToggleBatch -Packages $script:ColorOsAdPackages -Action $act -Reason 'ads-coloros' -Note 'реклама и телеметрия ColorOS'
    if (-not $changed -and $script:LastBatchStepCount -eq 0) { Ok 'Рекламные и телеметрические пакеты ColorOS уже отключены или отсутствуют.' }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-GoogleRoles {
    Ensure-Device
    Head 'Роли Google по умолчанию'
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $map = @(
        @{ Role = 'DIALER';    Package = 'com.google.android.dialer';               Title = 'Google Телефон' }
        @{ Role = 'SMS';       Package = 'com.google.android.apps.messaging';       Title = 'Google Сообщения' }
        @{ Role = 'BROWSER';   Package = 'com.android.chrome';                      Title = 'Google Chrome' }
        @{ Role = 'ASSISTANT'; Package = 'com.google.android.googlequicksearchbox'; Title = 'Google Ассистент' }
    )
    $applied = 0
    foreach ($item in $map) {
        $p = $item.Package
        if (-not $installed.ContainsKey($p) -or $disabled.ContainsKey($p)) {
            Say ('  пропуск: ' + $item.Title + ' (' + $p + ') не установлен')
            continue
        }
        $roleFull = 'android.app.role.' + $item.Role
        $before = (Invoke-Sh ('cmd role get-role-holders --user 0 ' + $roleFull) -AllowFail).Trim()
        Invoke-Sh ('cmd role add-role-holder --user 0 ' + $roleFull + ' ' + $p) -AllowFail | Out-Null
        $after = (Invoke-Sh ('cmd role get-role-holders --user 0 ' + $roleFull) -AllowFail).Trim()
        if ($after -match [regex]::Escape($p)) {
            $applied++
            Write-Journal 'role' $p 'Role' 'ok' '' $item.Role $before $after
            Ok ($item.Title + ' -> ' + $item.Role)
        } else {
            Warn ($item.Title + ' — прошивка не подтвердила роль ' + $item.Role + ' (назначьте вручную в Приложения по умолчанию)')
        }
    }
    if ($applied -eq 0) {
        Warn 'Подходящие приложения Google не установлены или роли не подтвердились.'
    }
}

function Invoke-DeepTestingPrep {
    param([switch]$Apply)
    Ensure-Device
    Head 'Подготовка к разблокировке (Deep Testing)'
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $needRestore = New-Object System.Collections.Generic.List[string]
    foreach ($svc in $script:DeepTestingServices) {
        $p = $svc.Package
        if ($disabled.ContainsKey($p)) {
            Warn ('  отключён: ' + $p + ' (' + $svc.Note + ')')
            $needRestore.Add($p)
        } elseif (-not $installed.ContainsKey($p)) {
            Warn ('  нет в профиле: ' + $p + ' (' + $svc.Note + ')')
            $needRestore.Add($p)
        } else {
            Ok ('  активен: ' + $p + ' (' + $svc.Note + ')')
        }
    }
    if ($needRestore.Count -eq 0) {
        Ok 'Все службы аккаунта OPPO/HeyTap и OTA для Deep Testing активны.'
        return
    }
    if (-not $Apply) {
        Say ''
        Say ('  Можно восстановить (' + $needRestore.Count + '): .\toolkit.ps1 deeptesting -Apply')
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'deeptesting' -Packages @($needRestore) } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    [void](Invoke-PackageToggleBatch -Packages @($needRestore) -Action 'Restore' -Reason 'deeptesting' -Note 'подготовка Deep Testing')
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-GlobalizePreset {
    param([switch]$Apply)
    Ensure-Device
    $profile = Get-DeviceProfile
    if ($profile.IsVivo) {
        if (-not $Apply) {
            Head 'Глобализация vivo OriginOS / FuntouchOS (обзор)'
            $checks = @(
                @{ Name = 'Левый экран (HiBoard)';         Ns = 'system'; Key = 'hiboard_enabled';                 Want = '0' }
                @{ Name = 'Упрощённый HiBoard';            Ns = 'secure'; Key = 'simple_hiboard_enabled';          Want = '0' }
                @{ Name = 'Умный лаунчер (лента)';        Ns = 'global'; Key = 'smart_launcher';                  Want = '0' }
                @{ Name = 'Системная реклама vivo';        Ns = 'system'; Key = 'vivo_ad_switch';                  Want = '0' }
                @{ Name = 'Персональные рекомендации';     Ns = 'secure'; Key = 'vivo_personalized_recommend_status'; Want = '0' }
                @{ Name = 'Приоритет NFC-оплаты';          Ns = 'secure'; Key = 'nfc_payment_foreground';          Want = '1' }
                @{ Name = 'Ограничение фоновых процессов'; Ns = 'global'; Key = 'settings_enable_monitor_phantom_procs'; Want = '0' }
            )
            foreach ($c in $checks) {
                $cur = (Invoke-Sh ('settings get ' + $c.Ns + ' ' + $c.Key) -AllowFail).Trim()
                if ($cur -eq $c.Want) { Ok ('  ' + $c.Name + ' (' + $cur + ')') }
                elseif ($cur -eq 'null') { Say ('  ' + $c.Name + ': ключ не задан на этой сборке') }
                else { Say ('  ' + $c.Name + ': сейчас ' + $cur + ', нужно ' + $c.Want) }
            }
            $installed = Get-PackageSet
            $disabled = Get-PackageSet @('-d')
            foreach ($vp in @('com.vivo.pay', 'com.vivo.quickpay', 'com.unionpay.tsmservice')) {
                if ($installed.ContainsKey($vp)) {
                    $st = if ($disabled.ContainsKey($vp)) { 'отключён' } else { 'активен (может мешать Mir Pay)' }
                    Say ('  ' + $vp + ': ' + $st)
                }
            }
            $idleList = @(Get-DeviceIdleWhitelist)
            foreach ($gp in @('com.google.android.gms', 'com.android.vending')) {
                if ($installed.ContainsKey($gp)) {
                    $st = if ($idleList -contains $gp) { 'в Doze whitelist' } else { 'не в Doze whitelist' }
                    Say ('  GMS Doze (' + $gp + '): ' + $st)
                }
            }
            Say ''
            Say '  Применить всё разом: .\toolkit.ps1 globalize -Apply'
            return
        }
        $snap = $null
        $snapPkgs = @('com.vivo.pay', 'com.vivo.quickpay', 'com.unionpay.tsmservice', 'com.vivo.ad', 'com.vivo.easyshare.ad', 'com.vivo.apprecommend', 'com.microsoft.appmanager', 'com.google.android.gms', 'com.android.vending')
        try { $snap = New-RestorePoint -Reason 'globalize-vivo' -Packages $snapPkgs } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
        Invoke-DisplayTweaks -Action 'feed_off' -NoSnapshot
        Invoke-NfcTweak -NoSnapshot
        if (Get-Command -Name 'Invoke-SmartAdCleaner' -ErrorAction SilentlyContinue) {
            [void](Invoke-SmartAdCleaner -Apply -MuteChannels -NoSnapshot)
        }
        Invoke-LinkWindowsTweak -NoSnapshot
        $installed = Get-PackageSet
        $disabled = Get-PackageSet @('-d')
        foreach ($gp in @('com.google.android.gms', 'com.android.vending')) {
            if ($installed.ContainsKey($gp) -and -not $disabled.ContainsKey($gp)) {
                try { [void](Set-ToolDeviceIdle -Package $gp) } catch { }
            }
        }
        Say ''
        Ok 'Базовая глобализация vivo OriginOS (без root) выполнена.'
        Say '  Дополнительно на OriginOS проверьте:'
        Say '   1. Автозапуск и Связанный запуск: .\toolkit.ps1 vivo -Action autostart'
        Say '   2. Выключите «Оптимизацию режима ожидания во сне»: .\toolkit.ps1 vivo -Action battery'
        Say '   3. Добавьте важные приложения на AOD: .\toolkit.ps1 pushboost -Apply -AodWhitelist'
        Say '   4. Для полного Push-Boost (6 пакетов Google, AppOps, сторонние, анти-заморозка): .\toolkit.ps1 pushboost -Apply'
        if ($snap) { Say ('Общая точка отката: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        return
    }
    if (-not $profile.IsColorOs) {
        Warn 'Полная глобализация рассчитана на ColorOS / OxygenOS / Realme UI и vivo OriginOS / FuntouchOS.'
        return
    }
    if (-not $Apply) {
        Head 'Глобализация ColorOS (обзор)'
        $checks = @(
            @{ Name = 'Поиск по точкам';      Ns = 'global'; Key = 'supportIndicatorEntryMenu';   Want = '1' }
            @{ Name = 'Кнопка питания (без Breeno)'; Ns = 'secure'; Key = 'speech_assist_power_wakeup'; Want = '0' }
            @{ Name = 'Проверка APK выкл.';   Ns = 'global'; Key = 'package_verifier_enable';     Want = '0' }
            @{ Name = 'Проверка ADB APK выкл.'; Ns = 'global'; Key = 'verifier_verify_adb_installs'; Want = '0' }
            @{ Name = 'Проверка ColorOS выкл.'; Ns = 'secure'; Key = 'oplus_app_install_check';   Want = '0' }
            @{ Name = 'Приоритет NFC-оплаты'; Ns = 'secure'; Key = 'nfc_payment_foreground';      Want = '1' }
            @{ Name = 'Реклама ColorOS выкл.'; Ns = 'system'; Key = 'oplus_customize_ad_switch';   Want = '0' }
        )
        foreach ($c in $checks) {
            $cur = (Invoke-Sh ('settings get ' + $c.Ns + ' ' + $c.Key) -AllowFail).Trim()
            if ($cur -eq $c.Want) { Ok ('  ' + $c.Name + ' (' + $cur + ')') }
            elseif ($cur -eq 'null' -and -not $profile.IsCn) { Say ('  ' + $c.Name + ': не используется на этой сборке (не требуется)') }
            else { Say ('  ' + $c.Name + ': сейчас ' + $cur + ', нужно ' + $c.Want) }
        }
        $installed = Get-PackageSet
        $idleList = @(Get-DeviceIdleWhitelist)
        foreach ($gp in @('com.google.android.gms', 'com.android.vending')) {
            if ($installed.ContainsKey($gp)) {
                $st = if ($idleList -contains $gp) { 'в Doze whitelist' } else { 'не в Doze whitelist' }
                Say ('  GMS Doze (' + $gp + '): ' + $st)
            }
        }
        Say ''
        Say '  Применить всё разом: .\toolkit.ps1 globalize -Apply'
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'globalize' } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    try { Enable-Gms } catch { Warn ('GMS Doze: ' + $_.Exception.Message) }
    Invoke-ApkCheckTweak
    Invoke-NfcTweak
    Invoke-LinkWindowsTweak
    Invoke-ColorOsAds -Apply
    try { Enable-Search } catch { Warn ('Поиск по точкам: ' + $_.Exception.Message) }
    try { Disable-PowerAssistant } catch { Warn ('Кнопка питания: ' + $_.Exception.Message) }
    Say ''
    Ok 'Базовая глобализация ColorOS (без root) выполнена.'
    Say '  Примечание: для полного Push-Boost (6 пакетов Google, AppOps, сторонние приложения, анти-заморозка) запустите «CN Пуш-буст» (.\toolkit.ps1 pushboost -Apply).'
    if ($snap) { Say ('Общая точка отката: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-LocaleCli {
    param(
        [string[]]$Packages,
        [string]$Lang = 'ru-RU',
        [switch]$Apply
    )
    Ensure-Device
    $props = Get-PropMap
    $sysLocale = [string]$props['persist.sys.locale']
    if (-not $sysLocale) { $sysLocale = [string]$props['ro.product.locale'] }
    $sdk = 0
    [void][int]::TryParse([string]$props['ro.build.version.sdk'], [ref]$sdk)

    Head 'Язык приложений и системы'
    Say ('  Системная локаль: ' + $(if ($sysLocale) { $sysLocale } else { 'не указана' }) + '  (SDK ' + $sdk + ')')
    if ($sdk -gt 0 -and $sdk -lt 33) {
        Warn 'Настройка языка для отдельных приложений (cmd locale) работает начиная с Android 13 (SDK 33).'
        return
    }
    if (-not $Apply) {
        $profile = Get-DeviceProfile -Props $props
        $probe = if ($Packages -and $Packages.Count -gt 0) { $Packages } elseif ($profile.IsVivo) {
            @('com.android.contacts', 'com.android.mms', 'com.bbk.calendar', 'com.vivo.weather', 'com.android.BBKClock', 'com.android.filemanager', 'com.vivo.browser', 'com.vivo.gallery', 'com.bbk.appstore')
        } else {
            @('com.android.contacts', 'com.android.mms', 'com.coloros.calendar', 'com.coloros.weather2', 'com.coloros.alarmclock', 'com.coloros.filemanager', 'com.heytap.browser')
        }
        $installed = Get-PackageSet
        foreach ($p in $probe) {
            if (-not $installed.ContainsKey($p)) { continue }
            $loc = (Invoke-Sh ('cmd locale get-app-locales ' + $p) -AllowFail).Trim()
            Say ('  ' + $p.PadRight(36) + $(if ($loc) { $loc } else { 'системный' }))
        }
        Say ''
        Say '  Задать язык приложению: .\toolkit.ps1 locale -Package com.example.app -Lang ru-RU -Apply'
        return
    }
    if (-not $Packages -or $Packages.Count -eq 0) {
        throw 'Укажите пакеты: .\toolkit.ps1 locale -Package com.example.app -Lang ru-RU -Apply'
    }
    $targetLang = ([string]$Lang).Trim()
    if ($targetLang -notmatch '^[a-z]{2,3}(-[A-Za-z0-9]{2,4})*$') {
        throw 'Недопустимый код языка (пример: ru-RU или en-US).'
    }
    $failed = 0
    foreach ($p in ($Packages | Sort-Object -Unique)) {
        if (-not (Test-PackageName $p)) { Warn ('Пропуск: ' + $p); continue }
        $before = (Invoke-Sh ('cmd locale get-app-locales ' + $p) -AllowFail).Trim()
        $out = (Invoke-Sh ('cmd locale set-app-locales ' + $p + ' --locales ' + $targetLang) -AllowFail).Trim()
        $after = (Invoke-Sh ('cmd locale get-app-locales ' + $p) -AllowFail).Trim()
        if ($after -match [regex]::Escape($targetLang)) {
            Write-Journal 'locale' $p 'Locale' 'ok' '' $p $before $after
            Ok ($p + ' -> ' + $targetLang)
        } else {
            $failed++
            Warn ($p + ' — язык не применился (' + $(if ($out) { $out } else { $after }) + ')')
        }
    }
    if ($failed -gt 0) { Warn ('Не удалось для ' + $failed + ' пакетов (системное приложение может не поддерживать per-app локаль).') }
}

function Invoke-NetCli {
    param(
        [string]$Dns = '',
        [switch]$DnsOff,
        [switch]$NoScan,
        [switch]$Apply
    )
    Ensure-Device
    Head 'Сеть, Private DNS и фоновое сканирование'
    $curMode = (Invoke-Sh 'settings get global private_dns_mode' -AllowFail).Trim()
    $curSpec = (Invoke-Sh 'settings get global private_dns_specifier' -AllowFail).Trim()
    $curWifi = (Invoke-Sh 'settings get global wifi_scan_always_enabled' -AllowFail).Trim()
    $curBle  = (Invoke-Sh 'settings get global ble_scan_always_enabled' -AllowFail).Trim()
    Say ('  Private DNS:         ' + $curMode + $(if ($curSpec -and $curSpec -ne 'null') { ' (' + $curSpec + ')' } else { '' }))
    Say ('  Фоновый поиск Wi-Fi: ' + $curWifi)
    Say ('  Фоновый поиск BLE:   ' + $curBle)

    if (-not $Apply) {
        Say ''
        Say '  Примеры:'
        Say '   .\toolkit.ps1 net -Dns dns.adguard-dns.com -NoScan -Apply'
        Say '   .\toolkit.ps1 net -DnsOff -Apply'
        return
    }
    $items = New-Object System.Collections.Generic.List[object]
    if ($DnsOff) {
        $items.Add(@{ Ns = 'global'; Key = 'private_dns_mode'; Val = 'off' })
    } elseif ($Dns) {
        $hostVal = $Dns.Trim()
        if ($hostVal -eq 'true') { $hostVal = 'dns.adguard-dns.com' }
        if ($hostVal -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z]{2,}$') {
            throw 'Недопустимый адрес DNS-сервера (пример: dns.adguard-dns.com).'
        }
        $items.Add(@{ Ns = 'global'; Key = 'private_dns_mode'; Val = 'hostname' })
        $items.Add(@{ Ns = 'global'; Key = 'private_dns_specifier'; Val = $hostVal })
    }
    if ($NoScan) {
        $items.Add(@{ Ns = 'global'; Key = 'wifi_scan_always_enabled'; Val = '0' })
        $items.Add(@{ Ns = 'global'; Key = 'ble_scan_always_enabled'; Val = '0' })
    }
    if ($items.Count -eq 0) {
        Warn 'Укажите что менять: -Dns <сервер>, -DnsOff или -NoScan.'
        return
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'net' } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
    Set-SettingsSafe $items.ToArray()
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-PairCli {
    param(
        [string]$Address = '',
        [string]$Code = '',
        [string]$Connect = ''
    )
    Initialize-Adb
    Head 'Беспроводная отладка ADB'
    if (-not $Address -and -not $Connect) {
        Say '  На телефоне: Для разработчиков -> Отладка по Wi-Fi.'
        Say '  1. Первое сопряжение (если ещё не привязан ПК):'
        Say '     .\toolkit.ps1 pair -Address 192.168.1.50:37123 -Code 123456 -Connect 192.168.1.50:41234'
        Say '  2. Повторное подключение:'
        Say '     .\toolkit.ps1 pair -Connect 192.168.1.50:41234'
        return
    }
    $addrRx = '^([0-9]{1,3}\.){3}[0-9]{1,3}:[0-9]{1,5}$'
    if ($Address) {
        if ($Address -notmatch $addrRx) { throw 'Неверный формат адреса (нужно IP:PORT, например 192.168.1.50:37123).' }
        if ($Code) {
            if ($Code -notmatch '^[0-9]{4,8}$') { throw 'Код сопряжения должен состоять из цифр.' }
            $pairOut = Invoke-Adb -Arguments @('pair', $Address, $Code) -Timeout 30 -AllowFail
            if ($pairOut -match 'Successfully paired') { Ok $pairOut } else { Warn $pairOut }
        } elseif (-not $Connect) {
            $Connect = $Address
        }
    }
    if ($Connect) {
        if ($Connect -notmatch $addrRx) { throw 'Неверный формат адреса подключения (нужно IP:PORT).' }
        $connOut = Invoke-Adb -Arguments @('connect', $Connect) -Timeout 20 -AllowFail
        if ($connOut -match 'connected to') { Ok $connOut } else { Warn $connOut }
    }
    $devs = @(Get-Devices)
    if ($devs.Count -gt 0) {
        Ok ('Подключено устройств: ' + (($devs | ForEach-Object { $_.Label }) -join '; '))
    } else {
        Warn 'Устройство пока не появилось в списке adb devices.'
    }
}

$script:SensitivePerms = @(
    'android.permission.READ_SMS',
    'android.permission.RECEIVE_SMS',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.READ_CALL_LOG',
    'android.permission.READ_CONTACTS',
    'android.permission.RECORD_AUDIO',
    'android.permission.CAMERA'
)

function Invoke-PermsCli {
    param(
        [string[]]$Packages,
        [string[]]$Permissions,
        [switch]$Revoke,
        [switch]$Apply
    )
    Ensure-Device
    Head 'Аудит опасных разрешений (без удаления пакетов)'
    $dump = Invoke-Sh 'dumpsys package packages' -AllowFail
    if (-not $dump) { throw 'Не удалось прочитать разрешения пакетов.' }
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $targetSet = @{}
    if ($Packages -and $Packages.Count -gt 0) {
        foreach ($p in $Packages) { $targetSet[$p] = $true }
    } else {
        foreach ($r in $rows.Values) {
            if ($r.Installed -and -not $r.Disabled -and $r.Optional) { $targetSet[$r.Package] = $true }
        }
    }
    $permFilter = if ($Permissions -and $Permissions.Count -gt 0) { $Permissions } else { $script:SensitivePerms }

    $found = New-Object System.Collections.Generic.List[object]
    $curPkg = $null
    $inUser0 = $false
    foreach ($line in ($dump -split "`r?`n")) {
        if ($line.Trim() -eq 'Hidden system packages:') { break }
        if ($line -match '^\s*Package \[([^\]]+)\]') {
            $curPkg = $Matches[1]
            $inUser0 = $false
            continue
        }
        if ($line -match '^\s*User (\d+):') {
            $inUser0 = ($Matches[1] -eq '0')
            continue
        }
        if ($inUser0 -and $curPkg -and $targetSet.ContainsKey($curPkg)) {
            foreach ($sp in $permFilter) {
                if ($line -match ([regex]::Escape($sp) + ':\s*granted=true')) {
                    $found.Add([pscustomobject]@{ Package = $curPkg; Permission = $sp })
                }
            }
        }
    }
    if ($found.Count -eq 0) {
        Ok 'У выбранных пакетов не найдено выданных опасных разрешений.'
        return
    }
    foreach ($f in $found) {
        Say ('  ' + $f.Package.PadRight(38) + $f.Permission)
    }
    if (-not ($Revoke -and $Apply)) {
        Say ''
        Say '  Отозвать у пакета: .\toolkit.ps1 perms -Package com.example.app -Revoke -Apply'
        return
    }
    if (-not $Packages -or $Packages.Count -eq 0) {
        throw 'Для отзыва разрешений явно укажите -Package com.example.app.'
    }
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'perms' -Packages $Packages } catch { }
    foreach ($f in $found) {
        $p = $f.Package
        $perm = $f.Permission
        if ($perm -notmatch '^[A-Za-z0-9_.]+$') { continue }
        Invoke-Sh ('pm revoke --user 0 ' + $p + ' ' + $perm) -AllowFail | Out-Null
        $opName = switch ($perm) {
            'android.permission.READ_SMS'               { 'READ_SMS' }
            'android.permission.RECEIVE_SMS'            { 'RECEIVE_SMS' }
            'android.permission.ACCESS_FINE_LOCATION'   { 'FINE_LOCATION' }
            'android.permission.ACCESS_COARSE_LOCATION' { 'COARSE_LOCATION' }
            'android.permission.READ_CALL_LOG'          { 'READ_CALL_LOG' }
            'android.permission.READ_CONTACTS'          { 'READ_CONTACTS' }
            'android.permission.RECORD_AUDIO'           { 'RECORD_AUDIO' }
            'android.permission.CAMERA'                 { 'CAMERA' }
            default                                     { '' }
        }
        if ($opName) {
            try { [void](Set-ToolAppOps -Package $p -Op $opName -Mode 'ignore') } catch { }
        }
        Write-Journal 'perm' $p 'Revoke' 'ok' '' $perm 'granted' 'revoked'
        Ok ($p + ' -/-> ' + $perm)
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}

function Invoke-PostOtaCli {
    param([switch]$Apply)
    Ensure-Device
    Head 'Проверка после обновления прошивки (Post-OTA)'
    $entries = @(Get-JournalEntries)
    $prevRemoved = @{}
    $prevDisabled = @{}
    foreach ($j in $entries) {
        if ($j.event -eq 'verified' -and $j.package) {
            $p = [string]$j.package
            if ($j.action -eq 'Remove') { $prevRemoved[$p] = $true; $prevDisabled.Remove($p) }
            elseif ($j.action -eq 'Disable') { $prevDisabled[$p] = $true; $prevRemoved.Remove($p) }
            elseif ($j.action -eq 'Restore') { $prevRemoved.Remove($p); $prevDisabled.Remove($p) }
        }
    }
    $rows = Invoke-Scan -Quiet
    $steps = New-Object System.Collections.Generic.List[object]
    foreach ($p in (@($prevRemoved.Keys) + @($prevDisabled.Keys) | Sort-Object -Unique)) {
        $row = $rows[$p]
        if (-not $row) { continue }
        if ($row.HardBlock) { continue }
        if ($row.Installed -and -not $row.Disabled) {
            $act = if ($prevRemoved.ContainsKey($p) -and (Test-UninstallAllowed)) { 'Remove' } else { 'Disable' }
            $steps.Add([pscustomobject]@{ Package = $p; Action = $act; Name = $row.Name; Note = 'вернулось после OTA' })
        }
    }
    if ($steps.Count -eq 0) {
        Ok 'Все ранее убранные/отключённые пакеты остались в прежнем состоянии.'
        return
    }
    Warn ('После OTA вернулись пакеты: ' + $steps.Count)
    foreach ($s in $steps) {
        Say (('  ' + (Format-Action $s.Action)).PadRight(20) + $s.Package.PadRight(42) + $s.Name)
    }
    if (-not $Apply) {
        Say ''
        Say '  Повторно применить план: .\toolkit.ps1 post-ota -Apply'
        return
    }
    Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$true -Reason 'post-ota'
}

function Test-ColorGoogleSupported {
    param([switch]$Force)
    $p = Get-DeviceProfile
    if (-not $Force -and $p -and -not ($p.IsColorOs -and $p.IsCn)) {
        return $false
    }
    return $true
}

function Get-ColorGoogleStatus {
    param([switch]$Force)
    Ensure-Device
    $p = Get-DeviceProfile
    $supported = ($Force -or (-not $p) -or ($p.IsColorOs -and $p.IsCn))
    $pkgPath = (Invoke-Sh 'pm path --user 0 dev.evoker.homeholdcts' -AllowFail | Out-String).Trim()
    $installed = ($pkgPath -match '^package:')
    $heySearch = (Invoke-Sh 'pm path --user 0 com.heytap.quicksearchbox' -AllowFail | Out-String).Trim()
    $statusRaw = ''
    if ($installed) {
        $statusRaw = (Invoke-Sh 'content call --uri content://dev.evoker.homeholdcts.desktopsearch --method status' -AllowFail | Out-String).Trim()
    }
    return [pscustomobject]@{
        Supported      = $supported
        Profile        = $p
        Installed      = $installed
        PackagePath    = $pkgPath
        HeyTapPresent  = ($heySearch -match '^package:')
        StatusRaw      = $statusRaw
        AgentRunning   = ($statusRaw -match 'pid=\d+' -and $statusRaw -notmatch 'pid=0\b')
        Enabled        = ($statusRaw -match 'enabled=true')
    }
}

function Set-ColorGoogleToggle {
    param([bool]$Enable)
    $v = if ($Enable) { 'true' } else { 'false' }
    $prefs = '/data/data/dev.evoker.homeholdcts/shared_prefs/home_hold_cts.xml'
    $sed = 'sed -i s/name="desktop_search_google" value="[a-z]*"/name="desktop_search_google" value="' + $v + '"/ ' + $prefs
    [void](Invoke-Sh ('am force-stop dev.evoker.homeholdcts') -AllowFail)
    [void](Invoke-Sh $sed -AllowFail)
    $hasRoot = $false
    try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }
    if ($hasRoot) {
        if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { [void](Invoke-SuShell $sed) }
        else { [void](Invoke-Sh ('su -c "' + $sed + '"') -AllowFail) }
    }
    return $v
}

function Start-ColorGoogleAgent {
    param([switch]$Force)
    Ensure-Device
    if (-not (Test-ColorGoogleSupported -Force:$Force)) {
        Warn 'ColorGoogle предназначен только для китайских прошивок ColorOS 16/17 (OnePlus / OPPO / realme CN с кнопкой Search).'
        return $false
    }
    $u = (Invoke-Sh 'am get-current-user' -AllowFail | Out-String).Trim()
    if ($u -and $u -ne '0') {
        Warn 'Переключите телефон на основной профиль владельца (user 0) и повторите.'
        return $false
    }
    $pkgPath = (Invoke-Sh 'pm path --user 0 dev.evoker.homeholdcts' -AllowFail | Out-String).Trim()
    if ($pkgPath -notmatch 'package:([^\r\n]+)') {
        Warn 'Сначала установите APK ColorGoogle (dev.evoker.homeholdcts) из Каталога или окна ColorGoogle.'
        return $false
    }
    $apkFile = $Matches[1].Trim()
    Head 'Запуск агента ColorGoogle (Desktop Search -> Gemini / Google)'
    [void](Set-ColorGoogleToggle -Enable $true)
    [void](Invoke-Sh 'content call --uri content://dev.evoker.homeholdcts.desktopsearch --method stop' -AllowFail)
    $setsidHelp = (Invoke-Sh 'setsid --help 2>&1' -AllowFail | Out-String)
    $launchPrefix = if ($setsidHelp -match '-d') { 'setsid -d' } elseif ($setsidHelp -match 'new session') { 'setsid' } else { 'nohup' }
    $spawnCmd = 'CLASSPATH="' + $apkFile + '" ' + $launchPrefix + ' app_process / --nice-name=colorgoogle-search dev.evoker.homeholdcts.DesktopSearchAgent </dev/null >/data/local/tmp/colorgoogle-search.log 2>&1 &'
    [void](Invoke-Sh $spawnCmd -Timeout 15 -AllowFail)
    Start-Sleep -Seconds 2
    $out = (Invoke-Sh 'content call --uri content://dev.evoker.homeholdcts.desktopsearch --method status; tail -n 12 /data/local/tmp/colorgoogle-search.log 2>/dev/null || true' -AllowFail | Out-String).Trim()
    foreach ($ln in ($out -split "`r?`n")) {
        if ($ln.Trim()) { Say ('  ' + $ln.Trim()) }
    }
    if ($out -match 'pid=\d+' -or $out -match 'enabled=') {
        Ok 'Агент ColorGoogle запущен [До перезагрузки]. Откройте ColorGoogle -> Desktop search -> Redirect desktop search.'
        return $true
    }
    Warn 'Не удалось подтвердить PID агента — проверьте «Отключить системную оптимизацию» в «Для разработчиков» и лог выше.'
    return $false
}

function Stop-ColorGoogleAgent {
    Ensure-Device
    Head 'Остановка агента ColorGoogle'
    $out = (Invoke-Sh 'content call --uri content://dev.evoker.homeholdcts.desktopsearch --method stop' -AllowFail | Out-String).Trim()
    if ($out) { Say ('  ' + $out) }
    Ok 'Команда остановки агента ColorGoogle отправлена.'
}

function Invoke-ColorGoogleCli {
    param([string]$Action = 'status', [switch]$Force)
    Ensure-Device
    $act = if ($Action) { $Action.Trim().ToLowerInvariant() } else { 'status' }
    if (-not (Test-ColorGoogleSupported -Force:$Force)) {
        Warn 'ColorGoogle доступен только на CN-прошивках ColorOS (OnePlus / OPPO / realme CN). Передайте -Force для принудительной проверки.'
        return
    }
    switch ($act) {
        'start' { [void](Start-ColorGoogleAgent -Force:$Force) }
        'stop'  { Stop-ColorGoogleAgent }
        'on'    { Ok ('Переключатель Gemini: ' + (Set-ColorGoogleToggle -Enable $true) + '. Запустите агент: colorgoogle -Action start') }
        'off'   { Ok ('Переключатель Gemini: ' + (Set-ColorGoogleToggle -Enable $false) + '. Обычный поиск вернётся после перезапуска ColorGoogle.') }
        default {
            $st = Get-ColorGoogleStatus -Force:$Force
            Head 'ColorGoogle (Search рабочего стола -> Gemini / Google)'
            Say ('  ColorGoogle APK (dev.evoker.homeholdcts): ' + $(if ($st.Installed) { 'установлен' } else { 'НЕ установлен' }))
            Say ('  HeyTap Global Search (кнопка Search):     ' + $(if ($st.HeyTapPresent) { 'присутствует' } else { 'отсутствует/скрыт' }))
            Say ('  Статус агента (content call):            ' + $(if ($st.StatusRaw) { $st.StatusRaw } else { 'не отвечает / остановлен' }))
        }
    }
}
