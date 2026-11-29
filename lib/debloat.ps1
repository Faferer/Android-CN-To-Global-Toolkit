# debloat.ps1 - защита, план, удаление, отключение, восстановление.

function Get-CsvRows {
    $path = Join-Path $script:Root 'packages.csv'
    if (-not (Test-Path -LiteralPath $path)) { throw ('Нет файла ' + $path) }
    return @(Import-Csv -LiteralPath $path)
}

$script:StaticKeep = @{
    'com.android.launcher'              = 'Рабочий стол'
    'com.heytap.quicksearchbox'         = 'Поиск по точкам'
    'com.oppo.quicksearchbox'           = 'Поиск по точкам'
    'com.heytap.market'                 = 'App Market: может открывать ссылки на приложения'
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

    foreach ($role in @('HOME', 'SMS', 'DIALER', 'BROWSER', 'ASSISTANT')) {
        $out = Invoke-Sh ("cmd role get-role-holders --user 0 android.app.role." + $role) -AllowFail
        foreach ($line in ($out -split "`n")) {
            $t = $line.Trim()
            if ($t -match '^[A-Za-z0-9_.]+$') { $keep[$t] = 'Назначено по умолчанию: ' + $role }
        }
    }

    $ime = (Invoke-Sh 'settings get secure default_input_method').Trim()
    if ($ime -and $ime -ne 'null') {
        $imePkg = ($ime -split '/')[0]
        if ($imePkg) { $keep[$imePkg] = 'Текущая клавиатура' }
    }

    if ($Props['ro.product.model'] -eq 'PYB110' -and $Props['ro.build.display.id'] -match '17\.0\.1\.201') {
        $keep['com.heytap.pictorial'] = 'На этой сборке ColorOS отклоняет удаление журнала обоев'
    }
    return $keep
}

function Get-Eligibility {
    param(
        $Row,
        [switch]$Force
    )
    $actions = New-Object System.Collections.Generic.List[string]
    if ($Row.Keep -and -not $Force) { return @() }
    if (-not $Row.Installed) {
        if ($Row.System -and $Row.Optional) { $actions.Add('Restore') }
        return $actions.ToArray()
    }
    if ($Row.Disabled) {
        $actions.Add('Restore')
        if ($Row.Optional) { $actions.Add('Remove') }
        return $actions.ToArray()
    }
    if (-not $Row.Optional) { return @() }
    if ($Row.Factory) {
        $actions.Add('Remove')
        $actions.Add('Disable')
    } elseif ($Row.System) {
        $actions.Add('Disable')
        $actions.Add('Remove')
    } else {
        $actions.Add('Remove')
        $actions.Add('Disable')
    }
    return $actions.ToArray()
}

function Get-DefaultAction {
    param($Row)
    if (-not $Row.Installed) { return 'Restore' }
    if ($Row.Disabled) { return 'Restore' }
    if ($Row.Factory) { return 'Remove' }
    if ($Row.System) { return 'Disable' }
    return 'Remove'
}

function Get-RowState {
    param($Row)
    if ($Row.Keep) { return 'Защищено: ' + $Row.Keep }
    if (-not $Row.Installed) { return 'Уже убрано' }
    if ($Row.Disabled) { return 'Отключено' }
    if ($Row.Factory) { return 'Заводское' }
    if ($Row.System) { return 'Системное' }
    return 'Установлено'
}

function Get-PlanSteps {
    param(
        [string[]]$Tiers,
        [switch]$Recommend,
        [switch]$All,
        [string[]]$Packages,
        [switch]$Freeze,
        [switch]$Force
    )
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $steps = New-Object System.Collections.Generic.List[object]
    $targets = New-Object System.Collections.Generic.List[string]

    if ($Packages -and $Packages.Count -gt 0) {
        foreach ($p in $Packages) { $targets.Add($p) }
    } else {
        foreach ($row in $rows.Values) {
            if (-not $row.Optional) { continue }
            if (-not $row.Installed) { continue }
            if ($Tiers -and $Tiers.Count -gt 0 -and ($Tiers -notcontains $row.Tier)) { continue }
            if (-not $All -and $row.Recommend -ne '1') { continue }
            $targets.Add($row.Package)
        }
    }

    foreach ($p in ($targets | Sort-Object -Unique)) {
        $row = $rows[$p]
        if (-not $row) { continue }
        $elig = @(Get-Eligibility -Row $row -Force:$Force)
        if ($elig.Count -eq 0) { continue }
        $action = ''
        if ($Freeze) {
            if ($elig -contains 'Disable') { $action = 'Disable' } else { $action = $elig[0] }
        } else {
            if ($elig -contains 'Remove') { $action = 'Remove' } else { $action = $elig[0] }
        }
        $steps.Add([pscustomobject]@{
            Package = $p
            Action  = $action
            Name    = $row.Name
            Note    = $row.Note
        })
    }
    return $steps.ToArray()
}

