# shelf.ps1 - левый экран («Экран -1» / Breeno Feed / Quick Glance) в режимах cn / global / off.

function Set-ShelfSpaceFlag {
    param([bool]$Enable, [bool]$HasRoot)
    $v = if ($Enable) { '1' } else { '0' }
    $commands = @(
        ('settings put global assistant_space_enable ' + $v),
        ('settings put system key_com_coloros_assistantscreen ' + $v)
    )
    foreach ($c in $commands) {
        [void](Invoke-Sh $c -AllowFail)
        if ($HasRoot) {
            if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { [void](Invoke-SuShell $c) }
            else { [void](Invoke-Sh ('su -c "' + $c + '"') -AllowFail) }
        }
    }
    Ok ('Флаг левого экрана: assistant_space_enable=' + $v)
}

function Get-ShelfState {
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $pkg = 'com.coloros.assistantscreen'
    $ver = ''
    if ($installed.ContainsKey($pkg)) {
        $out = Invoke-Sh ('dumpsys package ' + $pkg) -AllowFail
        $m = [regex]::Match([string]$out, 'versionName=([0-9.]+)')
        if ($m.Success) { $ver = $m.Groups[1].Value }
    }
    return [pscustomobject]@{
        Package   = $pkg
        Installed = $installed.ContainsKey($pkg)
        Disabled  = $disabled.ContainsKey($pkg)
        Version   = $ver
    }
}

function Get-ShelfGlobalApk {
    $catalog = @(Get-AppCatalog | Where-Object { [string]$_.package -eq 'com.coloros.assistantscreen' })
    foreach ($it in $catalog) {
        try { return (Get-CatalogFile -Item $it) } catch { }
    }
    return $null
}

function Invoke-ShelfCli {
    param(
        [string]$Mode = 'status',
        [switch]$Apply
    )
    Ensure-Device
    $st = Get-ShelfState
    $hasRoot = $false
    try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }

    Head 'Левый экран (Экран -1 / Breeno Feed / Quick Glance)'
    Say ('  Пакет:        ' + $st.Package)
    Say ('  Установлен:   ' + $st.Installed + '   Отключён: ' + $st.Disabled + '   Версия: ' + $(if ($st.Version) { $st.Version } else { '—' }))
    Say ('  Root (su):    ' + $hasRoot)
    Say ''
    Say '  Режимы:'
    Say '    cn      — оставить китайский экран (снять ограничения фона)'
    Say '    global  — поставить глобальный Shelf (AssistantScreen.apk)'
    Say '    off     — убрать экран совсем'

    if ($Mode -eq 'status') {
        Say ''
        Say '  Применить: .\toolkit.ps1 shelf -Mode global|off|cn -Apply'
        return
    }
    if ($Mode -notin @('cn', 'global', 'off')) { throw ('Неизвестный режим: ' + $Mode) }
    if (-not $Apply) {
        Say ''
        Say ('  Выбран режим: ' + $Mode + '. Для выполнения добавьте -Apply.')
        if ($Mode -eq 'global' -and -not $hasRoot) {
            Warn 'Для глобального Shelf нужен Temp-Root: китайская версия новее глобальной (VERSION_DOWNGRADE).'
        }
        return
    }

    switch ($Mode) {
        'off' {
            if ($st.Installed -and -not $st.Disabled) {
                $out = Invoke-Sh ('pm disable-user --user 0 ' + $st.Package) -AllowFail
                if ($out -notmatch 'disabled') {
                    if ($hasRoot) {
                        $out = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm disable-user --user 0 ' + $st.Package) } else { Invoke-Sh ('su -c "pm disable-user --user 0 ' + $st.Package + '"') -AllowFail }
                    }
                }
                if ($out -match 'disabled') { Ok 'Левый экран отключён' } else { Warn ('Отключить не удалось: ' + (Format-AdbError $out)) }
            } else {
                Ok 'Левый экран уже отключён'
            }
            Set-ShelfSpaceFlag -Enable $false -HasRoot $hasRoot
            if (Get-Command Invoke-BreenoCardClean -ErrorAction SilentlyContinue) {
                [void](Invoke-BreenoCardClean -Apply)
            }
        }
        'cn' {
            if ($st.Installed -and $st.Disabled) {
                $out = Invoke-Sh ('pm enable --user 0 ' + $st.Package) -AllowFail
                if ($out -match 'enabled') { Ok 'Китайский левый экран включён' } else { Warn ('Включить не удалось: ' + (Format-AdbError $out)) }
            } else {
                Ok 'Левый экран уже включён (китайский)'
            }
            Set-ShelfSpaceFlag -Enable $true -HasRoot $hasRoot
            try {
                [void](Set-ToolDeviceIdle -Package $st.Package)
                [void](Set-ToolAppOps -Package $st.Package -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
                Ok 'Снято ограничение фона'
            } catch { Warn ('Ограничение фона: ' + (Format-AdbError $_.Exception.Message)) }
        }
        'global' {
            $apk = Get-ShelfGlobalApk
            if (-not $apk) {
                Warn 'Глобальный AssistantScreen.apk не найден ни в одном источнике (apksources).'
                Warn 'Положите APK в data\user-apks или обновите индекс: .\toolkit.ps1 apksources -Refresh'
                return
            }
            $mode = 'unknown'
            if ($hasRoot) {
                $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm uninstall -k --user 0 ' + $st.Package) } else { Invoke-Sh ('su -c "pm uninstall -k --user 0 ' + $st.Package + '"') -AllowFail }
                if ($suOut -match 'Success') { $mode = 'u' }
            }
            $installedOk = $false
            try {
                $res = Install-LocalApkFile -ApkPath $apk -AllowAlreadyNewer
                if ('AlreadyNewer' -eq [string]$res) {
                    Warn 'На телефоне уже стоит более новая системная версия (/product) — глобальный Shelf не встал (VERSION_DOWNGRADE).'
                    Say '  Даже с Temp-Root подмена через bind-mount на CN ColorOS 17 вызывает конфликт подписи/кеша; для отключения ленты используйте shelf -Mode off.'
                } else {
                    $installedOk = $true
                    Ok 'Глобальный Shelf установлен'
                    if ($mode -eq 'u') { Say '  (китайская версия была удалена из профиля перед установкой)' }
                }
            } catch {
                Bad ('Установка глобального Shelf: ' + (Format-AdbError $_.Exception.Message))
                if (-not $hasRoot) { Warn 'Скорее всего нужен Temp-Root: китайская версия новее глобальной.' }
            }
            if (-not $installedOk -and $mode -eq 'u') {
                [void](Invoke-Sh ('pm install-existing ' + $st.Package) -AllowFail)
                Ok 'Восстановлен штатный com.coloros.assistantscreen, чтобы не сломался выбор виджетов рабочего стола.'
            }
        }
    }
}
