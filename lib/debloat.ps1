# debloat.ps1 - защита, план, удаление, отключение, восстановление.

$script:UninstallRestricted = $false

function Get-CsvRows {
    param($Profile)
    $want = ''
    $isCn = $false
    if ($Profile) {
        $want = [string]$Profile.CsvFamily
        $isCn = [bool]$Profile.IsCn
    }
    $map = @{}
    foreach ($file in @('packages.csv', 'packages-xiaomi.csv', 'packages-vivo.csv')) {
        $path = Get-ConfigFile $file
        if (-not (Test-Path -LiteralPath $path)) { continue }
        foreach ($r in (Import-Csv -LiteralPath $path -Encoding UTF8)) {
            if (-not $r.package) { continue }
            $fam = ''
            if ($r.PSObject.Properties['family']) { $fam = ([string]$r.family).Trim().ToLowerInvariant() }
            if (-not $fam) { $fam = 'any' }
            if ($fam -ne 'any' -and $fam -ne $want) { continue }
            $reg = ''
            if ($r.PSObject.Properties['region']) { $reg = ([string]$r.region).Trim().ToLowerInvariant() }
            if ($reg -and $reg -ne 'any' -and $reg -ne 'cn') { continue }
            if ($reg -eq 'cn' -and -not $isCn) { continue }
            $r | Add-Member -NotePropertyName family -NotePropertyValue $fam -Force
            $r | Add-Member -NotePropertyName region -NotePropertyValue $reg -Force
            $p = [string]$r.package
            if (-not $map.ContainsKey($p)) { $map[$p] = $r; continue }
            $cur = $map[$p]
            if (([string]$cur.family) -eq 'any' -and $fam -ne 'any') { $map[$p] = $r }
        }
    }
    try {
        foreach ($r in (Get-CommunityPackages)) {
            $fam = ([string]$r.family).Trim().ToLowerInvariant()
            if (-not $fam) { $fam = 'any' }
            if ($fam -ne 'any' -and $fam -ne $want) { continue }
            $reg = ([string]$r.region).Trim().ToLowerInvariant()
            if ($reg -eq 'cn' -and -not $isCn) { continue }
            $r | Add-Member -NotePropertyName family -NotePropertyValue $fam -Force
            $r | Add-Member -NotePropertyName region -NotePropertyValue $reg -Force
            $map[[string]$r.package] = $r
        }
    } catch { }
    return @($map.Values)
}

$script:StaticKeep = @{
    'com.android.launcher'              = 'Рабочий стол'
    'com.heytap.quicksearchbox'         = 'Поиск по точкам'
    'com.oppo.quicksearchbox'           = 'Поиск по точкам'
    'com.heytap.cloud'                  = 'Облако OPPO'
    'com.heytap.vip'                    = 'Служба аккаунтов'
    'com.heytap.usercenter'             = 'Центр пользователя'
    'com.heytap.htms'                   = 'HeyTap Mobile Services'
    'com.oplus.account'                 = 'Аккаунт производителя'
    'com.coloros.alarmclock'            = 'Будильник и таймеры'
    'com.coloros.filemanager'           = 'Файловый менеджер'
    'com.coloros.backuprestore'         = 'Резервное копирование'
    'com.finshell.wallet'               = 'Кошелёк'
    'com.unionpay.tsmservice'           = 'Платёжный компонент'
    'com.coloros.familyguard'           = 'Семейные функции'
    'com.oplus.phonemanagerlite'        = 'Управление устройством'
    'com.oplus.consumerIRApp'           = 'ИК-пульт'
    'com.baidu.input_oppo'              = 'Клавиатура Baidu'
    'com.sohu.inputmethod.sogouoem'     = 'Клавиатура Sogou'
    'com.iflytek.inputmethod'           = 'Клавиатура iFlytek'
    'com.bbk.appstore'                  = 'V-Appstore (магазин vivo)'
    'com.bbk.cloud'                     = 'Облако vivo'
    'com.android.BBKClock'              = 'Будильник и таймеры vivo'
    'com.vivo.gallery'                  = 'Галерея vivo'
    'com.vivo.backuprestore'            = 'Резервное копирование vivo'
    'com.vivo.easyshare'                = 'EasyShare (перенос данных vivo)'
    'com.baidu.input_vivo'              = 'Клавиатура Baidu (vivo)'
}