function Invoke-DebloatPlan {
    param(
        [object[]]$Steps,
        [switch]$Apply,
        [switch]$Yes,
        [switch]$Fallback
    )
    if (-not $Steps -or $Steps.Count -eq 0) { Warn 'Нечего делать.'; return }
    Head ('План: ' + $Steps.Count + ' действий')
    foreach ($s in $Steps) {
        Say (('  ' + (Format-Action $s.Action)).PadRight(20) + $s.Package.PadRight(44) + $s.Name)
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

    $lock = Enter-DeviceLock
    try {
        $installed = Get-PackageSet
        $disabled = Get-PackageSet @('-d')
        $done = New-Object System.Collections.Generic.List[object]
        $failed = New-Object System.Collections.Generic.List[object]
        $removedLog = Join-Path $script:LogsDir ('removed-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.txt')

        foreach ($s in $Steps) {
            $p = [string]$s.Package
            if ($p -notmatch '^[A-Za-z0-9_.]+$') {
                $failed.Add([pscustomobject]@{ Package = $p; Error = 'Недопустимое имя пакета' })
                Bad ($p + ' — недопустимое имя пакета')
                continue
            }
            Write-Journal 'started' $p $s.Action '' ''
            Write-Ui ((Format-Action $s.Action) + ': ' + $p) 'info'
            $result = ''
            try {
                switch ($s.Action) {
                    'Remove' {
                        if (-not $installed.ContainsKey($p)) { throw 'Пакет уже отсутствует в профиле.' }
                        $out = Invoke-Sh ('pm uninstall -k --user 0 ' + $p) -AllowFail
                        if ($out -notmatch 'Success') {
                            if ($Fallback) {
                                Write-Ui ('  удаление отклонено: ' + $out + '; пробую отключить') 'warn'
                                $out2 = Invoke-Sh ('pm disable-user --user 0 ' + $p) -AllowFail
                                if ($out2 -match 'disabled') {
                                    $s.Action = 'Disable'
                                    $result = $out2
                                } else {
                                    throw $out
                                }
                            } else {
                                throw $out
                            }
                        } else {
                            $result = 'Success'
                        }
                    }
                    'Disable' {
                        if (-not $installed.ContainsKey($p)) { throw 'Пакет отсутствует в профиле.' }
                        $out = Invoke-Sh ('pm disable-user --user 0 ' + $p) -AllowFail
                        if ($out -notmatch 'disabled') { throw $out }
                        $result = $out
                    }
                    'Restore' {
                        if (-not $installed.ContainsKey($p)) {
                            $out = Invoke-Sh ('cmd package install-existing --user 0 ' + $p) -AllowFail
                            if ($out -notmatch 'installed for user') { throw $out }
                        }
                        $out = Invoke-Sh ('pm enable --user 0 ' + $p) -AllowFail
                        if ($out -match 'unknown package|Exception|Error') { throw $out }
                        $result = 'Restored'
                    }
                    default { throw ('Неизвестное действие: ' + $s.Action) }
                }
                Write-Journal 'confirmed' $p $s.Action $result ''
                $done.Add($s)
                Ok ($p + ' — ' + (Format-Action $s.Action))
            } catch {
                $errText = $_.Exception.Message
                Write-Journal 'failed' $p $s.Action '' $errText
                $failed.Add([pscustomobject]@{ Package = $p; Error = $errText })
                Bad ($p + ' — ' + $errText)
            }
        }

        # Проверка результата по фактическому состоянию телефона.
        $installedAfter = Get-PackageSet
        $disabledAfter = Get-PackageSet @('-d')
        $verified = New-Object System.Collections.Generic.List[object]
        foreach ($s in $done) {
            $p = [string]$s.Package
            $ok = $false
            switch ($s.Action) {
                'Remove'  { $ok = -not $installedAfter.ContainsKey($p) }
                'Disable' { $ok = $disabledAfter.ContainsKey($p) }
                'Restore' { $ok = ($installedAfter.ContainsKey($p) -and -not $disabledAfter.ContainsKey($p)) }
            }
            if ($ok) {
                $verified.Add($s)
                Write-Journal 'verified' $p $s.Action 'ok' ''
                if ($s.Action -in @('Remove', 'Disable')) {
                    [IO.File]::AppendAllText($removedLog, $p + "`r`n", (New-Object Text.UTF8Encoding($false)))
                }
            } else {
                $failed.Add([pscustomobject]@{ Package = $p; Error = 'Состояние на телефоне не подтвердилось' })
                Write-Journal 'verify-failed' $p $s.Action '' 'Состояние не подтвердилось'
                Bad ($p + ' — состояние не подтвердилось')
            }
        }
        Say ''
        Ok ('Выполнено и проверено: ' + $verified.Count + ' из ' + $Steps.Count)
        if ($failed.Count -gt 0) {
            Warn ('Не удалось: ' + $failed.Count)
            foreach ($f in $failed) { Warn ('  ' + $f.Package + ' — ' + $f.Error) }
        }
        if (Test-Path -LiteralPath $removedLog) { Say ('Журнал удаления: ' + $removedLog) }
        Say 'Вернуть: .\op16.ps1 restore -All'
    } finally {
        $lock.Dispose()
    }
}

function Get-RestoreCandidates {
    param(
        [switch]$All,
        [string[]]$Packages,
        [switch]$Factory
    )
    $set = @{}
    if ($Packages -and $Packages.Count -gt 0) {
        foreach ($p in $Packages) { $set[$p] = $true }
    }
    if ($All) {
        if (Test-Path -LiteralPath $script:JournalFile) {
            foreach ($line in (Get-Content -LiteralPath $script:JournalFile -Encoding UTF8)) {
                if (-not $line.Trim()) { continue }
                try {
                    $j = $line | ConvertFrom-Json
                    if ($j.event -eq 'verified' -and $j.action -in @('Remove', 'Disable') -and $j.package) {
                        $set[[string]$j.package] = $true
                    }
                } catch { }
            }
        }
        $logs = @(Get-ChildItem -LiteralPath $script:LogsDir -Filter 'removed-*.txt' -ErrorAction SilentlyContinue)
        foreach ($file in $logs) {
            foreach ($line in (Get-Content -LiteralPath $file.FullName -Encoding UTF8)) {
                $p = $line.Trim()
                if ($p) { $set[$p] = $true }
            }
        }
    }
    if ($Factory) {
        $rows = $script:ScanRows
        if (-not $rows) { $rows = Invoke-Scan -Quiet }
        foreach ($row in $rows.Values) {
            if ($row.System -and -not $row.Installed -and $row.Optional) { $set[$row.Package] = $true }
        }
    }
    return @($set.Keys | Sort-Object)
}

function Invoke-Restore {
    param(
        [switch]$All,
        [string[]]$Packages,
        [switch]$Factory,
        [switch]$Yes
    )
    $list = @(Get-RestoreCandidates -All:$All -Packages $Packages -Factory:$Factory)
    if ($list.Count -eq 0) { Warn 'Нечего восстанавливать.'; return }
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $steps = @()
    foreach ($p in $list) {
        $name = $p
        if ($rows[$p]) { $name = $rows[$p].Name }
        $steps += [pscustomobject]@{ Package = $p; Action = 'Restore'; Name = $name; Note = '' }
    }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes:$true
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
        if ($p -notmatch '^[A-Za-z0-9_.]+$') { Warn ('Пропуск: ' + $p); continue }
        $name = $p
        if ($rows[$p]) { $name = $rows[$p].Name }
        $steps += [pscustomobject]@{
            Package = $p
            Action  = $(if ($Enable) { 'Restore' } else { 'Disable' })
            Name    = $name
            Note    = ''
        }
    }
    Invoke-DebloatPlan -Steps $steps -Apply -Yes:$true
}
