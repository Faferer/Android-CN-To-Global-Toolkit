# battery.ps1 - расход и режим «Без ограничений» через экран настроек.

$script:BatteryUiPackages = @('com.android.settings', 'com.iqoo.powersaving', 'com.vivo.fuelsummary', 'com.iqoo.secure')

function Open-BatteryScreen {
    param([string]$Package)
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000',
        '-a', 'android.settings.VIEW_ADVANCED_POWER_USAGE_DETAIL', '-d', ('package:' + $Package))
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'Телефон не открыл экран батареи для этого приложения.' }
    Start-Sleep -Milliseconds 250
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
        [switch]$NoSnapshot,
        [switch]$NoHome,
        $BatteryState = $null
    )
    Ensure-Device
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    if ($null -ne $BatteryState) {
        $curSt = Get-AppBatteryStatus -Package $Package -BatteryState $BatteryState
        if ($curSt -and $curSt.Status -eq 'allowed') {
            Ok ('Уже в режиме «Без ограничений»: ' + $Package)
            return
        }
    }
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

        # ColorOS 17 / Android 15-17 opens directly on the radio-button screen.
        $box = Get-UnrestrictedBox -Xml $xml
        if ($box) {
            $masterRow = Find-UiNode -Xml $xml -Labels $labels
            if ($masterRow) {
                $masterSw = Get-NodeSwitch -Node $masterRow
                if ($masterSw -and [string]$masterSw.GetAttribute('checked') -ne 'true') {
                    Tap-UiNode -Node $masterSw
                    Start-Sleep -Milliseconds 250
                    $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 350
                    $box = Get-UnrestrictedBox -Xml $xml
                }
            }
        } else {
            $bg = Find-UiNode -Xml $xml -Labels $labels -Scroll -Packages $script:BatteryUiPackages
            if (-not $bg) { throw 'Не найден пункт расхода батареи приложения.' }
            Tap-UiNode -Node $bg
            $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 400
            $masterRow = Find-UiNode -Xml $xml -Labels $labels
            if ($masterRow) {
                $masterSw = Get-NodeSwitch -Node $masterRow
                if ($masterSw -and [string]$masterSw.GetAttribute('checked') -ne 'true') {
                    Tap-UiNode -Node $masterSw
                    Start-Sleep -Milliseconds 250
                    $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 3 -RetryDelayMs 350
                }
            }
            $box = Get-UnrestrictedBox -Xml $xml
        }
        if (-not $box) { throw 'У этой версии нет режима «Без ограничений».' }
        if ([string]$box.GetAttribute('checked') -ne 'true') {
            Tap-UiNode -Node $box
            Start-Sleep -Milliseconds 250
        }

        # Fast verification without reopening the screen from scratch.
        $wlOk = (@(Get-DeviceIdleWhitelist) -contains $Package)
        $opOk = ((Get-AppOpsMode -Package $Package -Op 'RUN_ANY_IN_BACKGROUND') -notin @('ignore', 'deny'))
        if (-not ($wlOk -and $opOk)) {
            $xml = Get-UiXml -Packages $script:BatteryUiPackages -Retries 2 -RetryDelayMs 300
            $box = Get-UnrestrictedBox -Xml $xml
            if (-not $box -or [string]$box.GetAttribute('checked') -ne 'true') {
                throw 'Режим «Без ограничений» не подтвердился.'
            }
        }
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
        if (-not $NoHome) {
            Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
            Start-Sleep -Milliseconds 200
        }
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