# Пакеты, которые нельзя трогать ни при каких условиях: телефон может не загрузиться.
$script:StaticHardBlock = @{
    'com.android.systemui'              = 'Системный интерфейс: без него нет статус-бара и навигации'
    'com.android.settings'              = 'Настройки системы'
    'com.android.phone'                 = 'Телефония: звонки и сеть'
    'com.android.packageinstaller'      = 'Установка приложений'
    'com.android.providers.settings'    = 'Хранилище настроек'
    'com.google.android.gms'            = 'Сервисы Google: ломается половина приложений'
}

$script:CleanPackages = @{
    'com.coloros.karaoke'               = 'Караоке-эффекты'
    'com.heytap.pictorial'              = 'Журнал обоев экрана блокировки'
    'com.oplus.ovoicemanager.wakeup'    = 'Голосовое пробуждение Breeno'
    'com.oplus.ocar'                    = 'Car Connect'
    'com.heytap.opluscarlink'           = 'CarLink'
    'com.oplus.cardigitalkey'           = 'Цифровой автомобильный ключ'
}

function Get-KeepMap {
    param(
        $Props,
        $Launch
    )
    $keep = @{}
    foreach ($kv in $script:StaticKeep.GetEnumerator()) { $keep[$kv.Key] = $kv.Value }

    $profile = Get-DeviceProfile -Props $Props
    foreach ($q in (Get-DeviceQuirks -Profile $profile)) {
        $keep[$q.Package] = $q.Reason
    }
    try {
        foreach ($kv in (Get-CommunityMap -Kind 'keep').GetEnumerator()) { $keep[$kv.Key] = $kv.Value }
    } catch { }

    if (Get-Command Get-GlobalStockReplacements -ErrorAction SilentlyContinue) {
        try {
            foreach ($x in (Get-GlobalStockReplacements -Profile $profile)) {
                if (-not $x.CnPkg) { continue }
                if ($x.SamePkg) {
                    $keep[[string]$x.CnPkg] = 'Обновляется глобальной версией 1:1 (globalstock) — не удалять и не отключать'
                }
            }
        } catch { }
    } elseif ($profile.IsColorOs) {
        foreach ($p in @(
            'com.coloros.calculator', 'com.coloros.compass2', 'com.coloros.smartsidebar',
            'com.coloros.alarmclock', 'com.coloros.weather2', 'com.coloros.filemanager',
            'com.coloros.soundrecorder', 'com.coloros.note', 'com.coloros.assistantscreen'
        )) {
            $keep[$p] = 'Обновляется глобальной версией 1:1 (globalstock) — не удалять и не отключать'
        }
    }
    return $keep
}

function Get-HardBlockMap {
    param($Profile)
    $hard = @{}
    foreach ($kv in $script:StaticHardBlock.GetEnumerator()) { $hard[$kv.Key] = $kv.Value }

    foreach ($role in @('HOME', 'SMS', 'DIALER', 'BROWSER', 'ASSISTANT')) {
        $out = Invoke-Sh ("cmd role get-role-holders --user 0 android.app.role." + $role) -AllowFail
        foreach ($line in ($out -split "`n")) {
            $t = $line.Trim()
            if (Test-PackageName $t) { $hard[$t] = 'Назначено по умолчанию: ' + $role }
        }
    }

    $ime = (Invoke-Sh 'settings get secure default_input_method').Trim()
    if ($ime -and $ime -ne 'null') {
        $imePkg = ($ime -split '/')[0]
        if (Test-PackageName $imePkg) { $hard[$imePkg] = 'Текущая клавиатура' }
    }

    if (-not $Profile) { $Profile = Get-DeviceProfile }
    foreach ($kv in (Get-FamilyHardBlock -Profile $Profile).GetEnumerator()) { $hard[$kv.Key] = $kv.Value }
    try {
        foreach ($kv in (Get-CommunityMap -Kind 'hardblock').GetEnumerator()) { $hard[$kv.Key] = $kv.Value }
    } catch { }
    return $hard
}

function Test-UninstallAllowed {
    if (-not $script:UninstallRestricted) { return $true }
    return [bool]$script:HasRoot
}

