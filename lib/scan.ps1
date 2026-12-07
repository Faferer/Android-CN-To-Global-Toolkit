# scan.ps1 - чтение состояния телефона и построение таблицы пакетов.

function Get-SecondaryUsers {
    $out = Invoke-Sh 'pm list users' -AllowFail
    $users = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match 'UserInfo\{(\d+):([^:}]+):') {
            $id = [int]$Matches[1]
            $name = $Matches[2].Trim()
            if ($id -ne 0) { $users.Add("$name (#$id)") }
        }
    }
    return $users.ToArray()
}

function Invoke-Scan {
    param(
        [switch]$Quiet,
        [switch]$Save
    )
    if (-not $script:Serial) { Select-Device -Serial $script:OptSerial | Out-Null }
    Assert-OwnerProfile

    if (-not $Quiet) { Write-Ui 'Читаю свойства телефона…' 'info' }
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props

    if (-not $Quiet) { Write-Ui 'Читаю списки пакетов…' 'info' }
    $installed = Get-PackageSet
    $system    = Get-PackageSet @('-s', '-u')
    $disabled  = Get-PackageSet @('-d')
    $third     = Get-PackageSet @('-3')
    $paths     = Get-PackagePaths
    $launch    = Get-Launchable

    # Уточнение региона Xiaomi по наличию китайского магазина приложений.
    if ($profile.IsXiaomi -and -not $profile.IsCn -and $installed.ContainsKey('com.xiaomi.market')) {
        $profile.Region = 'cn'
        $profile.IsCn = $true
    }
    $script:DeviceProfile = $profile

    $sdk = 0
    [void][int]::TryParse([string]$props['ro.build.version.sdk'], [ref]$sdk)
    $hasRootScan = $false
    try { $hasRootScan = [bool](Test-DeviceRoot) } catch { $hasRootScan = $false }
    $script:HasRoot = $hasRootScan
    $script:UninstallRestricted = ($sdk -ge 37)
    if ($script:UninstallRestricted -and -not $Quiet) {
        if ($hasRootScan) {
            Write-Ui 'Android 17 + root (su): системные пакеты удаляются из профиля (pm uninstall --user 0), восстановление через install-existing / копию APK.' 'ok'
        } else {
            Write-Ui 'Android 17 без root: системные пакеты только отключаются (state: default может вернуться). Для полного удаления используйте Temp-Root (вкладка Root).' 'warn'
        }
    }

    if (-not $Quiet) { Write-Ui 'Читаю разрешения уведомлений…' 'info' }
    $perm = Get-NotificationPermissions
    $notifDeniedOps = Get-NotificationDeniedAppOps
    if (-not $Quiet) { Write-Ui 'Читаю каналы уведомлений…' 'info' }
    $notifBundle = Get-NotificationStateBundle
    $channels = if ($notifBundle) { $notifBundle.Channels } else { $null }
    $notifBanned = if ($notifBundle) { $notifBundle.Banned } else { @{} }

    if (-not $Quiet) { Write-Ui 'Проверяю роли и клавиатуру…' 'info' }
    $keep = Get-KeepMap -Props $props -Launch $launch
    $hard = Get-HardBlockMap -Profile $profile
    $patterns = @(Get-FamilyHardBlockPatterns -Profile $profile)
    $power = $null
    if ($profile.RomFamily -eq 'coloros') { $power = Get-PowerBinding }

    $csv = @(Get-CsvRows -Profile $profile)
    $csvMap = @{}
    foreach ($r in $csv) { if ($r.package) { $csvMap[$r.package] = $r } }

    $all = @{}
    foreach ($p in $installed.Keys) { $all[$p] = $true }
    foreach ($p in $system.Keys)    { $all[$p] = $true }
    foreach ($p in $csvMap.Keys)    { $all[$p] = $true }
    foreach ($p in $launch.Keys)    { $all[$p] = $true }
    foreach ($p in $paths.Keys)     { $all[$p] = $true }

    if (-not $Quiet) { Write-Ui ('Пакетов в анализе: ' + $all.Count + '. Читаю названия…') 'info' }
    $names = Get-AppNames -Packages @($all.Keys) -Props $props

    $rows = [ordered]@{}
    foreach ($p in ($all.Keys | Sort-Object)) {
        $csvRow = $csvMap[$p]
        $factoryPath = $paths[$p]
        $preload = ($factoryPath -and $factoryPath -match '/del-app/|/preload/|/third-?party/|/customized_apks/')
        $optional = $false
        if ($csvRow) { $optional = $true }
        if ($script:CleanPackages.ContainsKey($p)) { $optional = $true }
        if ($preload -and -not $system.ContainsKey($p)) { $optional = $true }

        $name = $p
        if ($csvRow -and $csvRow.note) { $name = $csvRow.note }
        elseif ($script:CleanPackages.ContainsKey($p)) { $name = $script:CleanPackages[$p] }
        elseif ($names.ContainsKey($p) -and $names[$p]) { $name = $names[$p] }

        $tier = ''
        $recommend = '0'
        $note = ''
        $breaks = ''
        $alt = ''
        $method = ''
        $verifiedOn = ''
        if ($csvRow) {
            $tier = [string]$csvRow.tier
            if ($csvRow.PSObject.Properties['recommend']) { $recommend = [string]$csvRow.recommend }
            $note = [string]$csvRow.note
            if ($csvRow.PSObject.Properties['breaks']) { $breaks = [string]$csvRow.breaks }
            if ($csvRow.PSObject.Properties['alt']) { $alt = [string]$csvRow.alt }
            if ($csvRow.PSObject.Properties['method']) { $method = [string]$csvRow.method }
            if ($csvRow.PSObject.Properties['verified_on']) { $verifiedOn = [string]$csvRow.verified_on }
        } elseif ($script:CleanPackages.ContainsKey($p)) {
            $tier = '2'
            $recommend = '1'
            $note = $script:CleanPackages[$p]
        }

        $hardReason = $hard[$p]
        if (-not $hardReason -and $patterns.Count -gt 0) {
            foreach ($pat in $patterns) {
                if ($p -match $pat) { $hardReason = 'Системный пакет прошивки: трогать нельзя'; break }
            }
        }

        $keepReason = $keep[$p]
        $isVendorRow = ($csvRow -and $csvRow.family -and ([string]$csvRow.family -ne 'any'))
        if (-not $keepReason -and $optional -and $third.ContainsKey($p) -and -not $preload -and -not $isVendorRow) {
            $keepReason = 'Установлено пользователем — только вручную'
        }

        $grantVal = $perm[$p]
        $notifyState = 'unknown'
        if ($grantVal -eq $false -or $notifDeniedOps.ContainsKey($p) -or $notifBanned.ContainsKey($p)) {
            $notifyState = 'denied'
        } elseif ($grantVal -eq $true) {
            $notifyState = 'allowed'
        } elseif ($launch.ContainsKey($p) -and (($channels -and $channels.ContainsKey($p)) -or $notifBundle)) {
            $notifyState = 'allowed'
        }

        $rows[$p] = [pscustomobject]@{
            Package     = $p
            Name        = $name
            System      = $system.ContainsKey($p)
            Installed   = $installed.ContainsKey($p)
            Disabled    = $disabled.ContainsKey($p)
            Factory     = $factoryPath
            Preload     = [bool]$preload
            UserApp     = $third.ContainsKey($p)
            Launchable  = $launch.ContainsKey($p)
            Keep        = $keepReason
            HardBlock   = $hardReason
            Optional    = $optional
            Tier        = $tier
            Recommend   = $recommend
            Note        = $note
            Breaks      = $breaks
            Alt         = $alt
            Method      = $method
            VerifiedOn  = $verifiedOn
            Grant       = $grantVal
            NotifyState = $notifyState
            Cats        = $(if ($channels -and $channels.ContainsKey($p)) { $channels[$p] } else { @{} })
            Power       = $(if ($p -eq 'com.heytap.speechassist') { $power } else { $null })
        }
    }

    $script:ScanRows = $rows
    $script:ScanProps = $props
    $script:SecondaryUsers = @(Get-SecondaryUsers)
    $script:OtaChanged = ''
    if ($script:DeviceHash -and $props['ro.build.display.id']) {
        $buildFile = Join-Path $script:DataDir ('last-build-' + $script:DeviceHash + '.txt')
        $curBuild = [string]$props['ro.build.display.id']
        if (Test-Path -LiteralPath $buildFile) {
            try {
                $prevBuild = (Get-Content -LiteralPath $buildFile -Raw -Encoding UTF8).Trim()
                if ($prevBuild -and $prevBuild -ne $curBuild) {
                    $script:OtaChanged = ($prevBuild + ' -> ' + $curBuild)
                }
            } catch { }
        }
        try { Set-Content -LiteralPath $buildFile -Value $curBuild -Encoding UTF8 } catch { }
    }

    if ($Save) {
        $file = Join-Path $script:ReportsDir ('scan-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.json')
        $export = @($rows.Values | Select-Object Package, Name, System, Installed, Disabled, Preload, UserApp, Launchable, Keep, HardBlock, Optional, Tier, Recommend, Grant, Note)
        ($export | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $file -Encoding UTF8
        Ok ('Снимок сохранён: ' + $file)
    }

    if (-not $Quiet) {
        $total = $rows.Count
        $inst = @($rows.Values | Where-Object Installed).Count
        $opt = @($rows.Values | Where-Object Optional).Count
        $pre = @($rows.Values | Where-Object Preload).Count
        Say ''
        Say ('  Модель: ' + $props['ro.product.model'] + '   Сборка: ' + $props['ro.build.display.id'])
        Say ('  Android: ' + $props['ro.build.version.release'] + '   Ядро: ' + (Invoke-Sh 'uname -r').Trim())
        Write-DeviceProfile $profile
        Say ('  Пакетов: ' + $total + '   В профиле: ' + $inst + '   Предзагрузка: ' + $pre + '   Кандидатов: ' + $opt)
        if ($script:SecondaryUsers -and $script:SecondaryUsers.Count -gt 0) {
            Warn ('  Доп. профили / клоны: ' + ($script:SecondaryUsers -join ', ') + ' (пакеты могут оставаться там)')
        }
        if ($script:OtaChanged) {
            Warn ('  Обнаружено обновление прошивки: ' + $script:OtaChanged + '. Проверьте возврат пакетов: .\toolkit.ps1 post-ota')
        }
    }
    return $rows
}
