# apps.ps1 - каталог приложений, динамическая загрузка без хардкода и замена CN -> Global.

$script:GlobalPackMirror = 'https://github.com/Tsifrokayf/ColorOS-Globalizer/releases/download/v17.0.1.203'
$script:GlobalPackIndexUrl = 'https://raw.githubusercontent.com/Tsifrokayf/ColorOS-Globalizer/main/docs/global_apks_index.json'

function Get-DownloadsDir {
    $dir = Join-Path $script:DataDir 'downloads'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-AppCatalog {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $file = Get-ConfigFile 'catalog.json'
    if (Test-Path -LiteralPath $file) {
        try {
            $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($it in @($j.items)) {
                $list.Add($it)
                if ($it.file) { $seen[[string]$it.file] = $true }
            }
        } catch {
            Warn ('Ошибка чтения catalog.json: ' + $_.Exception.Message)
        }
    }
    $extraIdx = Join-Path $script:DataDir 'global-pack-index.json'
    if (Test-Path -LiteralPath $extraIdx) {
        try {
            $arr = Get-Content -LiteralPath $extraIdx -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($g in @($arr)) {
                $fn = [string]$g.file
                if (-not $fn -or $seen.ContainsKey($fn)) { continue }
                $id = 'pack_' + ([IO.Path]::GetFileNameWithoutExtension($fn) -replace '[^A-Za-z0-9_]+', '_').ToLowerInvariant()
                $list.Add([pscustomobject]@{
                    id           = $id
                    title        = [string]$g.title
                    category     = 'global_pack'
                    package      = [string]$g.package
                    cn_pkg       = [string]$g.cn_pkg
                    safe_keep_cn = ($g.cn_pkg -in @('com.android.contacts', 'com.android.mms'))
                    source_type  = 'globalizer_pack'
                    file         = $fn
                    note         = ('Global ColorOS 17 pack (' + $g.size_mb + ' MB, Tsifrokayf/ColorOS-Globalizer)')
                })
                $seen[$fn] = $true
            }
        } catch { }
    }
    return $list.ToArray()
}

function Update-GlobalPackIndex {
    $dest = Join-Path $script:DataDir 'global-pack-index.json'
    $tmp = $dest + '.part'
    Head 'Обновление индекса Global APK'
    Say ('  Источник: ' + $script:GlobalPackIndexUrl)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $script:GlobalPackIndexUrl -OutFile $tmp -UseBasicParsing -TimeoutSec 30 -Headers @{ 'User-Agent' = 'OnePlus16-Toolkit' }
        $raw = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8
        $arr = $raw | ConvertFrom-Json
        if (-not $arr -or @($arr).Count -eq 0) { throw 'Индекс пуст.' }
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        Ok ('Индекс обновлён: ' + @($arr).Count + ' Global APK (источник: Tsifrokayf/ColorOS-Globalizer)')
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('Не удалось скачать индекс Global APK: ' + $_.Exception.Message)
    }
}

function Resolve-CatalogDownloadUrl {
    param($Item)
    $st = [string]$Item.source_type
    switch ($st) {
        'direct_url' {
            return [string]$Item.url
        }
        'globalizer_pack' {
            $safeName = [IO.Path]::GetFileName([string]$Item.file)
            return ($script:GlobalPackMirror + '/' + [uri]::EscapeDataString($safeName))
        }
        'github_release' {
            $repo = [string]$Item.repo
            if ($repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { throw ('Некорректный репозиторий: ' + $repo) }
            $api = 'https://api.github.com/repos/' + $repo + '/releases/latest'
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $rel = Invoke-RestMethod -Uri $api -TimeoutSec 30 -Headers @{ 'User-Agent' = 'OnePlus16-Toolkit'; 'Accept' = 'application/vnd.github+json' }
            $rx = [string]$Item.asset_regex
            foreach ($a in @($rel.assets)) {
                if (-not $rx -or ([string]$a.name -match $rx)) {
                    return [string]$a.browser_download_url
                }
            }
            throw ('В последнем релизе ' + $repo + ' не найден подходящий файл.')
        }
        default {
            throw ('Неизвестный тип источника: ' + $st)
        }
    }
}

function Get-CatalogFile {
    param(
        $Item,
        [switch]$ForceDownload
    )
    $dir = Get-DownloadsDir
    $safeName = [IO.Path]::GetFileName([string]$Item.file)
    if (-not $safeName) { $safeName = [string]$Item.id + '.apk' }
    $local = Join-Path $dir $safeName
    if (-not $ForceDownload -and (Test-Path -LiteralPath $local)) {
        if ((Get-Item -LiteralPath $local).Length -gt 1024) {
            return $local
        }
    }
    $apkDirLocal = Join-Path $script:ApkDir $safeName
    if (-not $ForceDownload -and (Test-Path -LiteralPath $apkDirLocal)) {
        if ((Get-Item -LiteralPath $apkDirLocal).Length -gt 1024) {
            return $apkDirLocal
        }
    }
    $url = Resolve-CatalogDownloadUrl -Item $Item
    Say ('  Скачиваю ' + $Item.title + ': ' + $url)
    $tmp = $local + '.part'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec 180 -Headers @{ 'User-Agent' = 'OnePlus16-Toolkit' }
        if (-not (Test-Path -LiteralPath $tmp) -or (Get-Item -LiteralPath $tmp).Length -le 1024) {
            throw 'Скачанный файл пустой или повреждён.'
        }
        Move-Item -LiteralPath $tmp -Destination $local -Force
        Ok ('  Сохранён: ' + $local)
        return $local
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('Ошибка скачивания ' + $Item.title + ': ' + $_.Exception.Message)
    }
}