function Get-Eligibility {
    param(
        $Row,
        [switch]$Force
    )
    $canRemove = (Test-UninstallAllowed)
    $actions = New-Object System.Collections.Generic.List[string]
    if ($Row.HardBlock) { return @() }
    if ($Row.Keep -and -not $Force) { return @() }
    if (-not $Row.Installed) {
        if ($Row.System -and $Row.Optional) { $actions.Add('Restore') }
        return $actions.ToArray()
    }
    if ($Row.Disabled) {
        $actions.Add('Restore')
        if ($Row.Optional -and $canRemove) { $actions.Add('Remove') }
        return $actions.ToArray()
    }
    if (-not $Row.Optional) { return @() }
    if ($Row.Preload) {
        if ($canRemove) { $actions.Add('Remove') }
        $actions.Add('Disable')
    } elseif ($Row.System) {
        $actions.Add('Disable')
        if ($canRemove) { $actions.Add('Remove') }
    } else {
        $actions.Add('Disable')
        $actions.Add('Remove')
    }
    return $actions.ToArray()
}

function Get-DefaultAction {
    param($Row)
    if ($Row.HardBlock) { return '' }
    if (-not $Row.Installed) { return 'Restore' }
    if ($Row.Disabled) { return 'Restore' }
    if ($Row.Preload) {
        if (-not (Test-UninstallAllowed)) { return 'Disable' }
        return 'Remove'
    }
    return 'Disable'
}

function Get-RowState {
    param($Row)
    if ($Row.HardBlock) { return 'Запрещено: ' + $Row.HardBlock }
    if ($Row.Keep) { return 'Защищено: ' + $Row.Keep }
    if (-not $Row.Installed) { return 'Уже убрано' }
    if ($Row.Disabled) { return 'Отключено' }
    if ($Row.Preload) { return 'Предзагрузка' }
    if ($Row.System) { return 'Системное' }
    if ($Row.UserApp) { return 'Стороннее' }
    return 'Установлено'
}

function Get-ApkBackupDir {
    param([string]$Package)
    return (Join-Path (Get-DeviceDir) ('apk\' + $Package))
}

function Backup-PackageApk {
    param([string]$Package)
    $out = Invoke-Sh ('pm path ' + $Package) -AllowFail
    $remoteApks = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^package:(/.*\.apk)$') {
            $rp = $Matches[1]
            if (-not $remoteApks.Contains($rp)) { [void]$remoteApks.Add($rp) }
        }
    }
    if ($remoteApks.Count -eq 0) { throw 'не удалось определить путь к APK' }
    $local = Get-ApkBackupDir -Package $Package
    if (-not (Test-Path -LiteralPath $local)) { New-Item -ItemType Directory -Path $local -Force | Out-Null }
    $lastErr = ''
    foreach ($rp in $remoteApks) {
        $fn = [IO.Path]::GetFileName($rp)
        if (-not $fn) { $fn = 'base.apk' }
        $dst = Join-Path $local $fn
        try {
            $pOut = Invoke-Adb -Arguments @('-s', $script:Serial, 'pull', $rp, $dst) -Timeout 300 -AllowFail
            if (-not (Test-Path -LiteralPath $dst) -and $pOut) { $lastErr = ($pOut | Out-String).Trim() }
        } catch {
            $lastErr = $_.Exception.Message
        }
    }
    $files = @(Get-ChildItem -LiteralPath $local -Filter '*.apk' -File -Recurse)
    if ($files.Count -eq 0) {
        if ($lastErr) { throw ('копия APK не сохранилась: ' + $lastErr) }
        throw 'копия APK не сохранилась'
    }
    return $files.FullName
}

function Restore-PackageApk {
    param([string]$Package)
    $local = Get-ApkBackupDir -Package $Package
    if (-not (Test-Path -LiteralPath $local)) { return $false }
    $files = @(Get-ChildItem -LiteralPath $local -Filter '*.apk' -File -Recurse)
    if ($files.Count -eq 0) { return $false }
    $cmdArgs = @('-s', $script:Serial)
    if ($files.Count -eq 1) {
        $cmdArgs += @('install', '-r', $files[0].FullName)
    } else {
        $cmdArgs += @('install-multiple', '-r')
        foreach ($f in $files) { $cmdArgs += $f.FullName }
    }
    $out = Invoke-Adb -Arguments $cmdArgs -Timeout 300 -AllowFail
    return ($out -match 'Success')
}

