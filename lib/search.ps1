# search.ps1 - поиск при свайпе вниз: китайский HeyTap GlobalSearch -> глобальный / Google / выключить.

function Test-LauncherVisible {
    param([string]$Package)
    if (-not $Package) { return $false }
    $out = Invoke-Sh ('cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER ' + $Package) -AllowFail
    return ([string]$out -match [regex]::Escape($Package + '/'))
}

function Get-GlobalSearchState {
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $providers = @()
    $out = Invoke-Sh 'cmd package query-activities --brief -a android.search.action.GLOBAL_SEARCH' -AllowFail
    foreach ($line in ([string]$out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -match '^([a-zA-Z0-9_.]+)/') { $providers += $Matches[1] }
    }
    return [pscustomobject]@{
        Cn = [pscustomobject]@{
            Package   = 'com.heytap.quicksearchbox'
            Installed = $installed.ContainsKey('com.heytap.quicksearchbox')
            Disabled  = $disabled.ContainsKey('com.heytap.quicksearchbox')
        }
        Global = [pscustomobject]@{
            Package   = 'com.oppo.quicksearchbox'
            Installed = $installed.ContainsKey('com.oppo.quicksearchbox')
            Disabled  = $disabled.ContainsKey('com.oppo.quicksearchbox')
        }
        Google = [pscustomobject]@{
            Package   = 'com.google.android.googlequicksearchbox'
            Installed = $installed.ContainsKey('com.google.android.googlequicksearchbox')
            Disabled  = $disabled.ContainsKey('com.google.android.googlequicksearchbox')
        }
        GlobalHasButton = (Test-LauncherVisible 'com.oppo.quicksearchbox')
        Providers = ($providers | Sort-Object -Unique)
    }
}

function Get-GlobalSearchApk {
    $catalog = @(Get-AppCatalog | Where-Object { [string]$_.package -eq 'com.oppo.quicksearchbox' })
    foreach ($it in $catalog) {
        try { return (Get-CatalogFile -Item $it) } catch { }
    }
    return $null
}

function Set-PackageEnabledSafe {
    param([string]$Package, [bool]$Enable, [bool]$HasRoot)
    $cmd = if ($Enable) { 'pm enable --user 0 ' } else { 'pm disable-user --user 0 ' }
    $out = Invoke-Sh ($cmd + $Package) -AllowFail
    $okWord = if ($Enable) { 'enabled' } else { 'disabled' }
    if ($out -match $okWord) { return $true }
    if ($HasRoot) {
        $suOut = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ($cmd + $Package) } else { Invoke-Sh ('su -c "' + $cmd + $Package + '"') -AllowFail }
        if ($suOut -match $okWord) { return $true }
    }
    return $false
}