function Get-BatteryOptimizationReport {
    Ensure-Device
    $prof = Get-DeviceProfile
    $cmd = "echo '@@WS@@'; settings get global wifi_scan_always_enabled; " +
           "echo '@@BS@@'; settings get global ble_scan_always_enabled; " +
           "echo '@@MD@@'; settings get global mobile_data_always_on; " +
           "echo '@@AB@@'; settings get global adaptive_battery_management_enabled; " +
           "echo '@@NR@@'; settings get global network_recommendations_enabled; " +
           "echo '@@LP@@'; settings get global low_power; " +
           "echo '@@MINHZ@@'; settings get system min_refresh_rate; " +
           "echo '@@PEAKHZ@@'; settings get system peak_refresh_rate; " +
           "echo '@@TO@@'; settings get system screen_off_timeout; " +
           "echo '@@BRT@@'; settings get system screen_brightness_mode; " +
           "echo '@@FRZ@@'; device_config get activity_manager_native_boot use_freezer; " +
           "echo '@@FRZG@@'; settings get global cached_apps_freezer"
    $raw = Invoke-Sh $cmd -AllowFail
    $vals = @{}
    $curTag = ''
    foreach ($line in ($raw -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^@@([A-Z]+)@@$') { $curTag = $Matches[1]; continue }
        if ($curTag -and -not $vals.ContainsKey($curTag)) { $vals[$curTag] = $t }
    }
    $state = Get-BatteryStateMap
    $userIdleCount = if ($state -and $state.IdleUser) { $state.IdleUser.Count } else { 0 }
    $restrictedCount = 0
    if ($state -and $state.RestrictedOps) {
        $restrictedCount = $state.RestrictedOps.Count
    }
    $bucketRestricted = 0
    if ($state -and $state.StandbyBuckets) {
        foreach ($kv in $state.StandbyBuckets.GetEnumerator()) {
            if ([int]$kv.Value -eq 45) { $bucketRestricted++ }
        }
    }
    $usage = @()
    try { $usage = @(Get-BatteryUsage | Select-Object -First 3) } catch { $usage = @() }

    $minHzNum = 0.0
    $peakHzNum = 0.0
    [void][double]::TryParse([string]$vals['MINHZ'], [Globalization.NumberStyles]::Any, [Globalization.CultureInfo]::InvariantCulture, [ref]$minHzNum)
    [void][double]::TryParse([string]$vals['PEAKHZ'], [Globalization.NumberStyles]::Any, [Globalization.CultureInfo]::InvariantCulture, [ref]$peakHzNum)
    $timeoutMs = 0
    [void][int]::TryParse([string]$vals['TO'], [ref]$timeoutMs)

    return [pscustomobject]@{
        Profile          = $prof
        WifiScan         = [string]$vals['WS']
        BleScan          = [string]$vals['BS']
        MobileDataOn     = [string]$vals['MD']
        AdaptiveBattery  = [string]$vals['AB']
        NetworkRecs      = [string]$vals['NR']
        LowPower         = [string]$vals['LP']
        MinHz            = [string]$vals['MINHZ']
        MinHzNum         = $minHzNum
        PeakHz           = [string]$vals['PEAKHZ']
        PeakHzNum        = $peakHzNum
        TimeoutMs        = $timeoutMs
        AutoBrightness   = [string]$vals['BRT']
        UseFreezer       = [string]$vals['FRZ']
        CachedAppsFreezer = [string]$vals['FRZG']
        UserIdleCount    = $userIdleCount
        RestrictedOps    = $restrictedCount
        BucketRestricted = $bucketRestricted
        TopUsage         = $usage
    }
}

function Get-BatterySavingTips {
    param($Report)
    $tips = New-Object System.Collections.Generic.List[string]
    if (-not $Report) { return @() }
    if ($Report.WifiScan -eq '1') {
        $tips.Add('Постоянный поиск Wi-Fi включён — отключение (wifi_scan_always_enabled=0) снижает расход в режиме ожидания.')
    }
    if ($Report.BleScan -eq '1') {
        $tips.Add('Постоянный поиск Bluetooth (BLE) включён — отключение экономит заряд, если не нужны метки/маячки.')
    }
    if ($Report.MobileDataOn -eq '1') {
        $tips.Add('Мобильные данные всегда активны при Wi-Fi — отключение экономит радиомодуль (переключение на LTE/5G может стать на 0.5–1 с медленнее).')
    }
    if ($Report.NetworkRecs -eq '1') {
        $tips.Add('Сетевые рекомендации включены (network_recommendations_enabled=1) — отключение убирает лишний фоновый подбор открытых сетей.')
    }
    if ($Report.UseFreezer -eq 'false' -or $Report.CachedAppsFreezer -eq 'disabled') {
        $tips.Add('Заморозка кэша (use_freezer=false) сейчас ВЫКЛЮЧЕНА (обычно после «CN Пуш-буст»). Для максимума автономности её можно включить, но на CN-прошивках это может задерживать пуши.')
    }
    if ($Report.MinHzNum -ge 90) {
        $tips.Add((T 'Зафиксирована повышенная минимальная частота экрана (min_refresh_rate=') + $Report.MinHz + (T ' Гц) — это заметно увеличивает расход экрана по сравнению с адаптивным LTPO.'))
    }
    if ($Report.TimeoutMs -gt 60000) {
        $tips.Add((T 'Таймаут автовыключения экрана ') + [math]::Round($Report.TimeoutMs / 1000) + (T ' с — снижение до 30–60 с экономит самый прожорливый компонент (дисплей).'))
    }
    if ($Report.AutoBrightness -eq '0') {
        $tips.Add('Автояркость выключена — на OLED/AMOLED ручная высокая яркость главный источник расхода.')
    }
    if ($Report.UserIdleCount -gt 15) {
        $tips.Add((T 'В белом списке Doze много пользовательских приложений (') + $Report.UserIdleCount + (T ') — это мешает Deep Doze ночью. Оставьте только мессенджеры, банки и часы/VPN.'))
    }
    $prof = $Report.Profile
    if ($prof -and $prof.IsColorOs) {
        $tips.Add('ColorOS / OnePlus: ограничьте тяжёлые игры, маркетплейсы и соцсети на вкладке «Батарея», включите «Умную зарядку» (или лимит 80%) и проверьте «Потребление энергии -> Оптимизация».')
    } elseif ($prof -and $prof.IsXiaomi) {
        $tips.Add('HyperOS / Xiaomi: в настройках приложений ставьте «Экономия заряда / Ограничение фона» для всего, кроме мессенджеров, отключите MSA/рекламу через «Умная рекламорезка» и проверьте частоту 120 Гц по приложениям.')
    } elseif ($prof -and $prof.IsVivo) {
        $tips.Add('OriginOS / vivo: оставьте «Высокое фоновое энергопотребление» только для критичных программ, для остальных включите стандартную оптимизацию и отключите ненужный автозапуск в iManager.')
    } else {
        $tips.Add('Общее правило: оставьте «Без ограничений» только для мессенджеров, будильников, VPN и часов; для соцсетей, маркетплейсов и игр используйте «Ограничить фон».')
    }
    $tips.Add('Сеть и экран: на OLED используйте тёмную тему, при слабом сигнале 5G переключайтесь на 4G/LTE — модем в поиске сети тратит больше всего заряда в простое.')
    return $tips.ToArray()
}

function Invoke-BatteryOptimize {
    param(
        [switch]$Apply,
        [bool]$WifiScanOff = $true,
        [bool]$BleScanOff = $true,
        [bool]$MobileDataOff = $true,
        [bool]$NetRecOff = $true,
        [bool]$AdaptiveBattery = $true,
        [switch]$FreezeCached,
        [switch]$Timeout60,
        [switch]$AutoRefresh
    )
    Ensure-Device
    $rep = Get-BatteryOptimizationReport
    $prof = $rep.Profile
    $fmtVal = {
        param([string]$v)
        if (-not $v -or $v -eq 'null') { return (T 'по умолчанию / не задано') }
        return $v
    }
    Head ('Аудит и экономия заряда (' + $prof.Model + ')')
    Say ('  Фоновый поиск Wi-Fi (wifi_scan_always_enabled):           ' + (& $fmtVal $rep.WifiScan))
    Say ('  Фоновый поиск BLE (ble_scan_always_enabled):              ' + (& $fmtVal $rep.BleScan))
    Say ('  Мобильные данные на Wi-Fi (mobile_data_always_on):        ' + (& $fmtVal $rep.MobileDataOn))
    Say ('  Адаптивная батарея (adaptive_battery_management_enabled): ' + (& $fmtVal $rep.AdaptiveBattery))
    Say ('  Сетевые рекомендации (network_recommendations_enabled):   ' + (& $fmtVal $rep.NetworkRecs))
    $frzShow = if ($rep.UseFreezer -and $rep.UseFreezer -ne 'null') { $rep.UseFreezer } elseif ($rep.CachedAppsFreezer -and $rep.CachedAppsFreezer -ne 'null') { 'cached_apps_freezer=' + $rep.CachedAppsFreezer } else { (T 'по умолчанию / не задано') }
    Say ('  Заморозка кэша (use_freezer):                             ' + $frzShow)
    Say ('  Частота экрана (min / peak):                              ' + (& $fmtVal $rep.MinHz) + ' / ' + (& $fmtVal $rep.PeakHz))
    if ($rep.TimeoutMs -gt 0) {
        Say ('  Таймаут экрана (screen_off_timeout):                      ' + [math]::Round($rep.TimeoutMs / 1000) + ' c')
    }
    Say ('  Doze whitelist (user-пакеты):                             ' + $rep.UserIdleCount)
    Say ('  Ограничено (appops / bucket restricted):                  ' + $rep.RestrictedOps + ' / ' + $rep.BucketRestricted)

    if ($rep.TopUsage -and $rep.TopUsage.Count -gt 0) {
        Say ''
        Say '  Топ-3 по оценке расхода (Estimated power use, не амперметр):'
        foreach ($u in $rep.TopUsage) {
            Say (('   - {0,6:N1} mAh  {1}' -f $u.Mah, $u.Package))
        }
    }

    $tips = @(Get-BatterySavingTips -Report $rep)
    if ($tips.Count -gt 0) {
        Say ''
        Say '  Советы по экономии заряда:'
        foreach ($tip in $tips) { Say ('   • ' + (T $tip)) }
    }

    if (-not $Apply) {
        Say ''
        Say '  Применить безопасные фоновые твики: .\toolkit.ps1 battery -Optimize -Apply [-FreezeCached] [-Timeout60] [-AutoRefresh]'
        return
    }

    $items = New-Object System.Collections.Generic.List[object]
    if ($WifiScanOff)     { $items.Add(@{ Ns = 'global'; Key = 'wifi_scan_always_enabled'; Val = '0' }) }
    if ($BleScanOff)      { $items.Add(@{ Ns = 'global'; Key = 'ble_scan_always_enabled'; Val = '0' }) }
    if ($MobileDataOff)   { $items.Add(@{ Ns = 'global'; Key = 'mobile_data_always_on'; Val = '0' }) }
    if ($NetRecOff)       { $items.Add(@{ Ns = 'global'; Key = 'network_recommendations_enabled'; Val = '0' }) }
    if ($AdaptiveBattery) { $items.Add(@{ Ns = 'global'; Key = 'adaptive_battery_management_enabled'; Val = '1' }) }
    if ($Timeout60 -and ($rep.TimeoutMs -eq 0 -or $rep.TimeoutMs -gt 60000)) {
        $items.Add(@{ Ns = 'system'; Key = 'screen_off_timeout'; Val = '60000' })
    }

    if ($items.Count -eq 0 -and -not $FreezeCached -and -not $AutoRefresh) {
        Warn 'Не выбран ни один пункт для оптимизации заряда.'
        return
    }

    $snap = $null
    try { $snap = New-RestorePoint -Reason 'battery-opt' } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }

    if ($items.Count -gt 0) {
        Say ''
        Set-SettingsSafe $items.ToArray()
    }
    if ($FreezeCached) {
        Invoke-Sh 'device_config put activity_manager_native_boot use_freezer true' -AllowFail | Out-Null
        $frzAfter = (Invoke-Sh 'device_config get activity_manager_native_boot use_freezer' -AllowFail).Trim()
        if ($frzAfter -eq 'true') {
            Ok '  use_freezer = true (заморозка кэша включена для экономии фона) [Постоянно, проверить после OTA]'
        } else {
            Say '  use_freezer: прошивка не подтвердила изменение (проверьте «Приостановить работу кешированных приложений» в Параметрах разработчика).'
        }
    }
    if ($AutoRefresh) {
        $prevMin = if ($rep.MinHz -and $rep.MinHz -ne 'null') { $rep.MinHz } else { '' }
        Invoke-Sh 'settings delete system min_refresh_rate' -AllowFail | Out-Null
        $afterMin = (Invoke-Sh 'settings get system min_refresh_rate' -AllowFail).Trim()
        if (-not $afterMin -or $afterMin -eq 'null') {
            Write-Journal 'setting' 'system/min_refresh_rate' 'Setting' 'ok' '' 'min_refresh_rate' $prevMin 'null'
            Ok '  system/min_refresh_rate удалён (адаптивная частота / LTPO снова активна) [Постоянно]'
        } else {
            Warn ('  system/min_refresh_rate не сбросился (текущее значение: ' + $afterMin + ').')
        }
    }
    Ok 'Оптимизация экономии заряда завершена.'
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
}