function Remove-PackageSafe {
    param(
        [string]$Package,
        [bool]$Fallback
    )
    $row = $null
    if ($script:ScanRows) { $row = $script:ScanRows[$Package] }
    $restorable = $true
    if ($row) { $restorable = ([bool]$row.System -or [bool]$row.Preload) }

    if (-not $restorable) {
        try {
            [void](Backup-PackageApk -Package $Package)
            Write-Ui '  копия APK сохранена для отката' 'info'
        } catch {
            if (-not $Fallback) { throw }
            Write-Ui ('  копия APK не сохранилась (' + $_.Exception.Message + '); отключаю вместо удаления') 'warn'
            $out2 = Invoke-Sh ('pm disable-user --user 0 ' + $Package) -AllowFail
            if ($out2 -notmatch 'disabled') { throw $out2 }
            return [pscustomobject]@{ Action = 'Disable'; Result = $out2 }
        }
    }

    if ($script:UninstallRestricted -and $restorable) {
        if ($script:CurrentPlanHasRoot) {
            Write-Ui '  Android 17 + root: удаляю пакет из профиля через su (pm uninstall --user 0)' 'info'
            $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm uninstall -k --user 0 ' + $Package) } else { Invoke-Sh ('su -c "pm uninstall -k --user 0 ' + $Package + '"') -AllowFail }
            if ($suOut -match 'Success') { return [pscustomobject]@{ Action = 'Remove'; Result = 'Success (root)' } }
            Write-Ui ('  удаление через su отклонено (' + (Format-AdbError $suOut) + '); отключаю пакет') 'warn'
            $suDis = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm disable-user --user 0 ' + $Package) } else { Invoke-Sh ('su -c "pm disable-user --user 0 ' + $Package + '"') -AllowFail }
            if ($suDis -match 'disabled') { return [pscustomobject]@{ Action = 'Disable'; Result = $suDis } }
            $suDis2 = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm disable ' + $Package) } else { Invoke-Sh ('su -c "pm disable ' + $Package + '"') -AllowFail }
            if ($suDis2 -match 'disabled') { return [pscustomobject]@{ Action = 'Disable'; Result = $suDis2 } }
        }
        Write-Ui '  Android 17: системные пакеты нельзя удалить без root; отключаю пакет' 'warn'
        $out2 = Invoke-Sh ('pm disable-user --user 0 ' + $Package) -AllowFail
        if ($out2 -notmatch 'disabled') { throw $out2 }
        return [pscustomobject]@{ Action = 'Disable'; Result = $out2 }
    }

    $out = Invoke-Sh ('pm uninstall -k --user 0 ' + $Package) -AllowFail
    if ($out -match 'Success') { return [pscustomobject]@{ Action = 'Remove'; Result = 'Success' } }
    if ($script:CurrentPlanHasRoot) {
        $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm uninstall -k --user 0 ' + $Package) } else { Invoke-Sh ('su -c "pm uninstall -k --user 0 ' + $Package + '"') -AllowFail }
        if ($suOut -match 'Success') { return [pscustomobject]@{ Action = 'Remove'; Result = 'Success (root)' } }
    }
    if (-not $Fallback) { throw $out }
    Write-Ui ('  удаление отклонено: ' + (Format-AdbError $out) + '; пробую отключить') 'warn'
    $out2 = Invoke-Sh ('pm disable-user --user 0 ' + $Package) -AllowFail
    if ($out2 -notmatch 'disabled') { throw $out2 }
    return [pscustomobject]@{ Action = 'Disable'; Result = $out2 }
}