function Invoke-GlobalSearchCli {
    param(
        [string]$Mode = 'status',
        [switch]$Apply
    )
    Ensure-Device
    $st = Get-GlobalSearchState
    $hasRoot = $false
    try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }

    Head 'Поиск при свайпе вниз (GlobalSearch)'
    foreach ($x in @($st.Cn, $st.Global, $st.Google)) {
        $state = if (-not $x.Installed) { 'нет' } elseif ($x.Disabled) { 'отключён' } else { 'активен' }
        Say ('  ' + $x.Package.PadRight(42) + $state)
    }
    Say ('  Сейчас отвечает на поиск: ' + $(if ($st.Providers.Count -gt 0) { $st.Providers -join ', ' } else { 'никто' }))
    Say ''
    Say '  Режимы:'
    Say '    global — глобальный GlobalSearch (com.oppo.quicksearchbox)'
    Say '    google — Google (com.google.android.googlequicksearchbox)'
    Say '    off    — выключить поиск совсем'
    if (-not $st.GlobalHasButton) {
        Say ''
        Warn 'У глобального GlobalSearch нет кнопки на рабочем столе — при его включении кнопка «Поиск» исчезнет.'
        Say '    На этой прошивке кнопку рисует китайский пакет; без него остаётся только Google (режим google) или отказ от поиска (off).'
        Say '    Компромисс на CN ColorOS 16/17: оставить CN-поиск и включить ColorGoogle (toolkit.cmd colorgoogle -Action start) -> кнопка «Search» откроет Gemini/Google.'
    }

    if ($Mode -eq 'status') {
        Say ''
        Say '  Применить: .\toolkit.ps1 globalsearch -Mode global|google|off -Apply'
        return
    }
    if ($Mode -notin @('global', 'google', 'off')) { throw ('Неизвестный режим: ' + $Mode) }
    if (-not $Apply) {
        Say ''
        Say ('  Выбран режим: ' + $Mode + '. Для выполнения добавьте -Apply.')
        return
    }

    switch ($Mode) {
        'off' {
            if ($st.Cn.Installed -and -not $st.Cn.Disabled) {
                if (Set-PackageEnabledSafe -Package $st.Cn.Package -Enable $false -HasRoot $hasRoot) { Ok 'Китайский поиск отключён' }
                else { Warn 'Не удалось отключить китайский поиск' }
            } else { Ok 'Китайский поиск уже отключён' }
            $after = Get-GlobalSearchState
            if ($st.Google.Installed -and -not $st.Google.Disabled) {
                Ok 'Свайп вниз теперь открывает Google (русский, без китайского)'
            } elseif ($after.Providers.Count -gt 0) {
                Ok ('Свайп вниз теперь открывает: ' + ($after.Providers -join ', '))
            } else {
                Warn 'Отвечать на свайп вниз больше нечему — поставьте Google (режим google).'
            }
        }
        'google' {
            if (-not $st.Google.Installed) {
                Warn 'Приложение Google не установлено — поставьте его (Каталог → Global Google / MicroG).'
                return
            }
            if ($st.Google.Disabled) {
                if (Set-PackageEnabledSafe -Package $st.Google.Package -Enable $true -HasRoot $hasRoot) { Ok 'Google включён' }
            }
            if ($st.Cn.Installed -and -not $st.Cn.Disabled) {
                if (Set-PackageEnabledSafe -Package $st.Cn.Package -Enable $false -HasRoot $hasRoot) { Ok 'Китайский поиск отключён' }
                else { Warn 'Китайский поиск отключить не удалось' }
            }
            Ok 'Теперь на свайп вниз отвечает Google'
        }
        'global' {
            $apk = Get-GlobalSearchApk
            if ($apk) {
                try {
                    $res = Install-LocalApkFile -ApkPath $apk -AllowAlreadyNewer
                    if ('AlreadyNewer' -eq [string]$res) { Warn 'На телефоне уже более новая версия GlobalSearch' }
                    else { Ok 'Глобальный GlobalSearch установлен' }
                    [void](Invoke-Sh 'settings put secure search_global_search_activity com.oppo.quicksearchbox/com.oplus.globalsearch.ui.SearchActivity' -AllowFail)
                } catch {
                    Bad ('Установка GlobalSearch: ' + (Format-AdbError $_.Exception.Message))
                }
            } else {
                Warn 'GlobalSearch.apk не найден (ни в источниках, ни в data\user-apks).'
            }
            $after = Get-GlobalSearchState
            if (-not $after.GlobalHasButton) {
                Warn 'Кнопка «Поиск» на рабочем столе принадлежит китайскому пакету — оставляю его включённым.'
                Warn 'Иначе кнопка исчезнет, а глобальный GlobalSearch её не заменит.'
                Warn 'Если кнопка важнее — используйте режим google (после установки Google) или off (без кнопки).'
            } elseif ($st.Cn.Installed -and -not $st.Cn.Disabled) {
                if (Set-PackageEnabledSafe -Package $st.Cn.Package -Enable $false -HasRoot $hasRoot) { Ok 'Китайский поиск отключён' }
                else { Warn 'Китайский поиск отключить не удалось' }
            }
            $final = Get-GlobalSearchState
            Say ('  Отвечает на поиск: ' + $(if ($final.Providers.Count -gt 0) { $final.Providers -join ', ' } else { 'никто' }))
            Say ('  Кнопка «Поиск» на рабочем столе: ' + $(if ($final.GlobalHasButton) { 'глобальная' } else { 'китайская (оставлена)' }))
        }
    }
}