function Install-LocalApkFile {
    param([string]$ApkPath)
    if (-not (Test-Path -LiteralPath $ApkPath)) { throw ('Файл не найден: ' + $ApkPath) }
    $out = Invoke-Adb -Arguments @('-s', $script:Serial, 'install', '-r', '-d', $ApkPath) -Timeout 300 -AllowFail
    if ($out -match 'Success') { return $true }
    throw (Format-AdbError $out)
}

function Invoke-AppsCli {
    param(
        [string[]]$Ids,
        [string]$Category = '',
        [switch]$RefreshPack,
        [switch]$FlashModule,
        [switch]$ForceDownload
    )
    if ($RefreshPack) {
        Update-GlobalPackIndex
        if (-not $Ids -or $Ids.Count -eq 0) { return }
    }
    $catalog = @(Get-AppCatalog)
    if (-not $Ids -or $Ids.Count -eq 0) {
        Head 'Каталог приложений (загрузка без хардкода)'
        $installed = @{}
        try {
            if ($script:Serial -or @(Get-Devices).Count -gt 0) {
                Ensure-Device
                $installed = Get-PackageSet
            }
        } catch { }
        foreach ($it in $catalog) {
            if ($Category -and $it.category -ne $Category) { continue }
            $mark = ' '
            if ($it.package -and $installed.ContainsKey([string]$it.package)) { $mark = '*' }
            Say ('  [' + $mark + '] ' + ([string]$it.id).PadRight(18) + ([string]$it.category).PadRight(12) + ([string]$it.title).PadRight(36) + [string]$it.note)
        }
        Say ''
        Say '  Установить: .\toolkit.ps1 apps -Install shizuku,canta,gboard'
        Say '  Обновить полный список Global APK: .\toolkit.ps1 apps -RefreshPack'
        return
    }

    Ensure-Device
    $map = @{}
    foreach ($it in $catalog) { $map[[string]$it.id] = $it }
    Head 'Установка из каталога'
    $failed = 0
    foreach ($id in ($Ids | Sort-Object -Unique)) {
        $item = $map[$id]
        if (-not $item) {
            $failed++
            Warn ('Неизвестный id в каталоге: ' + $id)
            continue
        }
        if ($item.category -eq 'root_tool') {
            Warn ($item.title + ' — инструмент только для root-устройств.')
        }
        try {
            $file = Get-CatalogFile -Item $item -ForceDownload:$ForceDownload
            if ($item.is_module) {
                if ($FlashModule) {
                    if (-not (Test-DeviceRoot)) { throw 'Для прошивки модуля нужен root (su).' }
                    Install-RootModuleZip -ZipPath $file
                } else {
                    Ok ('Модуль скачан: ' + $file + ' (прошейте через Magisk / KernelSU или добавьте -FlashModule)')
                }
            } else {
                [void](Install-LocalApkFile -ApkPath $file)
                Ok ($item.title + ' установлен')
            }
        } catch {
            $failed++
            Bad ($id + ' — ' + $_.Exception.Message)
        }
    }
    if ($failed -gt 0) { Warn ('Не удалось: ' + $failed) }
}