function Get-PlanSteps {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force,
        [switch]$Remove
    )
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }

    $profile = $script:DeviceProfile
    if (-not $profile) { $profile = Get-DeviceProfile }
    $explicit = ($Packages -and $Packages.Count -gt 0)
    if ($profile.Level -in @('unknown', 'custom') -and -not $Force -and -not $explicit) {
        throw ('Прошивка не распознана (' + $profile.LevelLabel + '). Очистка списком отключена: укажите пакеты явно (-Package) или добавьте -Force.')
    }

    $steps = New-Object System.Collections.Generic.List[object]
    $targets = New-Object System.Collections.Generic.List[string]

    if ($explicit) {
        foreach ($p in $Packages) { $targets.Add($p) }
    } else {
        foreach ($row in $rows.Values) {
            if (-not $row.Optional) { continue }
            if (-not $row.Installed) { continue }
            if ($row.Disabled -and -not $Remove -and -not (Test-UninstallAllowed)) { continue }
            if ($Tiers -and $Tiers.Count -gt 0 -and ($Tiers -notcontains $row.Tier)) { continue }
            if (-not $All -and $row.Recommend -ne '1') { continue }
            $targets.Add($row.Package)
        }
    }

    foreach ($p in ($targets | Sort-Object -Unique)) {
        $row = $rows[$p]
        if (-not $row) { continue }
        if ($row.HardBlock) { continue }
        $elig = @(Get-Eligibility -Row $row -Force:($Force -or $explicit))
        if ($elig.Count -eq 0) { continue }
        $action = Get-DefaultAction $row
        if ($Freeze -and ($elig -contains 'Disable')) { $action = 'Disable' }
        elseif ($Remove -and ($elig -contains 'Remove')) { $action = 'Remove' }
        elseif ($row.Disabled -and ($elig -contains 'Remove')) { $action = 'Remove' }
        if ($action -notin $elig) { $action = $elig[0] }
        $note = [string]$row.Note
        if ($script:UninstallRestricted -and ($row.System -or $row.Preload) -and $action -eq 'Disable') {
            $note = 'Android 17 без root: системные пакеты можно только отключить'
        } elseif ($action -eq 'Remove' -and -not ($row.System -or $row.Preload)) {
            $note = 'перед удалением сохранится копия APK'
        } elseif ($action -eq 'Remove' -and $row.Disabled) {
            $note = 'уже отключён — удаляю из профиля'
        } elseif ($profile.IsXiaomi -and $row.System -and $action -eq 'Disable') {
            $note = 'HyperOS может запретить отключение — тогда пакет будет удалён для профиля'
        }
        $steps.Add([pscustomobject]@{
            Package = $p
            Action  = $action
            Name    = $row.Name
            Note    = $note
        })
    }
    return $steps.ToArray()
}

