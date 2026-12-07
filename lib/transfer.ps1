# transfer.ps1 - Перенос сторонних приложений и данных между телефонами (без root и с root + анти-дубли + детальный разбор ошибок).

function Get-TransferBaseDir {
    $dir = Join-Path $script:DataDir 'transfer'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-TransferMethodDescription {
    param([ValidateSet('rootless', 'rooted')][string]$Method = 'rootless')
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')
    if ($isEn) {
        if ($Method -eq 'rootless') {
            return @(
                'METHOD 1: Both phones WITHOUT ROOT — reinstall APKs cleanly via USB/ADB (RECOMMENDED)'
                ''
                '[+] HOW IT WORKS & WHAT IS TRANSFERRED:'
                '  • Extracts clean .apk / Split-APK packages (outside Google Play) + Android/obb media/game folders.'
                '  • Installs them onto the new phone like a clean batch reinstall — no crashes across HyperOS <-> ColorOS.'
                '  • Skips OEM system apps from the old brand ([OEM]) and Play Store duplicates already on the new phone.'
                ''
                '[-] WHAT IS NOT TRANSFERRED (RE-LOGIN NEEDED):'
                '  • Private app data, logins, tokens and chats inside /data/data (blocked on Android 12+ without root).'
                '  • Tip: On CN ColorOS 17, every brand-new APK triggers Smart Shield ("Install" tap on screen), while updates (-r) pass silently. Uncheck unneeded apps/plugins before Step 2!'
            ) -join "`r`n"
        }
        return @(
            'METHOD 2: FULL TRANSFER WITH ROOT (APK + /data/data logins & app saves)'
            ''
            '[!] WHY THIS IS RISKIER (AND REQUIRES ROOT ON BOTH PHONES):'
            '  1. Working ROOT (su via KernelSU / Magisk / APatch) is required on BOTH phones (old AND new).'
            '  2. Private /data/data (logins, session tokens, databases) is archived locally on your PC in data\transfer\.'
            '  3. Copying /data/data across different Android versions or ROMs (e.g. HyperOS -> ColorOS) often breaks/crashes apps; banks & Mir Pay reset Keystore tokens anyway.'
            '  4. Prefer Method 1 unless both phones share the same ROM/Android and you specifically need offline saves.'
        ) -join "`r`n"
    }
    if ($Method -eq 'rootless') {
        return @(
            'МЕТОД 1: Оба телефона БЕЗ ROOT — чистый перенос APK + OBB по USB/ADB (РЕКОМЕНДУЕТСЯ)'
            ''
            '[+] КАК ЭТО РАБОТАЕТ (С ДАННЫМИ ИЛИ «КАК ЗАНОВО»?):'
            '  • Это переустановка приложений одним списком: переносит чистые .apk / Split-APK (не из Play) и кэш Android/obb.'
            '  • Внутренние данные/логины (/data/data) БЕЗ root НЕ переносятся (Android 12+ блокирует доступ) — в банки и аккаунты нужно войти заново.'
            '  • Зато работает без unlock загрузчика, без потери Play Integrity и без вылетов при переезде Xiaomi/Samsung -> OnePlus!'
            '  • OEM-пакеты старого бренда ([OEM]) снимаются сами; дубли с нового телефона пропускаются. Совет: на CN ColorOS 17 каждый НОВЫЙ APK просит тап «Установить» на экране — снимите галочки с ненужного до Шага 2 (приложения из Play быстрее поставить через Play Маркет).'
        ) -join "`r`n"
    }
    return @(
        'МЕТОД 2: ПОЛНЫЙ ПЕРЕНОС С ROOT (APK + OBB + внутренние данные /data/data)'
        ''
        '[!] ВНИМАНИЕ / КОГДА И ПОЧЕМУ ОПАСНО:'
        '  1. Нужен рабочий ROOT (su: KernelSU / Magisk / APatch) ОБЯЗАТЕЛЬНО НА ОБОИХ ТЕЛЕФОНАХ (и старом, и новом).'
        '  2. Вместе с APK переносятся /data/data (логины, настройки, базы, сохранения) через локальный архив на ПК (data\transfer\).'
        '  3. При переезде между РАЗНЫМИ прошивками (HyperOS -> ColorOS) перенос /data/data часто ломает приложения (разные SELinux/SDK), а банки всё равно сбросят вход из-за смены Keystore.'
        '  4. Используйте Метод 2 только между одинаковыми прошивками/Android; для нового OnePlus 16 выбирайте Метод 1.'
    ) -join "`r`n"
}

function Get-TransferRootState {
    param([string]$Serial = '')
    $s = if ($Serial) { $Serial } else { $script:Serial }
    if (-not $s) {
        return [pscustomobject]@{ HasRoot = $false; Output = 'Устройство не выбрано'; Summary = 'Нет подключения' }
    }
    try {
        $out = (Invoke-Adb -Arguments @('-s', $s, 'shell', 'su -c id') -Timeout 12 -AllowFail).Trim()
        if ($out -match 'uid=0\(root\)') {
            return [pscustomobject]@{ HasRoot = $true; Output = $out; Summary = 'Root (su) подтверждён' }
        }
        if ($out -match 'not found|No such file') {
            return [pscustomobject]@{ HasRoot = $false; Output = $out; Summary = 'su не найден (устройство без root)' }
        }
        return [pscustomobject]@{ HasRoot = $false; Output = $out; Summary = 'Доступ root не предоставлен (проверьте запрос Magisk/KernelSU)' }
    } catch {
        return [pscustomobject]@{ HasRoot = $false; Output = $_.Exception.Message; Summary = ('Ошибка проверки root: ' + $_.Exception.Message) }
    }
}

function Format-TransferInstallError {
    param([string]$RawError)
    $m = [string]$RawError
    if ($m -match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match') {
        return 'Конфликт подписи APK: на новом телефоне уже стоит версия с другой цифровой подписью (удалите старую перед переносом).'
    }
    if ($m -match 'INSTALL_FAILED_VERSION_DOWNGRADE') {
        return 'На новом телефоне уже установлена более новая версия этого приложения (дубль с новым versionCode).'
    }
    if ($m -match 'INSTALL_FAILED_NO_MATCHING_ABIS') {
        return 'Несовместимая архитектура процессора (например, 32-битный armeabi APK на устройстве только с arm64).'
    }
    if ($m -match 'INSTALL_FAILED_OLDER_SDK|INSTALL_FAILED_MIN_SDK') {
        return 'Приложение слишком старое или требует более новую версию Android (конфликт minSdk/targetSdk).'
    }
    if ($m -match 'INSTALL_FAILED_INSUFFICIENT_STORAGE') {
        return 'Недостаточно свободной памяти на новом телефоне.'
    }
    if ($m -match 'INSTALL_FAILED_USER_RESTRICTED|SecurityException') {
        return 'Установка по USB заблокирована прошивкой — включите «Установка через USB» в параметрах разработчика.'
    }
    if ($m -match 'INSTALL_FAILED_MISSING_SPLIT|INSTALL_FAILED_INVALID_APK') {
        return 'Неполный набор Split-APK или повреждённый APK на устройстве-источнике.'
    }
    if ($m -match 'INSTALL_FAILED_DEPRECATED_SDK_VERSION') {
        return 'Android 14+ запретил установку слишком старого APK (низкий targetSdk < 23).'
    }
    return (Format-AdbError $m)
}

function Get-InstalledPackagesWithInfo {
    param([string]$Serial = '')
    $s = if ($Serial) { $Serial } else { $script:Serial }
    $raw = Invoke-Adb -Arguments @('-s', $s, 'shell', 'pm list packages -3 -i') -Timeout 45 -AllowFail
    $map = @{}
    foreach ($line in @($raw -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        # Формат: package:com.example.app  installer=com.android.vending
        if ($t -match '^package:([A-Za-z0-9_.]+)(?:\s+installer=(\S+))?') {
            $pkg = $matches[1]
            $inst = if ($matches[2]) { $matches[2].Trim() } else { 'null' }
            $kind = if ($inst -eq 'com.android.vending') {
                'play_store'
            } elseif ($inst -in @('ru.vk.store', 'com.huawei.appmarket', 'com.heytap.market', 'com.oppo.market', 'com.oplus.appmarket', 'com.xiaomi.market', 'com.xiaomi.mipicks', 'com.xiaomi.discover', 'com.sec.android.app.samsungapps', 'com.vivo.appstore', 'com.bbk.appstore', 'com.looker.droidify', 'org.fdroid.fdroid', 'dev.imranr.obtainium')) {
                'alt_store'
            } else {
                'sideload'
            }
            $map[$pkg] = [pscustomobject]@{
                Package    = $pkg
                Installer  = $inst
                SourceKind = $kind
            }
        }
    }
    return $map
}

function Get-PackageVersionCode {
    param([string]$Serial, [string]$Package)
    $raw = Invoke-Adb -Arguments @('-s', $Serial, 'shell', ('dumpsys package ' + $Package)) -Timeout 20 -AllowFail
    $vCode = 0L
    $vName = ''
    $uid = ''
    if ($raw -match 'versionCode=(\d+)') { $vCode = [long]$matches[1] }
    if ($raw -match 'versionName=([^\s\r\n]+)') { $vName = $matches[1] }
    if ($raw -match 'userId=(\d+)|appId=(\d+)') { $uid = $(if ($matches[1]) { $matches[1] } else { $matches[2] }) }
    return [pscustomobject]@{ VersionCode = $vCode; VersionName = $vName; Uid = $uid }
}

function Get-TransferCandidateApps {
    param(
        [string]$Serial = '',
        [switch]$IncludeAltStores,
        [switch]$IncludePlayStore
    )
    $s = if ($Serial) { $Serial } else { $script:Serial }
    if (-not $s) { throw 'Не выбран телефон-источник.' }
    $pkgMap = Get-InstalledPackagesWithInfo -Serial $s
    $prevSerial = $script:Serial; $script:Serial = $s
    try { $names = Get-AppNames -Packages @($pkgMap.Keys) } catch { $names = @{} } finally { $script:Serial = $prevSerial }
    $list = New-Object System.Collections.Generic.List[object]

    foreach ($pkg in ($pkgMap.Keys | Sort-Object)) {
        $info = $pkgMap[$pkg]
        if ($info.SourceKind -eq 'play_store' -and -not $IncludePlayStore) { continue }
        if ($info.SourceKind -eq 'alt_store' -and -not $IncludeAltStores -and -not $IncludePlayStore) {
            # По умолчанию включаем как sideload, так и сторонние/альтернативные магазины (все НЕ из Play Маркета),
            # если пользователь не попросил обратного; помечаем чётко!
        }
        $isOemPkg = ($pkg -match '^(?:com\.(?:xiaomi|miui|heytap|coloros|oplus|oppo|vivo|bbk|iqoo|samsung|sec)|cn\.wps\.xiaomi)\.') -or
                    ($pkg -eq 'com.android.soundrecorder' -and $info.Installer -in @('com.xiaomi.discover', 'com.xiaomi.mipicks'))
        $sourceLabel = switch ($info.SourceKind) {
            'play_store' { 'Google Play' }
            'alt_store'  { 'Магазин (' + $info.Installer + ')' }
            default      { $(if ($info.Installer -and $info.Installer -ne 'null') { 'APK (' + $info.Installer + ')' } else { 'APK (ручной)' }) }
        }
        if ($isOemPkg) { $sourceLabel += ' [OEM]' }
        $list.Add([pscustomobject]@{
            Selected   = (($info.SourceKind -ne 'play_store') -and (-not $isOemPkg))
            Package    = $pkg
            Title      = $(if ($names.ContainsKey($pkg) -and $names[$pkg]) { $names[$pkg] } else { $pkg })
            Installer  = $info.Installer
            SourceKind = $info.SourceKind
            SourceText = $sourceLabel
            IsOem      = $isOemPkg
        })
    }
    return $list.ToArray()
}

function Export-TransferBundle {
    param(
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string[]]$Packages,
        [ValidateSet('rootless', 'rooted')][string]$Mode = 'rootless',
        [switch]$AcceptedRootRisk,
        [switch]$IncludeObb,
        [string]$BundleDir = ''
    )
    if ($Packages.Count -eq 0) { throw 'Не выбрано ни одного приложения для выгрузки.' }
    $rootCheck = Get-TransferRootState -Serial $Serial
    if ($Mode -eq 'rooted') {
        if (-not $AcceptedRootRisk) {
            throw 'Для режима с ROOT необходимо принять предупреждение о сохранении данных на ПК и рисках совместимости.'
        }
        if (-not $rootCheck.HasRoot) {
            throw ('На телефоне-источнике (' + $Serial + ') НЕ найден root: ' + $rootCheck.Summary + '. Используйте Метод 1 (без root).')
        }
    }

    $dir = if ($BundleDir) { $BundleDir } else { Join-Path (Get-TransferBaseDir) ('bundle_' + (Get-Date -Format 'yyyyMMdd_HHmmss')) }
    $appsDir = Join-Path $dir 'apps'
    $obbDir = Join-Path $dir 'obb'
    $dataDir = Join-Path $dir 'data'
    New-Item -ItemType Directory -Path $appsDir -Force | Out-Null
    if ($IncludeObb) { New-Item -ItemType Directory -Path $obbDir -Force | Out-Null }
    if ($Mode -eq 'rooted') { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }

    $prevSerial = $script:Serial; $script:Serial = $Serial
    try { $names = Get-AppNames -Packages @($Packages) } catch { $names = @{} } finally { $script:Serial = $prevSerial }
    $pkgInfoMap = Get-InstalledPackagesWithInfo -Serial $Serial
    $exported = New-Object System.Collections.Generic.List[object]

    Head ('Выгрузка приложений с ' + $Serial + ' (' + $Mode + ')')
    foreach ($pkg in ($Packages | Sort-Object -Unique)) {
        $title = if ($names.ContainsKey($pkg) -and $names[$pkg]) { $names[$pkg] } else { $pkg }
        $ver = Get-PackageVersionCode -Serial $Serial -Package $pkg
        $inst = if ($pkgInfoMap.ContainsKey($pkg)) { $pkgInfoMap[$pkg].Installer } else { 'null' }
        $itemRec = [ordered]@{
            package      = $pkg
            title        = $title
            installer    = $inst
            versionCode  = $ver.VersionCode
            versionName  = $ver.VersionName
            apkFiles     = @()
            hasObb       = $false
            hasRootData  = $false
            exportStatus = 'OK'
            exportError  = ''
        }

        try {
            $pmOut = Invoke-Adb -Arguments @('-s', $Serial, 'shell', ('pm path ' + $pkg)) -Timeout 20 -AllowFail
            $paths = @($pmOut -split "`r?`n" | Where-Object { $_ -match '^package:(.+)$' } | ForEach-Object { ($_.Trim() -replace '^package:', '').Trim() })
            if ($paths.Count -eq 0) {
                throw 'Не найден путь APK (pm path пуст)'
            }
            $pkgOutDir = Join-Path $appsDir $pkg
            New-Item -ItemType Directory -Path $pkgOutDir -Force | Out-Null
            $pulled = New-Object System.Collections.Generic.List[string]
            foreach ($rp in $paths) {
                $fn = [IO.Path]::GetFileName($rp)
                if (-not $fn) { $fn = 'base.apk' }
                $localFile = Join-Path $pkgOutDir $fn
                $pullOut = Invoke-Adb -Arguments @('-s', $Serial, 'pull', $rp, $localFile) -Timeout 180 -AllowFail
                if (-not (Test-Path -LiteralPath $localFile) -or (Get-Item -LiteralPath $localFile).Length -eq 0) {
                    throw ('Не удалось скачать APK: ' + $rp + ' (' + $pullOut + ')')
                }
                $pulled.Add($fn)
            }
            $itemRec.apkFiles = $pulled.ToArray()

            if ($IncludeObb) {
                $obbChk = Invoke-Adb -Arguments @('-s', $Serial, 'shell', ('ls /sdcard/Android/obb/' + $pkg)) -Timeout 15 -AllowFail
                if ($obbChk -and $obbChk -notmatch 'No such file|Permission denied') {
                    $localObb = Join-Path $obbDir $pkg
                    New-Item -ItemType Directory -Path $localObb -Force | Out-Null
                    Invoke-Adb -Arguments @('-s', $Serial, 'pull', ('/sdcard/Android/obb/' + $pkg), $localObb) -Timeout 300 -AllowFail | Out-Null
                    if (@(Get-ChildItem -LiteralPath $localObb -Filter '*.obb' -File -Recurse -ErrorAction SilentlyContinue).Count -gt 0) {
                        $itemRec.hasObb = $true
                    }
                }
            }

            if ($Mode -eq 'rooted') {
                $remoteTar = '/data/local/tmp/actg_' + ($pkg -replace '[^A-Za-z0-9_.]', '_') + '.tar.gz'
                $tarCmd = 'su -c "tar -czf ' + $remoteTar + ' --exclude=cache --exclude=code_cache -C /data/data ' + $pkg + '"'
                $tarOut = Invoke-Adb -Arguments @('-s', $Serial, 'shell', $tarCmd) -Timeout 120 -AllowFail
                $localTar = Join-Path $dataDir ($pkg + '.tar.gz')
                Invoke-Adb -Arguments @('-s', $Serial, 'pull', $remoteTar, $localTar) -Timeout 180 -AllowFail | Out-Null
                Invoke-Adb -Arguments @('-s', $Serial, 'shell', ('su -c "rm -f ' + $remoteTar + '"')) -Timeout 15 -AllowFail | Out-Null
                if ((Test-Path -LiteralPath $localTar) -and (Get-Item -LiteralPath $localTar).Length -gt 0) {
                    $itemRec.hasRootData = $true
                } else {
                    Warn ('  [!] Root-данные не выгрузились для ' + $pkg + ': ' + $tarOut)
                }
            }

            Ok ('  ' + $title + ' (' + $pkg + ') — выгружено (' + $pulled.Count + ' APK' + $(if ($itemRec.hasRootData) { ' + data' } else { '' }) + ')')
        } catch {
            $itemRec.exportStatus = 'ERROR'
            $itemRec.exportError = $_.Exception.Message
            Bad ('  ' + $title + ' (' + $pkg + ') -> ' + $itemRec.exportError)
        }
        $exported.Add([pscustomobject]$itemRec)
    }

    $manifest = [ordered]@{
        schemaVersion = 1
        createdAt     = (Get-Date).ToString('o')
        toolkitVersion = [string]$script:Version
        mode          = $Mode
        sourceSerial  = $Serial
        apps          = $exported.ToArray()
    }
    $manPath = Join-Path $dir 'manifest.json'
    [IO.File]::WriteAllText($manPath, ($manifest | ConvertTo-Json -Depth 6), [Text.UTF8Encoding]::new($false))
    Ok ('Бандл переноса готов: ' + $dir)
    return [pscustomobject]@{ BundleDir = $dir; ManifestPath = $manPath; Apps = $manifest.apps }
}

function Get-TransferImportPlan {
    param(
        [Parameter(Mandatory = $true)][string]$BundleDir,
        [Parameter(Mandatory = $true)][string]$TargetSerial
    )
    $manPath = Join-Path $BundleDir 'manifest.json'
    if (-not (Test-Path -LiteralPath $manPath)) { throw ('Не найден manifest.json в ' + $BundleDir) }
    $man = Get-Content -LiteralPath $manPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $targetPkgs = Get-InstalledPackagesWithInfo -Serial $TargetSerial
    $plan = New-Object System.Collections.Generic.List[object]

    foreach ($app in @($man.apps)) {
        $pkg = [string]$app.package
        if ($app.exportStatus -ne 'OK' -or @($app.apkFiles).Count -eq 0) {
            $plan.Add([pscustomobject]@{
                Package       = $pkg
                Title         = [string]$app.title
                Action        = 'ExportFailed'
                Reason        = ('Ошибка на этапе выгрузки с источника: ' + [string]$app.exportError)
                TargetVer     = 0L
                SourceVer     = [long]$app.versionCode
                App           = $app
            })
            continue
        }
        if ($targetPkgs.ContainsKey($pkg)) {
            $tInfo = $targetPkgs[$pkg]
            $tVer = Get-PackageVersionCode -Serial $TargetSerial -Package $pkg
            $sVer = [long]$app.versionCode
            if ($tInfo.SourceKind -eq 'play_store') {
                $plan.Add([pscustomobject]@{
                    Package   = $pkg
                    Title     = [string]$app.title
                    Action    = 'SkipPlayStore'
                    Reason    = 'На новом телефоне уже установлено из Google Play (пропущено, чтобы не конфликтовать по подписи).'
                    TargetVer = $tVer.VersionCode
                    SourceVer = $sVer
                    App       = $app
                })
                continue
            }
            if ($tVer.VersionCode -ge $sVer -and $tVer.VersionCode -gt 0) {
                $plan.Add([pscustomobject]@{
                    Package   = $pkg
                    Title     = [string]$app.title
                    Action    = 'SkipDuplicate'
                    Reason    = ('Дубль: уже установлено на новом телефоне (версия ' + $tVer.VersionCode + ' >= ' + $sVer + ').')
                    TargetVer = $tVer.VersionCode
                    SourceVer = $sVer
                    App       = $app
                })
                continue
            }
            $plan.Add([pscustomobject]@{
                Package   = $pkg
                Title     = [string]$app.title
                Action    = 'SkipDuplicate'
                Reason    = 'Уже присутствует на новом телефоне (перенесено встроенным переносом) — пропущено как дубль.'
                TargetVer = $tVer.VersionCode
                SourceVer = $sVer
                App       = $app
            })
            continue
        }
        $plan.Add([pscustomobject]@{
            Package   = $pkg
            Title     = [string]$app.title
            Action    = 'Install'
            Reason    = 'Готово к переносу (на новом телефоне не найдено)'
            TargetVer = 0L
            SourceVer = [long]$app.versionCode
            App       = $app
        })
    }
    return [pscustomobject]@{ Manifest = $man; Plan = $plan.ToArray() }
}

function Import-TransferBundle {
    param(
        [Parameter(Mandatory = $true)][string]$BundleDir,
        [Parameter(Mandatory = $true)][string]$TargetSerial,
        [switch]$RestoreRootData,
        [switch]$AcceptedRootRisk
    )
    $planObj = Get-TransferImportPlan -BundleDir $BundleDir -TargetSerial $TargetSerial
    $man = $planObj.Manifest
    if ($RestoreRootData -or ([string]$man.mode -eq 'rooted')) {
        if (-not $AcceptedRootRisk) {
            throw 'Для восстановления root-данных (/data/data) необходимо подтвердить условия и риски.'
        }
        $tRoot = Get-TransferRootState -Serial $TargetSerial
        if (-not $tRoot.HasRoot) {
            throw ('На новом телефоне (' + $TargetSerial + ') НЕТ root: ' + $tRoot.Summary + '. Перенос /data/data заблокирован для защиты системы; переключитесь на Метод 1 (только APK/OBB).')
        }
    }

    Head ('Перенос на устройство ' + $TargetSerial + ' (' + $planObj.Plan.Count + ' позиций)')
    Say '  Примечание: если на экране телефона появится окно «Установить», «Install Google Services» или Smart Shield — нажмите подтверждение вручную (тулкит не нажимает системные кнопки на экране сам).'
    $results = New-Object System.Collections.Generic.List[object]

    foreach ($row in $planObj.Plan) {
        $pkg = $row.Package
        $title = $row.Title
        if ($row.Action -ne 'Install') {
            $status = switch ($row.Action) {
                'SkipDuplicate'  { 'Пропущено (дубль)' }
                'SkipPlayStore'  { 'Пропущено (Play)' }
                'ExportFailed'   { 'Ошибка выгрузки' }
                default          { 'Пропущено' }
            }
            Warn ('  [Пропуск] ' + $title + ' (' + $pkg + ') — ' + $row.Reason)
            $results.Add([pscustomobject]@{ Package = $pkg; Title = $title; Kind = '-'; Status = $status; Reason = $row.Reason })
            continue
        }

        $pkgApkDir = Join-Path (Join-Path $BundleDir 'apps') $pkg
        $kind = if (@($row.App.apkFiles).Count -gt 1) { 'Split APK (' + @($row.App.apkFiles).Count + ')' } else { 'APK' }
        try {
            $res = Install-LocalPackageBundle -Path $pkgApkDir -Serial $TargetSerial -NoDowngrade
            # Копируем OBB при наличии
            $localObb = Join-Path (Join-Path $BundleDir 'obb') $pkg
            if ($row.App.hasObb -and (Test-Path -LiteralPath $localObb)) {
                $remoteObb = '/sdcard/Android/obb/' + $pkg
                Invoke-Adb -Arguments @('-s', $TargetSerial, 'shell', ('mkdir -p ' + $remoteObb)) -AllowFail | Out-Null
                foreach ($f in @(Get-ChildItem -LiteralPath $localObb -Filter '*.obb' -File -Recurse)) {
                    Invoke-Adb -Arguments @('-s', $TargetSerial, 'push', $f.FullName, ($remoteObb + '/' + $f.Name)) -Timeout 300 -AllowFail | Out-Null
                }
                $kind += ' + OBB'
            }
            # Восстановление /data/data (только при root + AcceptedRootRisk)
            $localTar = Join-Path (Join-Path $BundleDir 'data') ($pkg + '.tar.gz')
            if ($RestoreRootData -and $row.App.hasRootData -and (Test-Path -LiteralPath $localTar)) {
                $remoteTar = '/data/local/tmp/actg_in_' + ($pkg -replace '[^A-Za-z0-9_.]', '_') + '.tar.gz'
                Invoke-Adb -Arguments @('-s', $TargetSerial, 'push', $localTar, $remoteTar) -Timeout 180 | Out-Null
                $verNew = Get-PackageVersionCode -Serial $TargetSerial -Package $pkg
                $chownCmd = if ($verNew.Uid) { 'chown -R ' + $verNew.Uid + ':' + $verNew.Uid + ' /data/data/' + $pkg + ' && ' } else { '' }
                $restoreCmd = 'su -c "am force-stop ' + $pkg + ' && tar -xzf ' + $remoteTar + ' -C /data/data && ' + $chownCmd + 'restorecon -RF /data/data/' + $pkg + '; rm -f ' + $remoteTar + '"'
                Invoke-Adb -Arguments @('-s', $TargetSerial, 'shell', $restoreCmd) -Timeout 120 -AllowFail | Out-Null
                $kind += ' + RootData'
            }
            Ok ('  [OK] ' + $title + ' (' + $pkg + ') [' + $kind + ']')
            $results.Add([pscustomobject]@{ Package = $pkg; Title = $title; Kind = $kind; Status = 'Перенесено'; Reason = 'Установлено успешно' })
        } catch {
            $errMsg = Format-TransferInstallError $_.Exception.Message
            Bad ('  [Ошибка] ' + $title + ' (' + $pkg + ') -> ' + $errMsg)
            $results.Add([pscustomobject]@{ Package = $pkg; Title = $title; Kind = $kind; Status = 'Ошибка'; Reason = $errMsg })
        }
    }

    if (-not (Test-Path -LiteralPath $script:ReportsDir)) { New-Item -ItemType Directory -Path $script:ReportsDir -Force | Out-Null }
    $repPath = Join-Path $script:ReportsDir ('transfer_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.txt')
    $repLines = @('=== Отчёт переноса Android CN-to-Global Toolkit ' + $script:Version + ' ===', ('Устройство-приёмник: ' + $TargetSerial), ('Бандл: ' + $BundleDir), '')
    foreach ($r in $results) {
        $repLines += ('[' + $r.Status + '] ' + $r.Title + ' (' + $r.Package + ') [' + $r.Kind + '] :: ' + $r.Reason)
    }
    [IO.File]::WriteAllLines($repPath, $repLines, [Text.UTF8Encoding]::new($true))
    Ok ('Подробный отчёт переноса: ' + $repPath)
    return [pscustomobject]@{ Results = $results.ToArray(); ReportPath = $repPath }
}