function Invoke-ReplaceCli {
    param(
        [string[]]$Ids,
        [string]$ApkPath = '',
        [string]$CnPkg = '',
        [switch]$DisableCn,
        [switch]$Apply
    )
    Ensure-Device
    $catalog = @(Get-AppCatalog)
    $map = @{}
    foreach ($it in $catalog) { $map[[string]$it.id] = $it }

    if ($ApkPath) {
        Head 'Установка и замена своим APK'
        if (-not (Test-Path -LiteralPath $ApkPath)) { throw ('APK не найден: ' + $ApkPath) }
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'replace-apk' -Packages $(if ($CnPkg) { @($CnPkg) } else { @() }) } catch { }
        [void](Install-LocalApkFile -ApkPath $ApkPath)
        Ok ('Установлен: ' + [IO.Path]::GetFileName($ApkPath))
        if ($DisableCn -and $CnPkg -and (Test-PackageName $CnPkg)) {
            [void](Invoke-PackageToggleBatch -Packages @($CnPkg) -Action 'Disable' -Reason 'replace-apk' -Note 'заменён на глобальный')
        }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        return
    }

    $targets = @($catalog | Where-Object { $_.category -eq 'global' })
    if (-not $Ids -or $Ids.Count -eq 0) {
        Head 'Замена китайских приложений на глобальные'
        $installed = Get-PackageSet
        $disabled = Get-PackageSet @('-d')
        foreach ($it in $targets) {
            $gState = if ($it.package -and $installed.ContainsKey([string]$it.package)) { 'установлен' } else { 'нет' }
            $cState = if (-not $it.cn_pkg) { '-' } elseif ($disabled.ContainsKey([string]$it.cn_pkg)) { 'откл.' } elseif ($installed.ContainsKey([string]$it.cn_pkg)) { 'вкл.' } else { 'нет' }
            Say ('  ' + ([string]$it.id).PadRight(15) + ([string]$it.title).PadRight(30) + 'Global: ' + $gState.PadRight(12) + 'CN: ' + $cState)
        }
        Say ''
        Say '  Установить и заменить: .\toolkit.ps1 replace -Id gboard,chrome,gcalendar -DisableCn -Apply'
        return
    }

    if (-not $Apply) {
        Head 'План замены CN -> Global'
        foreach ($id in $Ids) {
            $it = $map[$id]
            if (-not $it) { Warn ('Пропуск: неизвестный id ' + $id); continue }
            Say ('  Установить: ' + $it.title + $(if ($DisableCn -and $it.cn_pkg -and -not $it.safe_keep_cn) { ' + отключить ' + $it.cn_pkg } else { '' }))
        }
        Say ''
        Say 'Выполнить: добавьте -Apply'
        return
    }

    $cnList = @($Ids | ForEach-Object { if ($map[$_] -and $map[$_].cn_pkg) { [string]$map[$_].cn_pkg } })
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'replace' -Packages $cnList } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }

    Head 'Выполнение замены CN -> Global'
    $failed = 0
    foreach ($id in ($Ids | Sort-Object -Unique)) {
        $it = $map[$id]
        if (-not $it) { $failed++; Warn ('Неизвестный id: ' + $id); continue }
        try {
            $file = Get-CatalogFile -Item $it
            [void](Install-LocalApkFile -ApkPath $file)
            Ok ($it.title + ' установлен')
            if ($DisableCn -and $it.cn_pkg) {
                if ($it.safe_keep_cn) {
                    Warn ('  ' + $it.cn_pkg + ' оставлен активным, чтобы не сломать системные вызовы/SMS')
                } else {
                    [void](Invoke-PackageToggleBatch -Packages @([string]$it.cn_pkg) -Action 'Disable' -Reason 'replace' -Note ('заменён на ' + $it.title))
                }
            }
            if ($it.role) {
                $roleFull = 'android.app.role.' + $it.role
                Invoke-Sh ('cmd role add-role-holder --user 0 ' + $roleFull + ' ' + $it.package) -AllowFail | Out-Null
            }
        } catch {
            $failed++
            Bad ($id + ' — ' + $_.Exception.Message)
        }
    }
    if ($snap) { Say ('Откатить: .\op16.ps1 restore -Point ' + $snap.Id) }
    if ($failed -gt 0) { Warn ('Не удалось: ' + $failed) }
}