function Invoke-DebloatPlan {
    param(
        [object[]]$Steps,
        [switch]$Apply,
        [switch]$Yes,
        [bool]$Fallback = $true,
        [string]$Reason = 'plan',
        [switch]$NoSnapshot
    )
    if (-not $Steps -or $Steps.Count -eq 0) { Warn 'Нечего делать.'; return }
    Head ('План: ' + $Steps.Count + ' действий')
    foreach ($s in $Steps) {
        $label = if ($s.Package) { [string]$s.Package } else { [string]$s.Name }
        $line = ('  ' + (Format-Action $s.Action)).PadRight(20) + $label.PadRight(44) + [string]$s.Name
        if ($s.Note -and $s.Note -ne [string]$s.Name) { $line += '  (' + $s.Note + ')' }
        Say $line
    }
    if (-not $Apply) {
        Say ''
        Say 'Это пробный режим. Для выполнения добавьте -Apply.'
        return
    }
    if (-not $Yes) {
        $ans = Read-Host 'Выполнить? Введите yes'
        if ($ans -ne 'yes') { Warn 'Отменено.'; return }
    }

    $script:LastPlanSummary = $null
    $lock = Enter-DeviceLock
    try {
        $snap = $null
        $snap = $null
        if (-not $NoSnapshot) {
            $snapFatal = $null
            try {
                $snap = New-RestorePoint -Reason $Reason -Packages @($Steps | ForEach-Object { [string]$_.Package } | Where-Object { $_ })
            } catch {
                $errMsg = $_.Exception.Message
                $friendly = Format-AdbError $errMsg
                Warn ('Не удалось сделать точку восстановления: ' + $friendly)
                if ($errMsg -match 'adb не ответил|did not respond|offline|unauthorized|protocol fault|closed|не найден|not found') {
                    $snapFatal = $friendly
                }
            }
            if ($snapFatal) { throw $snapFatal }
            if ($snap) { Say ('Точка восстановления: ' + $snap.Id) }
        }

        $script:CurrentPlanHasRoot = $false
        try { $script:CurrentPlanHasRoot = [bool](Test-DeviceRoot) } catch { $script:CurrentPlanHasRoot = $false }
        $installed = if ($snap -and $snap.PSObject.Properties['Installed'] -and $snap.Installed) { $snap.Installed } else { Get-PackageSet }
        $disabled  = if ($snap -and $snap.PSObject.Properties['Disabled']  -and $snap.Disabled)  { $snap.Disabled }  else { Get-PackageSet @('-d') }
        $done      = New-Object System.Collections.Generic.List[object]
        $failed    = New-Object System.Collections.Generic.List[object]
        $skipped   = New-Object System.Collections.Generic.List[object]
        $protected = New-Object System.Collections.Generic.List[object]
        $removedLog = Join-Path $script:LogsDir ('removed-' + $script:DeviceHash + '-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.txt')

        foreach ($s in $Steps) {
            $p = [string]$s.Package
            $action = [string]$s.Action
            $label = if ($p) { $p } else { [string]$s.Name }
            if ($action -ne 'Setting' -and -not (Test-PackageName $p)) {
                $failed.Add([pscustomobject]@{ Package = $label; Error = 'Недопустимое имя пакета' })
                Bad ($label + ' — недопустимое имя пакета')
                continue
            }
            Write-Journal 'started' $p $action '' ''
            Write-Ui ((Format-Action $action) + ': ' + $label) 'info'
            $result = ''
            $before = ''
            if ($action -eq 'Remove' -and -not $installed.ContainsKey($p)) {
                Write-Ui '  пакета уже нет в профиле — пропуск' 'info'
                Write-Journal 'skipped' $p $action '' ''
                $skipped.Add($s)
                continue
            }
            try {
                switch ($action) {
                    'Remove' {
                        $r = Remove-PackageSafe -Package $p -Fallback $Fallback
                        $s.Action = $r.Action
                        $action = $r.Action
                        $result = $r.Result
                    }
                    'Disable' {
                        if (-not $installed.ContainsKey($p)) { throw 'Пакет отсутствует в профиле.' }
                        $out = Invoke-Sh ('pm disable-user --user 0 ' + $p) -AllowFail
                        if ($out -match 'disabled') {
                            $result = $out
                        } elseif ($script:CurrentPlanHasRoot) {
                            Write-Ui '  обычный ADB заблокирован (state: default) — применяю через root (su, сохранится и после перезагрузки)' 'info'
                            $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm disable-user --user 0 ' + $p) } else { Invoke-Sh ('su -c "pm disable-user --user 0 ' + $p + '"') -AllowFail }
                            if ($suOut -notmatch 'disabled') {
                                $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm disable ' + $p) } else { Invoke-Sh ('su -c "pm disable ' + $p + '"') -AllowFail }
                            }
                            if ($suOut -match 'disabled') { $result = $suOut }
                            else { throw $(if ($suOut) { $suOut } else { $out }) }
                        } elseif ($Fallback -and (-not $script:UninstallRestricted) -and $out -match 'Cannot disable system packages|SecurityException') {
                            Write-Ui '  отключение запрещено прошивкой; пробую удалить для профиля' 'warn'
                            $r = Remove-PackageSafe -Package $p -Fallback $false
                            $s.Action = $r.Action
                            $action = $r.Action
                            $result = $r.Result
                        } else {
                            throw $out
                        }
                    }
                    'Restore' {
                        if (-not $installed.ContainsKey($p)) {
                            $out = Invoke-Sh ('cmd package install-existing --user 0 ' + $p) -AllowFail
                            if ($out -notmatch 'installed for user' -and $script:CurrentPlanHasRoot) {
                                $out = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('cmd package install-existing --user 0 ' + $p) } else { Invoke-Sh ('su -c "cmd package install-existing --user 0 ' + $p + '"') -AllowFail }
                            }
                            if ($out -notmatch 'installed for user') {
                                if (Restore-PackageApk -Package $p) {
                                    Write-Ui '  восстановлено из сохранённой копии APK' 'info'
                                } else {
                                    throw ($out + ' — автоматически вернуть не удалось, переустановите приложение вручную')
                                }
                            }
                        }
                        $out = Invoke-Sh ('pm enable --user 0 ' + $p) -AllowFail
                        if (($out -match 'unknown package|Exception|Error|default') -and $script:CurrentPlanHasRoot) {
                            $out = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm enable --user 0 ' + $p) } else { Invoke-Sh ('su -c "pm enable --user 0 ' + $p + '"') -AllowFail }
                        }
                        if ($out -match 'unknown package|Exception|Error') { throw $out }
                        $result = 'Restored'
                    }
                    'Setting' {
                        $parts = ([string]$s.Key) -split ' '
                        if ($parts.Count -ne 2 -or $parts[0] -notin @('global', 'secure', 'system')) { throw 'Недопустимый ключ настройки.' }
                        $full = $parts[0] + ' ' + $parts[1]
                        $before = (Invoke-Sh ('settings get ' + $full) -AllowFail).Trim()
                        $value = [string]$s.Value
                        $isDelete = ($value -eq '' -or $value -eq 'null')
                        if ($isDelete) {
                            Invoke-Sh ('settings delete ' + $full) -AllowFail | Out-Null
                        } else {
                            $safeVal = if (Get-Command -Name 'Format-ShSettingValue' -ErrorAction SilentlyContinue) { Format-ShSettingValue $value } elseif ($value -match "[;\s'""&|<>()`$]") { "'" + $value.Replace("'", "'\''") + "'" } else { $value }
                            Invoke-Sh ('settings put ' + $full + ' ' + $safeVal) -AllowFail | Out-Null
                        }
                        $now = (Invoke-Sh ('settings get ' + $full) -AllowFail).Trim()
                        if ($isDelete) {
                            if ($now -notin @('', 'null')) { throw ('Настройка не применилась: ' + $now) }
                        } elseif ($now -ne $value) {
                            throw ('Настройка не применилась: ' + $now)
                        }
                        $result = 'ok'
                        Write-Journal 'settings' '' 'Setting' 'ok' '' $full $before $now
                    }
                    'AppOps' {
                        $op = [string]$s.Key
                        $mode = [string]$s.Value
                        if ($op -notmatch '^[A-Z_]+$' -or $mode -notmatch '^[a-z]+$') { throw 'Недопустимая операция appops.' }
                        $before = Get-AppOpsMode -Package $p -Op $op
                        Invoke-Sh ('cmd appops set ' + $p + ' ' + $op + ' ' + $mode) -AllowFail | Out-Null
                        $now = Get-AppOpsMode -Package $p -Op $op
                        if ($now -ne $mode) { throw ('Режим appops не применился: ' + $now) }
                        $result = 'ok'
                        Write-Journal 'appops' $p 'AppOps' 'ok' '' $op $before $now
                    }
                    'DeviceIdle' {
                        $add = ([string]$s.Key -eq 'add')
                        $before = $(if (@(Get-DeviceIdleWhitelist) -contains $p) { 'true' } else { 'false' })
                        $sign = if ($add) { '+' } else { '-' }
                        Invoke-Sh ('cmd deviceidle whitelist ' + $sign + $p) -AllowFail | Out-Null
                        $present = (@(Get-DeviceIdleWhitelist) -contains $p)
                        if ($add -and -not $present) { throw 'Пакет не попал в белый список.' }
                        if (-not $add -and $present) { throw 'Пакет не убран из белого списка.' }
                        $result = 'ok'
                        Write-Journal 'deviceidle' $p 'DeviceIdle' 'ok' '' '' $before $(if ($present) { 'true' } else { 'false' })
                    }
                    default { throw ('Неизвестное действие: ' + $action) }
                }
                if (-not $action) { continue }
                Write-Journal 'confirmed' $p $action $result ''
                $done.Add($s)
                Ok ($label + ' — ' + (Format-Action $action))
            } catch {
                $errText = $_.Exception.Message
                $isOemProtected = (-not $script:CurrentPlanHasRoot) -and ($errText -match 'new state:\s*default')
                if ($isOemProtected) {
                    Write-Journal 'skipped' $p $action 'default' 'Защищено прошивкой (нужен root)'
                    $protected.Add([pscustomobject]@{ Package = $label; Error = (Format-AdbError $errText) })
                    Say ($label + ' — ' + (T 'пропущено (защищено прошивкой без root)'))
                } else {
                    Write-Journal 'failed' $p $action '' $errText
                    $failed.Add([pscustomobject]@{ Package = $label; Error = (Format-AdbError $errText) })
                    Bad ($label + ' — ' + (Format-AdbError $errText))
                }
            }
        }

        # Проверка результата по фактическому состоянию телефона.
        $installedAfter = Get-PackageSet
        $disabledAfter  = Get-PackageSet @('-d')
        $verified = New-Object System.Collections.Generic.List[object]
        foreach ($s in $done) {
            $p = [string]$s.Package
            $ok = $true
            switch ([string]$s.Action) {
                'Remove'  { $ok = -not $installedAfter.ContainsKey($p) }
                'Disable' { $ok = $disabledAfter.ContainsKey($p) }
                'Restore' { $ok = ($installedAfter.ContainsKey($p) -and -not $disabledAfter.ContainsKey($p)) }
            }
            if ($ok) {
                $verified.Add($s)
                Write-Journal 'verified' $p ([string]$s.Action) 'ok' ''
                if ([string]$s.Action -in @('Remove', 'Disable')) {
                    [IO.File]::AppendAllText($removedLog, $p + "`r`n", (New-Object Text.UTF8Encoding($false)))
                }
            } else {
                $failed.Add([pscustomobject]@{ Package = $p; Error = 'Состояние на телефоне не подтвердилось' })
                Write-Journal 'verify-failed' $p ([string]$s.Action) '' 'Состояние не подтвердилось'
                Bad ($p + ' — состояние не подтвердилось')
            }
        }
        Say ''
        $script:LastPlanSummary = [pscustomobject]@{
            Total     = $Steps.Count
            Verified  = $verified.Count
            Skipped   = $skipped.Count
            Protected = $protected.Count
            Failed    = $failed.Count
        }
        Ok ((T 'Выполнено и проверено: ') + $verified.Count + (T ' из ') + $Steps.Count)
        if ($skipped.Count -gt 0) { Say ((T 'Пропущено (уже отсутствуют): ') + $skipped.Count) }
        if ($protected.Count -gt 0) { Say ((T 'Пропущено (защищено прошивкой без root — это не ошибка): ') + $protected.Count) }
        if ($failed.Count -gt 0) {
            Warn ((T 'Не удалось: ') + $failed.Count)
            foreach ($f in $failed) { Warn ('  ' + $f.Package + ' — ' + $f.Error) }
        }
        if (Test-Path -LiteralPath $removedLog) { Say ('Журнал удаления: ' + $removedLog) }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        Say 'Вернуть всё: .\toolkit.ps1 restore -All'
    } finally {
        $lock.Dispose()
    }
}

function Invoke-Restore {
    param(
        [switch]$All,
        [string[]]$Packages,
        [switch]$Factory
    )
    Ensure-Device
    $steps = New-Object System.Collections.Generic.List[object]
    foreach ($s in @(Get-RevertSteps -All:$All -Packages $Packages)) { $steps.Add($s) }

    if ($Factory) {
        $rows = $script:ScanRows
        if (-not $rows) { $rows = Invoke-Scan -Quiet }
        foreach ($row in $rows.Values) {
            if ($row.System -and -not $row.Installed -and $row.Optional) {
                $steps.Add([pscustomobject]@{ Package = $row.Package; Action = 'Restore'; Name = $row.Name; Note = 'заводское' })
            }
        }
    }

    if ($steps.Count -eq 0) { Warn 'Нечего восстанавливать.'; return }
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    foreach ($s in $steps) {
        if ($s.Package -and $rows[$s.Package]) { $s.Name = $rows[$s.Package].Name }
    }
    Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Reason 'restore'
    if ($script:RevertNotifyHints -and $script:RevertNotifyHints.Count -gt 0) {
        Say ''
        Warn 'Уведомления автоматически не возвращаются — настройте вручную:'
        foreach ($p in ($script:RevertNotifyHints.Keys | Sort-Object)) {
            Say ('  ' + $p + ' — Настройки -> Приложения -> Уведомления')
        }
    }
}

function Invoke-Freeze {
    param(
        [string[]]$Packages,
        [switch]$Enable
    )
    if (-not $Packages -or $Packages.Count -eq 0) { Warn 'Укажите пакеты.'; return }
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $steps = @()
    foreach ($p in $Packages) {
        if (-not (Test-PackageName $p)) { Warn ('Пропуск: ' + $p); continue }
        $name = $p
        if ($rows[$p]) { $name = $rows[$p].Name }
        if ($rows[$p] -and $rows[$p].HardBlock) {
            Warn ($p + ' — запрещено: ' + $rows[$p].HardBlock)
            continue
        }
        $steps += [pscustomobject]@{
            Package = $p
            Action  = $(if ($Enable) { 'Restore' } else { 'Disable' })
            Name    = $name
            Note    = ''
        }
    }
    if ($steps.Count -eq 0) { Warn 'Нечего делать.'; return }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason 'freeze'
}
