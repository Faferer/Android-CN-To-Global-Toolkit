# run-tests.ps1 - проверка логики на имитации adb, без телефона.
# .\run-tests.ps1
# Журнал и данные пишутся в tests\.tmp, данные реального телефона не затрагиваются.

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$Tests = $PSScriptRoot
$Root = Split-Path $Tests -Parent
$Op16 = Join-Path $Root 'toolkit.ps1'
$Fake = Join-Path $Tests 'fake-adb\adb.cmd'
$State = Join-Path $Tests 'fake-adb\state.json'
$Tmp = Join-Path $Tests '.tmp'

if (-not (Test-Path -LiteralPath $Fake)) { throw 'Нет fake-adb\adb.cmd' }

$env:OP16_ADB = $Fake
$env:OP16_FAKE_ADB_INPROC = '1'
$env:OP16_LOGS_DIR = Join-Path $Tmp 'logs'
$env:OP16_DATA_DIR = Join-Path $Tmp 'data'
$env:OP16_REPORTS_DIR = Join-Path $Tmp 'reports'
$env:OP16_LANG = 'ru'
if (Test-Path -LiteralPath $Tmp) { Remove-Item -LiteralPath $Tmp -Recurse -Force }
New-Item -ItemType Directory -Path $Tmp | Out-Null
if (Test-Path -LiteralPath $State) { Remove-Item -LiteralPath $State -Force }

$script:Pass = 0
$script:Fail = 0

function Run($Command) {
    if ($Command.Count -gt 0 -and ([string]$Command[0]).ToLowerInvariant() -eq 'gui') {
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $Op16 @Command 2>&1 | Out-String -Width 4096
        return $out
    }
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    try {
        [void]$ps.AddScript('param($p, $c); & { & $p @c } *>&1').AddArgument($Op16).AddArgument([string[]]$Command)
        $out = ($ps.Invoke() | Out-String -Width 4096)
        return $out
    } finally {
        $ps.Dispose()
        $rs.Dispose()
    }
}

function Reset-Fake {
    if (Test-Path -LiteralPath $State) { Remove-Item -LiteralPath $State -Force }
}

function With-Device([string]$Variant, [scriptblock]$Body) {
    $env:OP16_FAKE_DEVICE = $Variant
    try { return (& $Body) } finally { Remove-Item Env:\OP16_FAKE_DEVICE -ErrorAction SilentlyContinue }
}

function With-Lang([string]$Lang, [scriptblock]$Body) {
    $env:OP16_LANG = $Lang
    try { return (& $Body) } finally { $env:OP16_LANG = 'ru' }
}

function Test-Case {
    param([string]$Name, [scriptblock]$Body)
    try {
        $result = & $Body
        if ($result -eq $true) {
            $script:Pass++
            Write-Host ('  [ok]   ' + $Name) -ForegroundColor Green
        } else {
            $script:Fail++
            Write-Host ('  [x]    ' + $Name) -ForegroundColor Red
        }
    } catch {
        $script:Fail++
        Write-Host ('  [x]    ' + $Name + ' — ' + $_.Exception.Message) -ForegroundColor Red
    }
}

Write-Host 'Тесты Android CN-to-Global Toolkit' -ForegroundColor Cyan

Test-Case 'check читает свойства' {
    $out = Run @('check')
    return ($out -match 'PYB110' -and $out -match 'SDK 37')
}

Test-Case 'plan исключает защищённое' {
    $out = Run @('plan')
    $hasBrowser = $out -match 'com\.heytap\.browser'
    $noPictorial = $out -notmatch 'com\.heytap\.pictorial'
    $noIme = $out -notmatch 'com\.iflytek\.inputmethod'
    $noAlipay = $out -notmatch 'Alipay'
    return ($hasBrowser -and $noPictorial -and $noIme -and $noAlipay)
}

Test-Case 'debloat применяет и проверяет' {
    $out = Run @('debloat', '-Apply', '-Yes')
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    return ([int]$Matches[1] -gt 0 -and $Matches[1] -eq $Matches[2])
}

Test-Case 'план после очистки пуст' {
    $out = Run @('plan')
    return ($out -match 'нечего делать' -or $out -notmatch 'com\.heytap\.browser')
}

Test-Case 'restore -All возвращает' {
    $out = Run @('restore', '-All')
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    return ([int]$Matches[1] -gt 0 -and $Matches[1] -eq $Matches[2])
}

Test-Case 'restore -Factory не падает' {
    $out = Run @('restore', '-Factory')
    return ($out -match 'Нечего восстанавливать|Выполнено')
}

Test-Case 'notify включает каналы' {
    $out = Run @('notify', '-Package', 'org.telegram.messenger')
    return ($out -match 'Уведомления включены' -and $out -match 'канал 2 из 2')
}

Test-Case 'notify -Mute выключает' {
    $out = Run @('notify', '-Mute', '-Package', 'org.telegram.messenger')
    return ($out -match 'Уведомления выключены')
}

Test-Case 'battery показывает расход' {
    $out = Run @('battery')
    return ($out -match '42[.,]5 mAh' -and $out -match '1ч 25м' -and $out -match '3ч 10м' -and $out -match '1ч 45м')
}

Test-Case 'battery -Apply откатывается при отказе' {
    $out = Run @('battery', '-Apply', '-Package', 'com.example.game')
    return ($out -match 'запасной вариант|Без ограничений')
}

Test-Case 'power отключает Breeno' {
    $out = Run @('power')
    return ($out -match 'больше не вызывает Breeno')
}

Test-Case 'freeze и unfreeze' {
    $a = Run @('freeze', 'com.example.game')
    $b = Run @('unfreeze', 'com.example.game')
    return ($a -match 'Выполнено и проверено: 1 из 1' -and $b -match 'Выполнено и проверено: 1 из 1')
}

Test-Case 'report создаётся' {
    $out = Run @('report')
    return ($out -match 'Отчёт сохранён')
}

Test-Case 'неизвестная команда даёт справку' {
    $out = Run @('nonexistent')
    return ($out -match 'toolkit\.cmd gui')
}

Test-Case 'check показывает профиль и поддержку' {
    $out = Run @('check')
    return ($out -match 'Поддержка:\s+Проверено')
}

Test-Case 'OPPO на ColorOS — совместимо' {
    $out = With-Device 'oppo' { Run @('check') }
    return ($out -match 'CPH2581' -and $out -match 'Поддержка:\s+Совместимо')
}

Test-Case 'кастомная прошивка — отдельный статус' {
    $out = With-Device 'lineage' { Run @('check') }
    return ($out -match 'lineage' -and $out -match 'Поддержка:\s+Кастомная прошивка')
}

Test-Case 'HyperOS CN: прошивка, регион и поддержка' {
    $out = With-Device 'hyperos' { Run @('check') }
    return ($out -match 'HyperOS' -and $out -match 'CN' -and $out -match 'Поддержка:\s+Совместимо' -and $out -match 'Xiaomi')
}

Test-Case 'HyperOS: CN-пакеты только на CN-прошивке' {
    $cn = With-Device 'hyperos' { Run @('plan') }
    $eea = With-Device 'hyperos-eea' { Run @('plan') }
    return ($cn -match 'com\.miui\.systemAdSolution' -and $eea -notmatch 'com\.miui\.systemAdSolution')
}

Test-Case 'HyperOS: запрещённые пакеты не попадают в план' {
    $out = With-Device 'hyperos' { Run @('plan', '-Force', '-All') }
    return ($out -notmatch 'com\.miui\.securitycenter' -and $out -notmatch 'com\.miui\.home' -and $out -notmatch 'com\.miui\.powerkeeper')
}

Test-Case 'HyperOS: ads -Apply отключает рекламу' {
    Reset-Fake
    $out = With-Device 'hyperos' { Run @('ads', '-Apply') }
    return ($out -match 'Выполнено и проверено' -and $out -match 'com\.miui\.msa\.global')
}

Test-Case 'HyperOS: power и search не применимы' {
    $out = With-Device 'hyperos' { (Run @('power')) + (Run @('search')) }
    return ($out -match 'только на ColorOS' -and $out -match 'только на ColorOS')
}

Test-Case 'Android 17: запрет не выдаётся за успех' {
    Reset-Fake
    $out = With-Device 'blocked' { Run @('debloat', '-Apply', '-Yes') }
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    $allOk = ($Matches[1] -eq $Matches[2])
    return ($out -match 'Не удалось' -and -not $allOk)
}

Test-Case 'удаление стороннего пакета сохраняет копию APK' {
    Reset-Fake
    $out = Run @('debloat', '-Package', 'com.tencent.mtt', '-Remove', '-Apply', '-Yes')
    return ($out -match 'Выполнено и проверено: 1 из 1' -and $out -match 'копия APK')
}

Test-Case 'точка восстановления откатывает пакет' {
    Reset-Fake
    [void](Run @('snapshot'))
    [void](Run @('freeze', 'com.example.game'))
    $out = Run @('restore', '-Point', 'latest')
    return ($out -match 'Выполнено и проверено: 1 из 1')
}

Test-Case '-Serial работает для разрушающих команд' {
    Reset-Fake
    $env:OP16_FAKE_DEVICES = '2'
    try {
        $out = Run @('plan', '-Serial', 'FAKE123')
        return ($out -notmatch 'несколько устройств' -and $out -match 'План|нечего делать')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICES -ErrorAction SilentlyContinue
    }
}

Test-Case 'restore не тянет чужое устройство' {
    Reset-Fake
    $env:OP16_FAKE_DEVICES = '2'
    try {
        [void](Run @('freeze', 'com.example.game', '-Serial', 'FAKE123'))
        $out = Run @('restore', '-All', '-Serial', 'FAKE456')
        return ($out -match 'Нечего восстанавливать')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICES -ErrorAction SilentlyContinue
    }
}

Test-Case 'неизвестная прошивка: план требует -Force' {
    $out = With-Device 'lineage' { Run @('plan') }
    return ($out -match 'не распознана|Очистка списком отключена')
}

Test-Case 'уведомления: пустой dumpsys не считается успехом' {
    Reset-Fake
    $env:OP16_FAKE_EMPTY_NOTIF = '1'
    try {
        $out = Run @('notify', '-Package', 'org.telegram.messenger')
        return ($out -notmatch 'Уведомления включены')
    } finally {
        Remove-Item Env:\OP16_FAKE_EMPTY_NOTIF -ErrorAction SilentlyContinue
    }
}

Test-Case 'restore -Settings возвращает настройку по базовой линии' {
    Reset-Fake
    [void](Run @('globalize', '-Apply'))
    $afterApply = (& $Fake shell settings get global package_verifier_enable | Out-String).Trim()
    $out = Run @('restore', '-Settings')
    $afterRestore = (& $Fake shell settings get global package_verifier_enable | Out-String).Trim()
    return ($afterApply -eq '0' -and $out -match 'Выполнено и проверено' -and $afterRestore -eq 'null')
}

Test-Case 'check предупреждает об устаревшей версии' {
    $env:OP16_UPDATE_MOCK = '{"tag_name":"v99.0.0","html_url":"https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/tag/v99.0.0","body":"","assets":[]}'
    try {
        $out = Run @('check')
        return ($out -match 'устарела' -and $out -match '99\.0\.0')
    } finally {
        Remove-Item Env:\OP16_UPDATE_MOCK -ErrorAction SilentlyContinue
    }
}

Test-Case 'caps: возможности устройства без выдуманных модулей' {
    $out = Run @('caps')
    return ($out -match 'PYB110' -and $out -match 'Root' -and $out -match 'Ключи settings')
}

Test-Case 'modguard: статус без взвода не падает' {
    $out = Run @('modguard', '-Action', 'status')
    return ($out -match 'Сторож не взведён')
}

Test-Case 'modguard: arm и check без root' {
    Reset-Fake
    $a = Run @('modguard', '-Action', 'arm')
    $b = Run @('modguard', '-Action', 'check')
    return ($a -match 'взведён' -and $b -match 'Список модулей не сравнить')
}

Test-Case 'share собирает бандл и ссылку на issue' {
    Reset-Fake
    $out = Run @('share', '-NoOpen')
    return ($out -match 'issues/new' -and $out -match 'Бандл собран')
}

Test-Case 'окно собирается' {
    if ($env:OP16_SKIP_GUI_TEST) { return $true }
    $env:OP16_GUI_TEST = '1'
    try {
        $out = Run @('gui')
        return ($out -notmatch 'Ошибка')
    } finally {
        Remove-Item Env:\OP16_GUI_TEST -ErrorAction SilentlyContinue
    }
}

Test-Case 'английский: check без кириллицы' {
    $out = With-Lang 'en' { Run @('check') }
    if ($out -match '[\u0400-\u04FF]') { return $false }
    return ($out -match 'Model:' -and $out -match 'Support:')
}

Test-Case 'английский: plan без кириллицы' {
    $out = With-Lang 'en' { Run @('plan') }
    return ($out -notmatch '[\u0400-\u04FF]')
}

Test-Case 'английский: справка без кириллицы' {
    $out = With-Lang 'en' { Run @('help') }
    return (($out -notmatch '[\u0400-\u04FF]') -and ($out -match 'open the window'))
}

Test-Case 'английский: debloat и restore без кириллицы' {
    Reset-Fake
    $a = With-Lang 'en' { Run @('debloat', '-Apply', '-Yes') }
    $b = With-Lang 'en' { Run @('restore', '-All') }
    return (($a -notmatch '[\u0400-\u04FF]') -and ($b -notmatch '[\u0400-\u04FF]'))
}

Test-Case 'английский: уведомления и батарея без кириллицы' {
    Reset-Fake
    $a = With-Lang 'en' { Run @('notify', '-Package', 'org.telegram.messenger') }
    $b = With-Lang 'en' { Run @('battery') }
    return (($a -notmatch '[\u0400-\u04FF]') -and ($b -notmatch '[\u0400-\u04FF]'))
}

Test-Case 'search сохраняет настройку без page_indicator' {
    Reset-Fake
    $out = Run @('search')
    $cur = & $Fake shell settings get global supportIndicatorEntryMenu
    return (($out -match 'supportIndicatorEntryMenu=1') -and ($cur.Trim() -eq '1'))
}

Test-Case 'apksources: список источников и импорт папки' {
    Reset-Fake
    $out = Run @('apksources')
    $srcOk = ($out -match 'user_folder') -and ($out -match 'cache') -and ($out -match 'globalizer') -and ($out -match 'fdroid')
    $dir = Join-Path $Tmp 'userapk'
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    'x' * 2048 | Set-Content -LiteralPath (Join-Path $dir 'com.example.test.apk') -NoNewline
    $imp = Run @('apksources', '-Import', $dir)
    $idx = Join-Path $env:OP16_DATA_DIR 'apk-cache.json'
    return ($srcOk -and ($imp -match 'Импортировано APK') -and (Test-Path -LiteralPath $idx))
}

Test-Case 'shelf и globalsearch: режимы не ломают рабочий стол' {
    Reset-Fake
    $shelf = Run @('shelf')
    $search = Run @('globalsearch')
    $shelfOk = ($shelf -match 'Левый экран') -and ($shelf -match 'cn') -and ($shelf -match 'global') -and ($shelf -match 'off')
    # Глобальный поиск не должен отключать CN-пакет, если у него нет кнопки на рабочем столе
    $apply = Run @('globalsearch', '-Mode', 'global', '-Apply')
    $safe = -not ($apply -match 'Китайский поиск отключён')
    return ($shelfOk -and ($search -match 'Поиск при свайпе вниз') -and $safe)
}

Test-Case 'leftovers: отчёт без глобализованных и без фонового шума' {
    Reset-Fake
    $out = Run @('leftovers')
    $json = Run @('leftovers', '-Json')
    $noGlobalized = -not ($out -match 'com\.coloros\.calculator') -and -not ($out -match 'com\.coloros\.weather2')
    $noNoise = -not ($out -match 'com\.oplus\.nas\.')
    $hasJson = ($json -match '(?m)^\s*(\[|\{)')
    $okHdr = ($out -match 'Что китайское ещё активно')
    return ($okHdr -and $noGlobalized -and $noNoise -and $hasJson)
}

Test-Case 'apkcheck, nfc, linkwin и roles на ColorOS' {
    Reset-Fake
    $a = Run @('apkcheck')
    $b = Run @('nfc')
    $c = Run @('linkwin')
    $d = Run @('roles')
    return (($a -match 'package_verifier_enable = 0') -and ($b -match 'nfc_payment_foreground = 1') -and ($c -match 'Link to Windows') -and ($d -match 'DIALER'))
}

Test-Case 'ColorOS: ads -Apply отключает рекламу и телеметрию' {
    Reset-Fake
    $out = Run @('ads', '-Apply')
    return (($out -match 'oplus_customize_ad_switch = 0') -and ($out -match 'com\.opos\.ads'))
}

Test-Case 'net применяет DNS и откатывается по точке' {
    Reset-Fake
    $a = Run @('net', '-Dns', 'dns.adguard-dns.com', '-NoScan', '-Apply')
    $mode1 = (& $Fake shell settings get global private_dns_mode).Trim()
    $b = Run @('restore', '-Point', 'latest')
    $mode2 = (& $Fake shell settings get global private_dns_mode).Trim()
    return (($a -match 'private_dns_mode = hostname') -and ($mode1 -eq 'hostname') -and ($mode2 -eq 'null'))
}

Test-Case 'locale и pair работают корректно' {
    Reset-Fake
    $a = Run @('locale', '-Package', 'com.heytap.browser', '-Lang', 'ru-RU', '-Apply')
    $b = Run @('pair', '-Address', '192.168.1.50:37123', '-Code', '123456', '-Connect', '192.168.1.50:41234')
    return (($a -match 'com\.heytap\.browser -> ru-RU') -and ($b -match 'Successfully paired') -and ($b -match 'connected to'))
}

Test-Case 'deeptesting и globalize (обзор) работают' {
    Reset-Fake
    $a = Run @('deeptesting')
    $b = Run @('globalize')
    return (($a -match 'com\.oplus\.account') -and ($b -match 'Глобализация ColorOS'))
}

Test-Case 'perms находит выданные разрешения и отзывает' {
    Reset-Fake
    $a = Run @('perms', '-Package', 'com.heytap.browser')
    $b = Run @('perms', '-Package', 'com.heytap.browser', '-Revoke', '-Apply')
    return (($a -match 'ACCESS_FINE_LOCATION') -and ($b -match 'com\.heytap\.browser -/->'))
}

Test-Case 'post-ota находит и повторно применяет откат после OTA' {
    Reset-Fake
    [void](Run @('freeze', 'com.heytap.music'))
    $st = Get-Content -LiteralPath $State -Raw -Encoding UTF8 | ConvertFrom-Json
    $st.disabled = @($st.disabled | Where-Object { $_ -ne 'com.heytap.music' })
    ($st | ConvertTo-Json -Depth 8) | Set-Content -LiteralPath $State -Encoding UTF8
    $a = Run @('post-ota')
    $b = Run @('post-ota', '-Apply')
    if ($b -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    $okCnt = [int]$Matches[1]
    $totCnt = [int]$Matches[2]
    return (($a -match 'com\.heytap\.music') -and $okCnt -ge 1 -and $okCnt -eq $totCnt)
}

Test-Case 'apps и replace показывают каталог без хардкода' {
    Reset-Fake
    $a = Run @('apps')
    $b = Run @('replace')
    return (($a -match 'shizuku') -and ($a -match 'canta') -and ($b -match 'gboard'))
}

Test-Case 'rootpatch собирает ZIP-модуль без su' {
    Reset-Fake
    $out = Run @('rootpatch')
    $zipPath = Join-Path $Tmp 'data\modules\op16-global-patch.zip'
    $exists = Test-Path -LiteralPath $zipPath
    return (($out -match 'ZIP-модуль собран') -and $exists)
}

Test-Case 'check предупреждает о доп. профилях (App Clone)' {
    $env:OP16_FAKE_CLONE = '1'
    try {
        $out = Run @('check')
        return ($out -match 'MultiApp')
    } finally {
        Remove-Item Env:\OP16_FAKE_CLONE -ErrorAction SilentlyContinue
    }
}

Test-Case 'JSON-конфиги и схема валидны, колонки packages.csv на месте' {
    foreach ($jf in @('config\catalog.json', 'config\ui-lexicon.json', 'config\names.json', 'docs\profile.schema.json')) {
        [void](Get-Content -LiteralPath (Join-Path $Root $jf) -Raw -Encoding UTF8 | ConvertFrom-Json)
    }
    $csv = Import-Csv -LiteralPath (Join-Path $Root 'config\packages.csv') -Encoding UTF8
    $first = $csv[0]
    return ($csv.Count -gt 100 -and $null -ne $first.PSObject.Properties['breaks'] -and $null -ne $first.PSObject.Properties['alt'])
}

Test-Case 'battery -Restrict и -Stop ограничивают фон и останавливают процесс' {
    Reset-Fake
    $a = Run @('battery', '-Restrict', '-Package', 'org.telegram.messenger')
    $b = Run @('battery', '-Stop', '-Package', 'org.telegram.messenger')
    return (($a -match '(Фон ограничен|Background restricted): org\.telegram\.messenger') -and ($b -match '(Остановлено|Stopped): org\.telegram\.messenger'))
}

Test-Case 'catalog.json v6 содержит GCam, LSPosed-модули, VPN, Morphe, MicroG, SAI, TikTok You и без RuStore' {
    $cat = Get-Content -LiteralPath (Join-Path $Root 'config\catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $ids = @($cat.items | ForEach-Object { [string]$_.id })
    $grpIds = @($cat.groups | ForEach-Object { [string]$_.id })
    $fossCount = @($cat.items | Where-Object { $_.category -eq 'foss' }).Count
    $hasAll = ('droidify' -in $ids) -and ('fdroid' -in $ids) -and ('obtainium' -in $ids) -and ('localsend' -in $ids) -and ('canta' -in $ids) -and ('shizuku' -in $ids) -and ('cromite' -in $ids) -and ('bitwarden' -in $ids) -and ('termux' -in $ids) -and ('sai' -in $ids) -and ('morphe' -in $ids) -and ('morphe_patches' -in $ids) -and ('morphe_desktop' -in $ids) -and ('revanced_gmscore' -in $ids) -and ('v2rayng' -in $ids) -and ('husi' -in $ids) -and ('happ' -in $ids) -and ('mihon' -in $ids) -and ('tiktok_you' -in $ids) -and ('gcam_hub' -in $ids) -and ('apkmirror_web' -in $ids) -and ('coloros_notify_icon' -in $ids) -and ('miui_notify_icon' -in $ids) -and ('c17_statusbar' -in $ids) -and ('hyperisland' -in $ids) -and ('sumi_notify' -in $ids) -and ('rustore' -notin $ids) -and ('tiktok_fix' -notin $ids) -and ('crossprofile' -in $ids)
    $hasTags = (@($cat.items | Where-Object { -not $_.tags -or @($_.tags).Count -eq 0 -or -not $_.group }).Count -eq 0)
    $noAvatars = (@($cat.items | Where-Object { [string]$_.icon_url -match '^https://github\.com/[^/]+\.png' }).Count -eq 0)
    return ($cat.version -ge 6 -and ('vpn' -in $grpIds) -and @($cat.groups).Count -ge 8 -and $fossCount -ge 40 -and $hasAll -and $hasTags -and $noAvatars)
}

Test-Case 'romwatch.ps1 поддерживает параметры устройства (-Model/-Device/-List) и UTF-8 BOM' {
    $rwPath = Join-Path $Root 'tools\romwatch.ps1'
    $bytes = [IO.File]::ReadAllBytes($rwPath)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $rwPath -Model 'Xiaomi 13' -Device 'fuxi' -Family 'Xiaomi' -List 2>&1 | Out-String
    return ($hasBom -and $LASTEXITCODE -eq 0 -and ($out -match 'Xiaomi 13') -and ($out -match 'Пока ничего не найдено|Найденные'))
}

Test-Case 'v1.6.0: Medeo шрифты, AndroidToolkit.exe, иконка и llms.txt на месте' {
    foreach ($p in @('AndroidToolkit.exe', 'assets\app.ico', 'fonts\MedeoSans-Regular.ttf', 'fonts\MedeoMono-Regular.ttf', 'fonts\OFL.txt', 'tools\ToolkitLauncher.cs', 'llms.txt')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Root $p))) { return $false }
    }
    return $true
}

Test-Case 'английский: catalog.json и Show-RootInfo без кириллицы' {
    $appsOut = With-Lang 'en' { Run @('apps') }
    if ($appsOut -match '\p{IsCyrillic}') { Write-Host ('CYR_APPS: ' + $appsOut); return $false }
    $rootOut = With-Lang 'en' { Run @('root') }
    if ($rootOut -match '\p{IsCyrillic}') { Write-Host ('CYR_ROOT: ' + $rootOut); return $false }
    $rootLin = With-Device 'lineage' { With-Lang 'en' { Run @('root') } }
    if ($rootLin -match '\p{IsCyrillic}') { Write-Host ('CYR_ROOT_LIN: ' + $rootLin); return $false }
    return (($rootOut -match 'KernelSU') -and ($rootLin -match 'KernelSU'))
}

Test-Case 'v1.8.0: установка .apks / .xapk бандла через install-multiple + OBB' {
    Reset-Fake
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $srcDir = Join-Path $Tmp 'xapk_src'
    $obbDir = Join-Path $srcDir 'Android\obb\com.test.xapkgame'
    New-Item -ItemType Directory -Path $obbDir -Force | Out-Null
    'apk1' | Set-Content (Join-Path $srcDir 'base.apk') -Encoding UTF8
    'apk2' | Set-Content (Join-Path $srcDir 'split_config.arm64_v8a.apk') -Encoding UTF8
    'obb'  | Set-Content (Join-Path $obbDir 'main.100.com.test.xapkgame.obb') -Encoding UTF8
    $xapkPath = Join-Path $Tmp 'sample.xapk'
    if (Test-Path -LiteralPath $xapkPath) { Remove-Item -LiteralPath $xapkPath -Force }
    [System.IO.Compression.ZipFile]::CreateFromDirectory($srcDir, $xapkPath)
    $out = Run @('install', '-Path', $xapkPath)
    return (($out -match 'sample\.xapk') -and ($out -match '2 APK') -and ($out -match 'OBB: 1'))
}

Test-Case 'v1.8.0: экспорт/импорт пользовательских пресетов (profiles/*.json) и откат' {
    Reset-Fake
    $presetPath = Join-Path $Tmp 'test-preset.json'
    '{"schemaVersion":1,"name":"TestHyper","deviceModel":"PYB110","deviceFamily":"ColorOS","packages":["com.heytap.market","com.opos.ads"],"batteryUnrestricted":[],"batteryRestricted":[]}' | Set-Content -LiteralPath $presetPath -Encoding UTF8
    $prev = Run @('preset', '-Import', $presetPath)
    $appOut = Run @('preset', '-Import', $presetPath, '-Apply')
    $dis = (Get-Content -LiteralPath $State -Raw -Encoding UTF8 | ConvertFrom-Json).disabled
    $okPre = ($prev -match 'найдено на устройстве: 2')
    return ($okPre -and ($appOut -match 'Применение профиля') -and ('com.heytap.market' -in $dis))
}

Test-Case 'v1.8.0: живые фоновые процессы (bg), ввод с ПК (type) и скриншот (screenshot)' {
    Reset-Fake
    $bgOut = Run @('bg')
    $typeOut = Run @('type', '-Text', 'hello world')
    $shotPath = Join-Path $Tmp 'shot_test.png'
    $shotOut = Run @('screenshot', '-Out', $shotPath)
    return (($bgOut -match 'org\.telegram\.messenger') -and ($bgOut -match 'ru\.rostel') -and ($typeOut -match 'Текст отправлен') -and (Test-Path -LiteralPath $shotPath) -and ($shotOut -match 'Скриншот сохранён'))
}

Test-Case 'v1.8.0: проверка обновлений (update) и сравнение SemVer' {
    $env:OP16_UPDATE_MOCK = '{"tag_name":"v9.9.0","html_url":"https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/tag/v9.9.0","body":"Test","assets":[]}'
    try {
        $uOut = Run @('update')
        return (($uOut -match 'Доступна новая версия: 9\.9\.0'))
    } finally {
        Remove-Item Env:\OP16_UPDATE_MOCK -ErrorAction SilentlyContinue
    }
}

Test-Case 'v1.8.0: перенос (Метод 1 без дублей + блокировка Метода 2 без root + EN метод-гайды)' {
    Reset-Fake
    $cands = Run @('transfer')
    $hasNonPlay = ($cands -match 'ru\.rostel') -and ($cands -match 'com\.example\.game')
    $noPlay = ($cands -notmatch 'org\.telegram\.messenger')

    # Выгрузка Методом 1
    $bundleDir = Join-Path $Tmp 'transfer_bundle_test'
    [void](Run @('transfer', '-Export', '-Mode', 'rootless', '-Out', $bundleDir))
    $manExists = Test-Path -LiteralPath (Join-Path $bundleDir 'manifest.json')

    # Проверяем план на приёмнике: существующие должны определиться как дубли!
    $planOut = Run @('transfer', '-Import', $bundleDir, '-Plan')
    $dupDetected = ($planOut -match 'SkipDuplicate')

    # Попытка Метода 2 БЕЗ root обязана завершиться ошибкой блокировки
    Remove-Item Env:\OP16_FAKE_ROOT -ErrorAction SilentlyContinue
    $rootBlocked = $false
    try {
        $m2Out = & powershell -NoProfile -ExecutionPolicy Bypass -File $Op16 'transfer' '-Export' '-Mode' 'rooted' '-AcceptRisk' '-Out' (Join-Path $Tmp 'bad_root_bundle') 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -and $m2Out -match 'НЕ найден root|root') { $rootBlocked = $true }
    } catch { $rootBlocked = $true }
    $global:LASTEXITCODE = 0

    # Проверяем EN описание метода переноса (без кириллицы)
    $enDesc = With-Lang 'en' {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\i18n.ps1')
        . (Join-Path $Root 'lib\transfer.ps1')
        return (Get-TransferMethodDescription -Method 'rooted')
    }
    $noCyrEn = ($enDesc -notmatch '\p{IsCyrillic}')

    return ($hasNonPlay -and $noPlay -and $manExists -and $dupDetected -and $rootBlocked -and $noCyrEn)
}

Test-Case 'v1.9.0: онлайн-поиск магазинов (Search-OnlineAppStores) и группировка Global Pack' {
    $env:OP16_STORE_MOCK = '[{"id":"fd_test","title":"Test F-Droid App","group":"F-Droid","package":"com.example.fd","source_type":"fdroid_api","icon_url":"","note":"Mock app"}]'
    try {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\apps.ps1')
        $res = @(Search-OnlineAppStores -Query 'test' -Source 'all')
        return ($res.Count -eq 1 -and $res[0].group -eq 'F-Droid' -and $res[0].package -eq 'com.example.fd')
    } finally {
        Remove-Item Env:\OP16_STORE_MOCK -ErrorAction SilentlyContinue
    }
}

Test-Case 'v2.0.0: анализатор APK (Binary AXML), бэкап DCIM с дозаливкой, экран и мульти-разблокировка + EN' {
    Reset-Fake
    Add-Type -AssemblyName System.IO.Compression -ErrorAction SilentlyContinue
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue

    # 1. Синтетический APK с валидным бинарным AndroidManifest.xml (AXML UTF-8)
    $strs = @('manifest', 'package', 'com.test.safe', 'versionCode', 'versionName', '2.0.1', 'uses-sdk', 'minSdkVersion', 'targetSdkVersion', 'uses-permission', 'name', 'android.permission.READ_SMS')
    $poolBytes = New-Object System.Collections.Generic.List[byte]
    $offs = New-Object int[] $strs.Count
    for ($i = 0; $i -lt $strs.Count; $i++) {
        $offs[$i] = $poolBytes.Count
        $b = [Text.Encoding]::UTF8.GetBytes($strs[$i])
        $poolBytes.Add([byte]$strs[$i].Length)
        $poolBytes.Add([byte]$b.Length)
        foreach ($x in $b) { $poolBytes.Add($x) }
        $poolBytes.Add(0)
    }
    while ($poolBytes.Count % 4 -ne 0) { $poolBytes.Add(0) }
    $spHeaderSize = 28
    $spStrStart = $spHeaderSize + $strs.Count * 4
    $spChunkSize = $spStrStart + $poolBytes.Count
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    # Placeholders for XML file header (8 bytes)
    $bw.Write([uint16]0x0003); $bw.Write([uint16]0x0008); $bw.Write([uint32]0)
    # StringPool header (28 bytes)
    $bw.Write([uint16]0x0001); $bw.Write([uint16]$spHeaderSize); $bw.Write([uint32]$spChunkSize)
    $bw.Write([uint32]$strs.Count); $bw.Write([uint32]0); $bw.Write([uint32]256); $bw.Write([uint32]$spStrStart); $bw.Write([uint32]0)
    foreach ($o in $offs) { $bw.Write([uint32]$o) }
    $bw.Write($poolBytes.ToArray())
    $writeElem = {
        param([int]$tagIdx, [object[]]$attrs)
        $cSize = 36 + $attrs.Count * 20
        $bw.Write([uint16]0x0102); $bw.Write([uint16]16); $bw.Write([uint32]$cSize)
        $bw.Write([uint32]1); $bw.Write([int32]-1)
        $bw.Write([int32]-1); $bw.Write([int32]$tagIdx)
        $bw.Write([uint16]20); $bw.Write([uint16]20); $bw.Write([uint16]$attrs.Count); $bw.Write([uint16]0); $bw.Write([uint16]0); $bw.Write([uint16]0)
        foreach ($a in $attrs) {
            $bw.Write([int32]-1); $bw.Write([int32]$a[0]); $bw.Write([int32]$a[1])
            $bw.Write([uint16]8); $bw.Write([byte]0); $bw.Write([byte]$a[2]); $bw.Write([int32]$a[3])
        }
    }
    # manifest: package="com.test.safe"(2), versionCode=42, versionName="2.0.1"(5)
    & $writeElem 0 @(@(1, 2, 0x03, 2), @(3, -1, 0x10, 42), @(4, 5, 0x03, 5))
    # uses-sdk: minSdk=26, targetSdk=35
    & $writeElem 6 @(@(7, -1, 0x10, 26), @(8, -1, 0x10, 35))
    # uses-permission: name="android.permission.READ_SMS"(11) (унарная запятая, чтобы PS не разворачивал вложенный массив)
    & $writeElem 9 (, @(@(10, 11, 0x03, 11)))
    $bw.Flush()
    $axml = $ms.ToArray()
    $ms.Dispose()
    [BitConverter]::GetBytes([uint32]$axml.Length).CopyTo($axml, 4)

    $apkPath = Join-Path $Tmp 'test_analyzer.apk'
    if (Test-Path -LiteralPath $apkPath) { Remove-Item -LiteralPath $apkPath -Force }
    $zf = [System.IO.Compression.ZipFile]::Open($apkPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $entry = $zf.CreateEntry('AndroidManifest.xml')
        $es = $entry.Open(); $es.Write($axml, 0, $axml.Length); $es.Dispose()
    } finally { $zf.Dispose() }
    $anOut = Run @('analyze', '-Path', $apkPath)
    $anOk = ($anOut -match 'com\.test\.safe') -and ($anOut -match 'v2\.0\.1') -and ($anOut -match 'code 42') -and ($anOut -match 'min=26 target=35') -and ($anOut -match 'READ_SMS')

    # 2. Бэкап DCIM с дозаливкой (прогон 1 копирует 2, прогон 2 пропускает 2 дубля)
    $bkDir = Join-Path $Tmp 'dcim_bk'
    if (Test-Path -LiteralPath $bkDir) { Remove-Item -LiteralPath $bkDir -Recurse -Force }
    $bk1 = Run @('mediabackup', '-Out', $bkDir)
    $bk2 = Run @('mediabackup', '-Out', $bkDir)
    $bkOk = ($bk1 -match 'новых = 2') -and ($bk2 -match 'новых = 0') -and ($bk2 -match 'пропущено дублей = 2') -and (Test-Path -LiteralPath (Join-Path $bkDir 'DCIM\Camera\test1.jpg'))

    # 3. Display Tweaks & Чеклист глобализации (12 пунктов)
    $d1 = Run @('display', '-Action', 'anim05')
    $d2 = Run @('display', '-Action', 'maxhz', '-Hz', '120')
    $d3 = Run @('display', '-Action', 'feed_off')
    $d4 = Run @('display', '-Action', 'wifi_adb_on')
    $chkCount = (& {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\device.ps1'); . (Join-Path $Root 'lib\globalize.ps1'); . (Join-Path $Root 'lib\analyzer.ps1')
        return @(Get-GlobalizationStatus).Count
    })
    $dispOk = ($d1 -match '0\.5x') -and ($d2 -match '120') -and ($d3 -match 'отключён') -and ($d4 -match '192\.168\.1\.50:5555') -and ($chkCount -eq 12)

    # 4. Мульти-разблокировка (OnePlus Deep Testing + Xiaomi Mi Unlock) и EN без кириллицы
    $uOppo = With-Device 'oppo' { Run @('unlockprep') }
    $uHyper = With-Device 'hyperos' { Run @('unlockprep') }
    $enAn = With-Lang 'en' { Run @('analyze', '-Path', $apkPath) }
    $enBk = With-Lang 'en' { Run @('mediabackup', '-Out', $bkDir) }
    $enDp = With-Lang 'en' { Run @('display', '-Action', 'status') }
    $enUl = With-Device 'hyperos' { With-Lang 'en' { Run @('unlockprep') } }
    $noCyrEn = (($enAn + $enBk + $enDp + $enUl) -notmatch '\p{IsCyrillic}')
    $ulOk = ($uOppo -match 'Deep Testing') -and ($uHyper -match 'com\.xiaomi\.account') -and $noCyrEn

    if (-not ($anOk -and $bkOk -and $dispOk -and $ulOk)) {
        Write-Host ("DBG anOk=$anOk bkOk=$bkOk dispOk=$dispOk ulOk=$ulOk noCyrEn=$noCyrEn")
        if (-not $anOk) { Write-Host "AN=$anOut" }
        if (-not $bkOk) { Write-Host "BK1=$bk1`nBK2=$bk2" }
        if (-not $dispOk) { Write-Host "D1=$d1`nD2=$d2`nD3=$d3`nD4=$d4`nCHK=$chkCount" }
        if (-not $noCyrEn) { Write-Host "EN_FAIL=$(($enAn + $enBk + $enDp + $enUl) | Select-String '\p{IsCyrillic}')" ; Write-Host ($enAn + $enBk + $enDp + $enUl) }
    }
    return ($anOk -and $bkOk -and $dispOk -and $ulOk)
}

Test-Case 'v2.1.0: OnePlus ARB чекер (oparb), матрица OEM (vivo/Honor/Samsung) и умная рекламорезка (smartads)' {
    Reset-Fake
    $env:OP16_ARB_MOCK = '{"PYB110":{"device_name":"OnePlus 16","versions":{"PYB110_17.0.2.301(CN01)":{"arb":1,"arb_detected":true,"status":"current"},"PYB110_17.0.1.201(CN01)":{"arb":0,"arb_detected":true,"status":"archived"}}}}'
    try {
        # 1. ARB в check и unlockprep
        $chkArb = Run @('check')
        $ulArb = Run @('unlockprep')
        $arbOk = ($chkArb -match 'ARB = 0') -and ($chkArb -match 'макс\. в базе = 1') -and ($ulArb -match 'ARB \(PYB110\)')

        # 2. Мульти-матрица OEM (Samsung Knox, vivo, Honor, Lineage/OEM Unlock) + EN проверка
        $uSam = With-Device 'samsung' { Run @('unlockprep') }
        $uViv = With-Device 'vivo' { Run @('unlockprep') }
        $uHon = With-Device 'honor' { Run @('unlockprep') }
        $uLin = With-Device 'lineage' { Run @('unlockprep') }
        $enViv = With-Device 'vivo' { With-Lang 'en' { Run @('unlockprep') } }
        $enHon = With-Device 'honor' { With-Lang 'en' { Run @('unlockprep') } }
        $enSa  = With-Lang 'en' { Run @('smartads') }
        $enAll = ($enViv + $enHon + $enSa)
        $noCyr21 = ($enAll -notmatch '\p{IsCyrillic}')
        $oemOk = ($uSam -match 'Knox e-fuse') -and ($uViv -match 'ЗАКРЫТА') -and ($uHon -match 'ЗАКРЫТА') -and ($uLin -match 'OEM Unlock') -and $noCyr21

        # 3. Умная рекламорезка (глушит hot_promo, сохраняет download_ok и сам com.heytap.market!)
        $saPre = Run @('smartads')
        $saApp = Run @('smartads', '-Apply')
        $saOk = ($saPre -match 'com\.heytap\.market :: hot_promo') -and ($saPre -notmatch 'download_ok') -and ($saApp -match 'каналов рекламы заглушено: 1') -and ($saApp -notmatch 'Отключить\s+com\.heytap\.market')

        if (-not ($arbOk -and $oemOk -and $saOk)) {
            Write-Host ("DBG21 arbOk=$arbOk oemOk=$oemOk noCyr21=$noCyr21 saOk=$saOk`nUSAM=$uSam`nUVIV=$uViv`nUHON=$uHon`nULIN=$uLin`nENALL=$enAll")
        }
        return ($arbOk -and $oemOk -and $saOk)
    } finally {
        Remove-Item Env:\OP16_ARB_MOCK -ErrorAction SilentlyContinue
    }
}

Test-Case 'v2.2.0: фикс Performing Streamed Install (stderr + pm fallback), .apkm и Shizuku ADB запуск + EN' {
    Reset-Fake
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue

    # 1. Фикс Streamed Install: fallback на pm install + явная ошибка INSTALL_FAILED_USER_RESTRICTED
    $apkDummy = Join-Path $Tmp 'streamed_test.apk'
    'apk' | Set-Content $apkDummy -Encoding UTF8
    $env:OP16_FAKE_STREAMED_FAIL = '1'
    $fbOut = Run @('install', '-Path', $apkDummy)
    $fbOk = ($fbOut -match '\[✓\]\s+streamed_test\.apk')

    $env:OP16_FAKE_STREAMED_FAIL = 'user_restricted'
    $errOut = Run @('install', '-Path', $apkDummy)
    Remove-Item Env:\OP16_FAKE_STREAMED_FAIL -ErrorAction SilentlyContinue
    $errOk = ($errOut -match 'Установка через USB') -and ($errOut -notmatch '^Performing Streamed Install$')

    # 2. Установка .apkm (APKMirror split bundle)
    $apkmSrc = Join-Path $Tmp 'apkm_src'
    New-Item -ItemType Directory -Path $apkmSrc -Force | Out-Null
    'b1' | Set-Content (Join-Path $apkmSrc 'base.apk') -Encoding UTF8
    'b2' | Set-Content (Join-Path $apkmSrc 'split_config.arm64_v8a.apk') -Encoding UTF8
    $apkmPath = Join-Path $Tmp 'mirror_app.apkm'
    if (Test-Path -LiteralPath $apkmPath) { Remove-Item -LiteralPath $apkmPath -Force }
    [System.IO.Compression.ZipFile]::CreateFromDirectory($apkmSrc, $apkmPath)
    $apkmOut = Run @('install', '-Path', $apkmPath)
    $apkmOk = ($apkmOut -match 'mirror_app\.apkm') -and ($apkmOut -match '2 APK')

    # 3. Shizuku статус и запуск по ADB + EN
    $env:OP16_FAKE_SHIZUKU = '1'
    try {
        $shzOut = Run @('shizuku', '-Start')
        $shzEn  = With-Lang 'en' { Run @('shizuku', '-Start') }
        $shzOk = ($shzOut -match 'активирован через ADB') -and ($shzEn -match 'Shizuku daemon started') -and ($shzEn -notmatch '\p{IsCyrillic}')
    } finally {
        Remove-Item Env:\OP16_FAKE_SHIZUKU -ErrorAction SilentlyContinue
    }

    if (-not ($fbOk -and $errOk -and $apkmOk -and $shzOk)) {
        Write-Host ("DBG22 fbOk=$fbOk errOk=$errOk apkmOk=$apkmOk shzOk=$shzOk`nFB=$fbOut`nERR=$errOut`nAPKM=$apkmOut`nSHZ=$shzOut`nSHZEN=$shzEn")
    }
    return ($fbOk -and $errOk -and $apkmOk -and $shzOk)
}

Test-Case 'v2.3.0: Samsung One UI 9.0, статистика Last-Used (unused) и Morphe Desktop + EN' {
    Reset-Fake

    # 1. Samsung SM-A546E (One UI 9.0, регион XME, Совместимо)
    $samChk = With-Device 'samsung' { Run @('check') }
    $samOk = ($samChk -match 'One UI 9\.0') -and ($samChk -match '\bXME\b') -and ($samChk -match 'Совместимо')

    # 2. EN перевод unused до заполнения RU-кэша labels + проверка отсутствия кириллицы
    $unEn = With-Lang 'en' { Run @('unused') }
    $unEnOk = ($unEn -match 'Never launched') -and ($unEn -match 'days ago \(') -and ($unEn -notmatch '\p{IsCyrillic}')

    # 3. Неиспользуемые приложения (unused) RU: никогда не открывавшиеся первыми, затем давно неиспользуемые
    $unRu = Run @('unused')
    $idxNever = $unRu.IndexOf('com.example.game')
    $idxOld   = $unRu.IndexOf('ru.rostel')
    $unRuOk = ($idxNever -ge 0) -and ($idxOld -gt $idxNever) -and ($unRu -match 'Никогда не открывалось') -and ($unRu -match 'дн\. назад')

    $appsOut = Run @('apps')
    $mdOk = ($appsOut -match 'Morphe Desktop')

    if (-not ($samOk -and $unRuOk -and $unEnOk -and $mdOk)) {
        Write-Host ("DBG23 samOk=$samOk unRuOk=$unRuOk unEnOk=$unEnOk mdOk=$mdOk`nSAM=$samChk`nUNRU=$unRu`nUNEN=$unEn")
    }
    return ($samOk -and $unRuOk -and $unEnOk -and $mdOk)
}

Test-Case 'v2.4.0: вкладка Root, матрица Hz из dumpsys display, статус Не требуется и маршрут Unlock->ROM' {
    Reset-Fake

    # 1. Авто-определение реальной матрицы (90 Гц режим) без ложных 120 Гц
    $env:OP16_FAKE_90HZ = '1'
    $hz90Out = ''
    try {
        $hz90Out = Run @('display', '-Action', 'maxhz')
    } finally {
        Remove-Item Env:\OP16_FAKE_90HZ -ErrorAction SilentlyContinue
    }
    $hzOk = ($hz90Out -match '90 Гц') -and ($hz90Out -match '60/90 Гц')

    # 2. Eligibility ("Не требуется" / "Только ColorOS" на Samsung и "Уже так" на Samsung ROM) + Persistence
    $samGlob = (& {
        $env:OP16_FAKE_DEVICE = 'samsung'
        try {
            $script:Root = $Root
            . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
            . (Join-Path $Root 'lib\device.ps1'); . (Join-Path $Root 'lib\globalize.ps1'); . (Join-Path $Root 'lib\analyzer.ps1')
            return @(Get-GlobalizationStatus)
        } finally { Remove-Item Env:\OP16_FAKE_DEVICE -ErrorAction SilentlyContinue }
    })
    $srchSam = $samGlob | Where-Object { $_.Id -eq 'search' }
    $apkSam  = $samGlob | Where-Object { $_.Id -eq 'apkcheck' }
    $eligOk = ($srchSam -and -not $srchSam.Eligible -and $srchSam.StatusKind -eq 'NotSupported') -and ($apkSam -and -not $apkSam.Eligible -and $apkSam.StatusKind -eq 'NotNeeded')

    # 3. Непадающий search на ColorOS при null + маршрут Get-RomFlashFlow (Этап 1 -> Этап 2)
    $flowOk = (& {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\device.ps1'); . (Join-Path $Root 'lib\globalize.ps1'); . (Join-Path $Root 'lib\analyzer.ps1')
        $fl = Get-RomFlashFlow
        return ($fl.UnlockSteps.Count -ge 2 -and $fl.FlashSteps.Count -ge 4 -and $fl.WikiUrl -match 'wiki\.lineageos\.org')
    })

    # 4. CN ColorOS Пуш-буст (pushboost -Apply) + Circle to Search (googlequicksearchbox whitelist + Key Mapper гайд)
    $pbOut = Run @('pushboost', '-Apply')
    $pbOk = ($pbOut -match 'settings_enable_monitor_phantom_procs = 0') -and ($pbOut -match 'use_freezer = false') -and ($pbOut -match 'Clone Phone')
    $cirOut = Run @('circle')
    $cirOk = ($cirOut -match 'googlequicksearchbox') -and ($cirOut -match 'Key Mapper') -and ($cirOut -match 'MiCTS')

    # 5. EN перевод новых строк в i18n-extra без кириллицы
    $enChecks = With-Lang 'en' { (Run @('display', '-Action', 'anim05')) + "`n" + (Run @('pushboost', '-Apply')) }
    $enOk = ($enChecks -match 'Persistent') -and ($enChecks -match 'Clone Phone') -and ($enChecks -notmatch '\p{IsCyrillic}')

    if (-not ($hzOk -and $eligOk -and $flowOk -and $pbOk -and $cirOk -and $enOk)) {
        Write-Host ("DBG24 hzOk=$hzOk eligOk=$eligOk flowOk=$flowOk pbOk=$pbOk cirOk=$cirOk enOk=$enOk`nHZ=$hz90Out`nPB=$pbOut`nCIR=$cirOut`nEN=$enChecks")
    }
    return ($hzOk -and $eligOk -and $flowOk -and $pbOk -and $cirOk -and $enOk)
}

Test-Case 'v2.4.1: бэкап split-APK без чтения base.digests/oat (Permission denied фикс)' {
    Reset-Fake
    $env:OP16_FAKE_DIGESTS_LOCKED = '1'
    try {
        $out = Run @('debloat', '-Package', 'com.tencent.mtt', '-Remove', '-Apply', '-Yes')
        $apks = @(Get-ChildItem -LiteralPath (Join-Path $Tmp 'data') -Filter '*.apk' -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -match 'com\.tencent\.mtt' } | ForEach-Object { $_.Name })
        $ok = ($out -match 'копия APK сохранена для отката') -and ($out -notmatch 'Permission denied') -and ('base.apk' -in $apks) -and ('split_config.arm64_v8a.apk' -in $apks)
        if (-not $ok) { Write-Host ("DBG241 OUT=$out`nAPKS=$($apks -join ',')") }
        return $ok
    } finally {
        Remove-Item Env:\OP16_FAKE_DIGESTS_LOCKED -ErrorAction SilentlyContinue
    }
}

Test-Case 'v2.5.0: вердикт разблокировки загрузчика (unlockprep), адаптивные Service/Root и скрытая история + EN' {
    Reset-Fake
    $uVivo = With-Device 'vivo' { Run @('unlockprep') }
    $uLin  = With-Device 'lineage' { Run @('unlockprep') }
    $uCn   = Run @('unlockprep')
    $vOk = ($uVivo -match 'Вердикт:\s+ЗАКРЫТО') -and ($uLin -match 'Официально разблокируем') -and ($uCn -match 'Deep Testing')
    $aiRu = Run @('unlockprep', '-AiPrompt')
    $aiRootRu = Run @('root', '-AiPrompt')
    $aiOk = ($aiRu -match 'PYB110') -and ($aiRu -match '6\.18\.21') -and ($aiRu -match 'Bootloader') -and ($aiRootRu -match 'init_boot\.img')

    $env:OP16_LANG = 'en'
    $enUl = With-Device 'vivo' { Run @('unlockprep') }
    $aiEn = Run @('unlockprep', '-AiPrompt')
    $aiRootEn = Run @('root', '-AiPrompt')
    $env:OP16_LANG = 'ru'
    $enOk = ($enUl -match 'Verdict:\s+(?:CLOSED|LOCKED)') -and ($aiEn -match 'Bootloader') -and ($aiRootEn -match 'init_boot\.img') -and (($enUl + $aiEn + $aiRootEn) -notmatch '\p{IsCyrillic}')

    if (-not ($vOk -and $aiOk -and $enOk)) {
        Write-Host ("DBG25 vOk=$vOk aiOk=$aiOk enOk=$enOk`nUVIVO=$uVivo`nULIN=$uLin`nUCN=$uCn`nAIRU=$aiRu`nENUL=$enUl")
    }
    return ($vOk -and $aiOk -and $enOk)
}

Test-Case 'v2.5.1: un-hardcoded Show-RootInfo/romwatch, EN/RU AI Prompt с Custom/Global ROM и Find-CustomRomCandidates' {
    Reset-Fake
    $rGlobal = With-Device 'oppo' { Run @('root') }
    $noPybLeak = ($rGlobal -notmatch 'PYB110|ColorOS-Globalizer|CVE-2026-98260')
    $aiRu = With-Device 'hyperos' { Run @('unlockprep', '-AiPrompt') }
    $aiEn = With-Lang 'en' { With-Device 'hyperos' { Run @('unlockprep', '-AiPrompt') } }
    $romSectionOk = ($aiRu -match 'nuwa') -and ($aiRu -match 'Global ROM|кастомн') -and ($aiEn -match 'nuwa') -and ($aiEn -match 'Custom ROMs & Global') -and ($aiEn -notmatch '\p{IsCyrillic}')

    $romFlowEn = With-Lang 'en' {
        With-Device 'lineage' {
            & {
                $script:Root = $Root
                . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
                . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
                . (Join-Path $Root 'lib\device.ps1'); . (Join-Path $Root 'lib\globalize.ps1'); . (Join-Path $Root 'lib\analyzer.ps1')
                $roms = Find-CustomRomCandidates -SkipNetwork
                $fl = Get-RomFlashFlow
                return ("ROMS=" + @($roms.Items).Count + ";LOCK=" + $fl.Unlock.BootState + ";ISUN=" + $fl.IsUnlocked)
            }
        }
    }
    $rwOut = powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root 'tools\romwatch.ps1') 2>&1 | Out-String
    $noDefaultPyb = ($rwOut -notmatch 'PYB110')
    $candOk = ($romFlowEn -match 'ROMS=[2-9]') -and ($romFlowEn -match 'LOCK=(Locked|Unlocked)')

    if (-not ($noPybLeak -and $romSectionOk -and $noDefaultPyb -and $candOk)) {
        Write-Host ("DBG251 noPybLeak=$noPybLeak romSectionOk=$romSectionOk noDefaultPyb=$noDefaultPyb candOk=$candOk`nRGLOBAL=$rGlobal`nAIRU=$aiRu`nAIEN=$aiEn`nROMFLOW=$romFlowEn`nRW=$rwOut")
    }
    return ($noPybLeak -and $romSectionOk -and $noDefaultPyb -and $candOk)
}

Test-Case 'v2.5.2: конструктор Root-патча (8-путевой GMS, анти-HANS battery XML, ExpFeatures и без мусора)' {
    Reset-Fake
    $out = Run @('rootpatch', '-ExpFeatures', '-Carrier')
    $zipPath = Join-Path $Tmp 'data\modules\op16-global-patch.zip'
    if (-not (Test-Path -LiteralPath $zipPath)) { return $false }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $arc = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $entryNames = @($arc.Entries | ForEach-Object { $_.FullName })
        $readEntry = {
            param([string]$Name)
            $e = $arc.Entries | Where-Object { $_.FullName -eq $Name } | Select-Object -First 1
            if (-not $e) { return '' }
            $sr = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8)
            try { return $sr.ReadToEnd() } finally { $sr.Dispose() }
        }
        $applyTxt = & $readEntry 'apply.sh'
        $sysProp = & $readEntry 'system.prop'
        $hasPaths = ($applyTxt -match '/my_bigball/etc/permissions/oplus_google_cn_gms_features\.xml') -and ($applyTxt -match '/my_heytap/etc/permissions/my_heytap_cn_gms_features\.xml')
        $hasHans = ($applyTxt -match 'oplusfeature\.region_cn\.com\.oplus\.battery\.xml') -and ($applyTxt -match 'hans_restriction')
        $hasExp = ($applyTxt -match 'com\.oppo\.features_allnet_android\.xml') -and ($applyTxt -match 'oppo\.version\.exp') -and ('files/oplus_google_lens_config.xml' -in $entryNames)
        $hasProps = ($sysProp -match 'persist\.dbg\.allow_ims_off=1') -and ($sysProp -match 'ro\.opa\.eligible_device=true') -and ($sysProp -match 'ro\.oplus\.wifi\.11be_disabled=0')
        $safeClean = ($sysProp -notmatch 'OnePlus 15T') -and ($applyTxt -notmatch 'pm uninstall')
        $ok = ($out -match 'ZIP-модуль собран') -and $hasPaths -and $hasHans -and $hasExp -and $hasProps -and $safeClean
        if (-not $ok) {
            Write-Host ("DBG252 paths=$hasPaths hans=$hasHans exp=$hasExp props=$hasProps safe=$safeClean`nENTRIES=$($entryNames -join ',')`nSYS=$sysProp")
        }
        return $ok
    } finally {
        $arc.Dispose()
    }
}

Test-Case 'v2.5.3: диагностика ADB-таймаута/unauthorized/offline и кеш пакетов в точке восстановления' {
    Reset-Fake
    $res = & {
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\journal.ps1')
        $script:Lang = 'ru'; $script:MsgCache = @{}
        $ruTo  = Format-AdbError 'adb не ответил за 65 с: -s 3B169 shell pm list packages --user 0'
        $ruUna = Format-AdbError 'adb: device unauthorized.'
        $ruOff = Format-AdbError 'adb: device offline'
        $ruSec = Format-AdbError 'java.lang.SecurityException: Permission denial: WRITE_SECURE_SETTINGS'
        $script:Lang = 'en'; $script:MsgCache = @{}
        $enTo  = Format-AdbError 'adb did not respond within 65 s: shell pm list packages'
        $enUna = Format-AdbError 'adb: device unauthorized.'
        $enOff = Format-AdbError 'adb: device offline'
        $script:Lang = 'ru'; $script:MsgCache = @{}
        $snap = New-RestorePoint -Reason 'test253' -Packages @('com.heytap.browser')
        $ruOk = ($ruTo -match 'мониторинг разрешений') -and ($ruUna -match 'Разрешить отладку') -and ($ruOff -match 'Передача файлов') -and ($ruSec -match 'Настройки безопасности')
        $enOk = ($enTo -match 'Disable permission monitoring') -and ($enUna -match 'Allow USB Debugging') -and ($enOff -match 'File Transfer') -and (($enTo + $enUna + $enOff) -notmatch '\p{IsCyrillic}')
        $snapOk = ($null -ne $snap.Installed) -and ($snap.Installed.Count -gt 10) -and ($null -ne $snap.Disabled)
        if (-not ($ruOk -and $enOk -and $snapOk)) {
            Write-Host ("DBG253 ruOk=$ruOk enOk=$enOk snapOk=$snapOk`nRUTO=$ruTo`nENTO=$enTo")
        }
        return ($ruOk -and $enOk -and $snapOk)
    }
    return [bool]$res
}

Test-Case 'v2.5.4: Resolve-JavaExeForJar определяет Java 21+ через release/JAVA_HOME без NativeCommandError' {
    Reset-Fake
    $res = & {
        $ErrorActionPreference = 'Stop'
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\apps.ps1')
        $fakeHome = Join-Path $Tmp 'fake-temurin-21'
        $fakeBin = Join-Path $fakeHome 'bin'
        New-Item -ItemType Directory -Path $fakeBin -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $fakeHome 'release') -Value 'JAVA_VERSION="21.0.13.1"' -Encoding ASCII
        Set-Content -LiteralPath (Join-Path $fakeBin 'javaw.exe') -Value '' -Encoding ASCII
        $oldJh = $env:JAVA_HOME
        $env:JAVA_HOME = $fakeHome
        try {
            $j = Resolve-JavaExeForJar -MinMajor 21
            return ($j.Found -and $j.Version -ge 21 -and ($j.Exe -match 'javaw\.exe$'))
        } finally {
            $env:JAVA_HOME = $oldJh
        }
    }
    return [bool]$res
}

Test-Case 'v2.5.5: Export-AdbToProcessEnv пробрасывает папку adb в PATH и ANDROID_HOME' {
    Reset-Fake
    $res = & {
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        $fakeSdk = Join-Path $Tmp 'sdk-env'
        $fakePt = Join-Path $fakeSdk 'platform-tools'
        New-Item -ItemType Directory -Path $fakePt -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $fakePt 'adb.exe') -Value '' -Encoding ASCII
        $script:AdbPath = Join-Path $fakePt 'adb.exe'
        $oldPath = $env:PATH; $oldAh = $env:ANDROID_HOME; $oldSr = $env:ANDROID_SDK_ROOT
        $env:ANDROID_HOME = ''; $env:ANDROID_SDK_ROOT = ''
        try {
            $dir = Export-AdbToProcessEnv
            $inPath = (@($env:PATH -split ';') -contains $fakePt)
            return ($dir -eq $fakePt) -and $inPath -and ($env:ANDROID_HOME -eq $fakeSdk) -and ($env:ANDROID_SDK_ROOT -eq $fakeSdk)
        } finally {
            $env:PATH = $oldPath; $env:ANDROID_HOME = $oldAh; $env:ANDROID_SDK_ROOT = $oldSr
        }
    }
    return [bool]$res
}

Test-Case 'vivo OriginOS 7: профиль, HardBlock, packages-vivo.csv, UI-разметка уведомлений, Parse-AppOpsMode, SmartAds и Format-AdbError' {
    Reset-Fake
    $res = & {
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\device.ps1'); . (Join-Path $Root 'lib\journal.ps1')
        . (Join-Path $Root 'lib\notify.ps1'); . (Join-Path $Root 'lib\smartads.ps1')
        . (Join-Path $Root 'lib\debloat.ps1')

        $prof = Get-DeviceProfile -Props @{
            'ro.product.brand'            = 'vivo'
            'ro.product.manufacturer'     = 'vivo'
            'ro.product.model'            = 'V2405A'
            'ro.product.device'           = 'PD2405'
            'ro.build.display.id'         = 'PD2405_A_17.2.14.2.W10'
            'ro.vivo.os.build.display.id' = 'OriginOS 7'
            'ro.vivo.os.version'          = '17.0'
            'ro.vivo.product.overseas'    = 'no'
        }
        $feat = Get-FeatureSupport -Profile $prof
        $profOk = $prof.IsVivo -and $prof.IsCn -and ($prof.RomFamily -eq 'originos') -and ($prof.CsvFamily -eq 'vivo') -and
                  ($prof.Level -eq 'tested') -and $feat.Notifications -and $feat.Battery -and $feat.Ads -and $feat.Autostart

        $hbOk = $script:VivoHardBlock.ContainsKey('com.vivo.systemuiplugin') -and
                $script:VivoHardBlock.ContainsKey('com.vivo.pem') -and
                $script:VivoHardBlock.ContainsKey('com.vivo.abe')

        $csvPath = Join-Path $Root 'config\packages-vivo.csv'
        $csv = @(Import-Csv -LiteralPath $csvPath -Encoding UTF8)
        $hbHit = @($csv | Where-Object { $script:VivoHardBlock.ContainsKey($_.package) }).Count
        $recHiboard = ($csv | Where-Object { $_.package -eq 'com.vivo.hiboard' }).recommend
        $recMag     = ($csv | Where-Object { $_.package -eq 'com.vivo.magazine' }).recommend
        $recTips    = ($csv | Where-Object { $_.package -eq 'com.vivo.Tips' }).recommend
        $csvOk = ($csv.Count -ge 40) -and ($hbHit -eq 0) -and ($recHiboard -eq '0') -and ($recMag -eq '0') -and ($recTips -eq '1')

        $opOk = ((Parse-AppOpsMode -Output 'Uid mode: POST_NOTIFICATION: ignore' -Op 'POST_NOTIFICATION') -eq 'ignore') -and
                ((Parse-AppOpsMode -Output 'WAKE_LOCK: allow; time=+2h3m4s ago' -Op 'WAKE_LOCK') -eq 'allow') -and
                ((Parse-AppOpsMode -Output 'No operations.' -Op 'RUN_IN_BACKGROUND') -eq 'default') -and
                ((Parse-AppOpsMode -Output 'Error: No UID for com.fake in user 0' -Op 'WAKE_LOCK') -eq '')

        $adP = Get-SmartAdProfile -Profile $prof
        $adOk = ($adP.Flags.Count -eq 9) -and ($adP.PureAdPkgs -notcontains 'com.vivo.abe') -and ($adP.UiRecipes.Count -ge 2) -and ($adP.StorePkgs -contains 'com.vivo.magazine')

        $script:Lang = 'ru'; $script:MsgCache = @{}
        $errMsg = Format-AdbError 'java.lang.SecurityException: Cannot disable com.vivo.hiboard no root permission'
        $errOk = ($errMsg -match 'OriginOS') -and ($errMsg -match 'без root')

        [xml]$originXml = @'
<hierarchy rotation="0">
  <node class="android.widget.FrameLayout" package="com.vivo.systemuiplugin">
    <node class="android.widget.Switch" checked="false" checkable="false" clickable="true" enabled="true" resource-id="">
      <node class="android.widget.TextView" resource-id="com.vivo.systemuiplugin:id/title" text="Разрешить уведомления" />
      <node class="android.widget.Switch" resource-id="com.vivo.systemuiplugin:id/switch_btn" checked="true" checkable="true" enabled="true" bounds="[900,100][1000,180]" />
    </node>
    <node class="android.widget.CheckBox" resource-id="com.vivo.systemuiplugin:id/chk_nightPearl_notification" checked="false" checkable="true" enabled="true" bounds="[100,300][300,450]" />
    <node class="android.widget.CheckBox" resource-id="com.vivo.systemuiplugin:id/chk_keyguard_notification" checked="true" checkable="true" enabled="true" bounds="[400,300][600,450]" />
    <node class="android.widget.CheckBox" resource-id="com.vivo.systemuiplugin:id/chk_top_preview" checked="false" checkable="true" enabled="true" bounds="[700,300][900,450]" />
  </node>
</hierarchy>
'@
        $st = Get-ScreenState -Xml $originXml
        $uiOk = $st.ContainsKey('allow') -and ($st['allow'].Value -eq $true) -and
                $st.ContainsKey('aod') -and ($st['aod'].Value -eq $false) -and
                $st.ContainsKey('lock') -and ($st['lock'].Value -eq $true) -and
                $st.ContainsKey('banner') -and ($st['banner'].Value -eq $false)

        if (-not ($profOk -and $hbOk -and $csvOk -and $opOk -and $adOk -and $errOk -and $uiOk)) {
            Write-Host ("DBGVIVO profOk=$profOk hbOk=$hbOk csvOk=$csvOk opOk=$opOk adOk=$adOk errOk=$errOk uiOk=$uiOk")
        }
        return ($profOk -and $hbOk -and $csvOk -and $opOk -and $adOk -and $errOk -and $uiOk)
    }
    return [bool]$res
}

Test-Case '2.6.0: OTA-Pulse в каталоге, обработка new state: default и подсказка Экран -1 на ColorOS 17 (RU + EN)' {
    Reset-Fake
    $cat = Get-Content -LiteralPath (Join-Path $Root 'config\catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $ota = @($cat.items | Where-Object { $_.id -eq 'ota_pulse' }) | Select-Object -First 1
    $catOk = ($null -ne $ota) -and ($ota.package -eq 'com.abhinav.otapulse') -and ($ota.repo -eq 'RemuruSama/OTA-Pulse')

    $errChk = & {
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths

        $script:Lang = 'ru'; $script:MsgCache = @{}
        $ruDef = Format-AdbError 'Package com.coloros.assistantscreen new state: default'
        $ruTo  = Format-AdbError 'adb не ответил за 65 с: shell pm list packages'
        $ruOk  = ($ruDef -match 'ColorOS' -and $ruDef -match 'default') -and ($ruTo -match 'Отладку по USB' -and $ruTo -match 'Опционально')

        $script:Lang = 'en'; $script:MsgCache = @{}
        $enDef = Format-AdbError 'Package com.coloros.assistantscreen new state: default'
        $enTo  = Format-AdbError 'adb did not respond within 65 s: shell pm list packages'
        $enOk  = ($enDef -match 'ColorOS' -and $enDef -notmatch '\p{IsCyrillic}') -and ($enTo -match 'USB debugging' -and $enTo -match 'Optional' -and $enTo -notmatch '\p{IsCyrillic}')
        return [pscustomobject]@{ RuOk = $ruOk; EnOk = $enOk }
    }

    Reset-Fake
    $ruOut = With-Device 'blocked' { Run @('display', '-Action', 'feed_off') }
    $hintRuOk = ($ruOut -match 'Экран -1') -and ($ruOut -match 'Shizuku \+ Canta')

    Reset-Fake
    $enOut = With-Lang 'en' { With-Device 'blocked' { Run @('display', '-Action', 'feed_off') } }
    $hintEnOk = ($enOut -match 'Quick Glance') -and ($enOut -match 'Shizuku \+ Canta') -and ($enOut -notmatch '\p{IsCyrillic}')

    if (-not ($catOk -and $errChk.RuOk -and $errChk.EnOk -and $hintRuOk -and $hintEnOk)) {
        Write-Host ("DBG260 catOk=$catOk ruOk=$($errChk.RuOk) enOk=$($errChk.EnOk) hintRuOk=$hintRuOk hintEnOk=$hintEnOk")
    }
    return ($catOk -and $errChk.RuOk -and $errChk.EnOk -and $hintRuOk -and $hintEnOk)
}

Test-Case '2.6.0b: ColorGoogle (только ColorOS CN), docs/wiki и ReZygisk/KriZygisk' {
    Reset-Fake
    $cat = Get-Content -LiteralPath (Join-Path $Root 'config\catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $cg = @($cat.items | Where-Object { $_.id -eq 'colorgoogle' }) | Select-Object -First 1
    $ks = @($cat.items | Where-Object { $_.id -eq 'komi_store' }) | Select-Object -First 1
    $catOk = ($null -ne $cg) -and ($cg.package -eq 'dev.evoker.homeholdcts') -and ($cg.repo -eq 'joeyandu/ColorGoogle') -and
             ($null -ne $ks) -and ($ks.package -eq 'zed.rainxch.githubstore') -and ($ks.repo -eq 'komi-store/komi-store')

    $ruGuard = With-Device 'hyperos' { Run @('colorgoogle', '-Action', 'status') }
    $enGuard = With-Lang 'en' { With-Device 'lineage' { Run @('colorgoogle', '-Action', 'status') } }
    $guardOk = ($ruGuard -match 'CN-прошивках ColorOS') -and ($enGuard -match 'CN ColorOS') -and ($enGuard -notmatch '\p{IsCyrillic}')

    $wikiDir = Join-Path $Root 'docs\wiki'
    $w1 = Get-Content -LiteralPath (Join-Path $wikiDir '01-glossary-root-and-adb.md') -Raw -Encoding UTF8
    $w2 = Get-Content -LiteralPath (Join-Path $wikiDir '02-local-ota-and-updates.md') -Raw -Encoding UTF8
    $wikiOk = (Test-Path -LiteralPath (Join-Path $wikiDir 'README.md')) -and
              ($w1 -match 'PerformanC/ReZygisk') -and ($w1 -match 'krilikd-factory/KriZygisk') -and
              ($w2 -match 'Установить на устройство') -and ($w2 -match 'Wi-Fi')

    $guiTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\gui.ps1') -Raw -Encoding UTF8
    $guiOk = ($guiTxt -match 'coloros_cn_search') -and ($guiTxt -match 'Gui-WikiDialog') -and ($guiTxt -match 'Gui-LocalOtaGuideDialog') -and ($guiTxt -match 'Gui-ColorGoogleDialog')

    if (-not ($catOk -and $guardOk -and $wikiOk -and $guiOk)) {
        Write-Host ("DBG260B catOk=$catOk guardOk=$guardOk wikiOk=$wikiOk guiOk=$guiOk")
    }
    return ($catOk -and $guardOk -and $wikiOk -and $guiOk)
}

Test-Case 'Единая база шаблонов app-presets.json: валидация, ru_all, маски/исключения и names.json' {
    $cfgPath = Join-Path $Root 'config\app-presets.json'
    $namesPath = Join-Path $Root 'config\names.json'
    if (-not (Test-Path -LiteralPath $cfgPath)) { return $false }
    $cfg = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $namesJson = Get-Content -LiteralPath $namesPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $groupIds = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $nameSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($np in $namesJson.PSObject.Properties) { if ($np.Value) { [void]$nameSet.Add($np.Name) } }

    if (@($cfg.groups).Count -lt 20) { return $false }
    foreach ($g in $cfg.groups) {
        if (-not $groupIds.Add([string]$g.id)) { return $false }
        if (-not $g.title_ru -or -not $g.title_en) { return $false }
        $seenPkg = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($pkg in @($g.packages)) {
            if (-not $seenPkg.Add([string]$pkg)) { return $false }
            if (-not $nameSet.Contains([string]$pkg)) { return $false }
        }
    }

    $ruAllRaw = @($cfg.groups | Where-Object { $_.id -eq 'ru_all' }) | Select-Object -First 1
    if (-not $ruAllRaw -or @($ruAllRaw.packages).Count -ne 0 -or @($ruAllRaw.patterns).Count -ne 0 -or @($ruAllRaw.include_groups).Count -ne 19) {
        return $false
    }

    $script:Root = $Root
    . (Join-Path $Root 'lib\core.ps1')
    . (Join-Path $Root 'lib\i18n.ps1')
    . (Join-Path $Root 'lib\presets.ps1')
    Reset-AppPresetsCache

    $matchedAll = @(Get-PresetMatchedPackages -GroupId 'ru_all' -CandidatePackages @('ru.yandex.taxi', 'ru.sberbankmobile', 'org.telegram.messenger', 'com.v2ray.ang', 'com.unknown.app'))
    if ($matchedAll.Count -ne 4 -or ($matchedAll -notcontains 'ru.yandex.taxi') -or ($matchedAll -contains 'com.unknown.app')) { return $false }

    $banks = Resolve-AppPresetGroup -GroupId 'ru_banks'
    $bankOk = (Test-PackageMatchesPreset -Package 'ru.sberbankmobile_alpha' -Group $banks) -and
              (Test-PackageMatchesPreset -Package 'ru.alfabank.custom_build' -Group $banks) -and
              (-not (Test-PackageMatchesPreset -Package 'ru.vtb24000.fake' -Group $banks))

    $social = Resolve-AppPresetGroup -GroupId 'social_video'
    $socOk = (Test-PackageMatchesPreset -Package 'app.revanced.android.youtube' -Group $social) -and
             (-not (Test-PackageMatchesPreset -Package 'app.revanced.android.gms' -Group $social))

    return ($bankOk -and $socOk)
}

Test-Case 'Уведомления и Батарея: статусы Разрешено/Запрещено/Оптимизировано, защита GMS и CLI -Preset' {
    Reset-Fake
    $env:OP16_FAKE_LEGACY_BAN = 'com.legacy.banned.app'
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.ApartmentState = 'STA'
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        try {
            [void]$ps.AddScript(@'
                param($RootDir, $AdbPath)
                $ErrorActionPreference = 'Stop'
                $script:Root = $RootDir
                $script:GuiActive = $false
                $script:AdbPath = $AdbPath
                $script:Serial = $null
                $script:OptSerial = $null
                . (Join-Path $RootDir 'lib\core.ps1')
                Initialize-Paths
                . (Join-Path $RootDir 'lib\device.ps1')
                . (Join-Path $RootDir 'lib\journal.ps1')
                . (Join-Path $RootDir 'lib\debloat.ps1')
                . (Join-Path $RootDir 'lib\scan.ps1')
                . (Join-Path $RootDir 'lib\presets.ps1')
                . (Join-Path $RootDir 'lib\notify.ps1')
                . (Join-Path $RootDir 'lib\battery.ps1')
                . (Join-Path $RootDir 'lib\extras.ps1')
                . (Join-Path $RootDir 'lib\i18n.ps1')
                . (Join-Path $RootDir 'lib\i18n-dict.ps1')
                . (Join-Path $RootDir 'lib\i18n-extra.ps1')

                Select-Device | Out-Null
                Enable-AppNotifications -Package 'org.telegram.messenger'
                $rows = Invoke-Scan -Quiet
                $stTg = Get-AppNotificationStatus -Row $rows['org.telegram.messenger']
                $stEx = Get-AppNotificationStatus -Row $rows['com.example.game']
                if ($stTg -ne 'allowed' -or $stEx -ne 'denied') { return $false }

                $bundle = Get-NotificationStateBundle
                if (-not $bundle -or -not $bundle.Banned.ContainsKey('com.legacy.banned.app')) { return $false }

                Set-AppRestricted -Package 'com.google.android.gms' -NoSnapshot
                $bs1 = Get-BatteryStateMap
                if ((Get-AppBatteryStatus -Package 'com.google.android.gms' -BatteryState $bs1).Status -ne 'allowed') { return $false }
                if ((Get-AppBatteryStatus -Package 'com.example.game' -BatteryState $bs1).Status -ne 'optimized') { return $false }

                $snapDir = Get-SnapshotDir
                $beforeIds = @(Get-ChildItem -LiteralPath $snapDir -Filter '*.json' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
                Start-Sleep -Seconds 1
                Invoke-BatteryCli -Preset 'ru_all' -Restrict
                $afterIds = @(Get-ChildItem -LiteralPath $snapDir -Filter '*.json' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
                $newSnaps = @($afterIds | Where-Object { $beforeIds -notcontains $_ })
                if ($newSnaps.Count -ne 1) { return $false }

                $bs2 = Get-BatteryStateMap
                if ((Get-AppBatteryStatus -Package 'ru.rostel' -BatteryState $bs2).Status -ne 'restricted') { return $false }

                Invoke-NotifyCli -Preset 'ai_apps'
                Invoke-BatteryCli -Preset 'ai_apps' -Restrict
                return $true
'@).AddArgument($Root).AddArgument($Fake)
            $res = @($ps.Invoke())
            return ($res.Count -gt 0 -and $res[-1] -eq $true)
        } finally {
            $ps.Dispose()
            $rs.Dispose()
        }
    } finally {
        Remove-Item Env:\OP16_FAKE_LEGACY_BAN -ErrorAction SilentlyContinue
    }
}

Test-Case 'GUI WinForms, EN-локализация пресетов и UTF-8 BOM' {
    $utfTargets = @('config\app-presets.json', 'config\names.json', 'lib\presets.ps1', 'lib\core.ps1', 'lib\scan.ps1', 'lib\notify.ps1', 'lib\battery.ps1', 'lib\extras.ps1', 'lib\gui.ps1', 'lib\i18n-extra.ps1', 'toolkit.ps1')
    foreach ($rel in $utfTargets) {
        $bytes = [IO.File]::ReadAllBytes((Join-Path $Root $rel))
        if ($bytes.Length -lt 3 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF) { return $false }
    }

    Reset-Fake
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    try {
        [void]$ps.AddScript(@'
            param($RootDir, $AdbPath)
            $ErrorActionPreference = 'Stop'
            Add-Type -AssemblyName System.Windows.Forms
            Add-Type -AssemblyName System.Drawing
            $script:Root = $RootDir
            $script:GuiActive = $false
            $script:AdbPath = $AdbPath
            $script:Serial = $null
            $script:OptSerial = $null
            . (Join-Path $RootDir 'lib\core.ps1')
            Initialize-Paths
            . (Join-Path $RootDir 'lib\device.ps1')
            . (Join-Path $RootDir 'lib\journal.ps1')
            . (Join-Path $RootDir 'lib\debloat.ps1')
            . (Join-Path $RootDir 'lib\scan.ps1')
            . (Join-Path $RootDir 'lib\presets.ps1')
            . (Join-Path $RootDir 'lib\notify.ps1')
            . (Join-Path $RootDir 'lib\battery.ps1')
            . (Join-Path $RootDir 'lib\wizard.ps1')
            . (Join-Path $RootDir 'lib\theme.ps1')
            . (Join-Path $RootDir 'lib\i18n.ps1')
            . (Join-Path $RootDir 'lib\i18n-dict.ps1')
            . (Join-Path $RootDir 'lib\i18n-extra.ps1')
            . (Join-Path $RootDir 'lib\gui-tools.ps1')
            . (Join-Path $RootDir 'lib\gui.ps1')

            Select-Device | Out-Null
            Enable-AppNotifications -Package 'org.telegram.messenger'
            $rows = Invoke-Scan -Quiet
            $script:ScanRows = $rows
            $script:DpiScale = 1.0
            $form = New-Object System.Windows.Forms.Form
            $script:Gui = @{
                Form           = $form
                Theme          = (Get-Theme 'dark')
                Themed         = New-Object System.Collections.Generic.List[object]
                Buttons        = New-Object System.Collections.Generic.List[object]
                CapButtons     = New-Object System.Collections.Generic.List[object]
                ComboPainters  = New-Object System.Collections.Generic.List[object]
                ScrollOverlays = New-Object System.Collections.Generic.List[object]
                TabButtons     = New-Object System.Collections.Generic.List[object]
                TabPages       = New-Object System.Collections.Generic.List[object]
                BatteryUsage   = @(Get-BatteryUsage)
                BatteryState   = (Get-BatteryStateMap)
                IdleWhitelist  = @()
                BgServices     = @(Get-RunningBgServices)
                UpdatingCombos = $false
            }
            $np = New-Object System.Windows.Forms.ComboBox
            $ns = New-Object System.Windows.Forms.ComboBox; [void]$ns.Items.AddRange(@('Все', 'Разрешено', 'Запрещено')); $ns.SelectedIndex = 0
            $nr = New-Object System.Windows.Forms.ComboBox; [void]$nr.Items.AddRange(@('По важности', 'По числу каналов', 'По имени')); $nr.SelectedIndex = 0
            $nt = New-Object System.Windows.Forms.TextBox
            $nc = New-Object System.Windows.Forms.Label
            $nh = New-Object System.Windows.Forms.Label
            $ng = New-Grid
            New-GridColumn -Grid $ng -Name 'Pick' -Header '' -Weight 5 -Check
            New-GridColumn -Grid $ng -Name 'Name' -Header 'Приложение' -Weight 34
            New-GridColumn -Grid $ng -Name 'Package' -Header 'Пакет' -Weight 30
            New-GridColumn -Grid $ng -Name 'Perm' -Header 'Разрешение' -Weight 12
            New-GridColumn -Grid $ng -Name 'Channels' -Header 'Каналы' -Weight 14

            $bp = New-Object System.Windows.Forms.ComboBox
            $bf = New-Object System.Windows.Forms.ComboBox; [void]$bf.Items.AddRange(@('С расходом', 'Все', 'Активные в фоне (живой)')); $bf.SelectedIndex = 1
            $bs = New-Object System.Windows.Forms.ComboBox; [void]$bs.Items.AddRange(@('Все', 'Разрешено', 'Запрещено', 'Оптимизировано')); $bs.SelectedIndex = 0
            $bt = New-Object System.Windows.Forms.TextBox
            $bc = New-Object System.Windows.Forms.Label
            $bh = New-Object System.Windows.Forms.Label
            $bb = New-Object System.Windows.Forms.Button
            $bg = New-Grid
            New-GridColumn -Grid $bg -Name 'Pick' -Header '' -Weight 5 -Check
            New-GridColumn -Grid $bg -Name 'Name' -Header 'Приложение' -Weight 28
            New-GridColumn -Grid $bg -Name 'Package' -Header 'Пакет' -Weight 26
            New-GridColumn -Grid $bg -Name 'Mah' -Header 'mAh' -Weight 9
            New-GridColumn -Grid $bg -Name 'Mode' -Header 'Фон' -Weight 14
            New-GridColumn -Grid $bg -Name 'Note' -Header 'Примечание' -Weight 18

            foreach ($c in @($np, $ns, $nr, $nt, $nc, $nh, $ng, $bp, $bf, $bs, $bt, $bc, $bh, $bb, $bg)) { $form.Controls.Add($c) }
            $script:Gui.NotifyPreset = $np; $script:Gui.NotifyStatusFilter = $ns; $script:Gui.NotifySort = $nr
            $script:Gui.NotifySearch = $nt; $script:Gui.NotifyCount = $nc; $script:Gui.NotifyPresetHint = $nh; $script:Gui.NotifyGrid = $ng
            $script:Gui.BatteryPreset = $bp; $script:Gui.BatteryFilter = $bf; $script:Gui.BatteryStatusFilter = $bs
            $script:Gui.BatterySearch = $bt; $script:Gui.BatteryCount = $bc; $script:Gui.BatteryPresetHint = $bh
            $script:Gui.BtnBatteryGroupProfile = $bb; $script:Gui.BatteryGrid = $bg

            Gui-RefreshPresetCombos
            if ($np.Items.Count -lt 15) { return $false }

            $ns.SelectedIndex = 1 # Разрешено
            Gui-FillNotify
            if ($ng.Rows.Count -lt 1) { return $false }
            $ns.SelectedIndex = 2 # Запрещено
            Gui-FillNotify
            if ($ng.Rows.Count -lt 1) { return $false }

            # Проверка, что подсказки рекомендаций не затираются вызовом Apply-Language.
            Apply-Language
            for ($i = 0; $i -lt $np.Items.Count; $i++) { if ($np.Items[$i].Id -eq 'ru_banks') { $np.SelectedIndex = $i; break } }
            Gui-FillNotify
            if ($nh.Text -ne 'Рекомендация: включить уведомления') { return $false }

            for ($i = 0; $i -lt $bp.Items.Count; $i++) { if ($bp.Items[$i].Id -eq 'ru_banks') { $bp.SelectedIndex = $i; break } }
            $bf.SelectedIndex = 1
            Gui-FillBattery
            if ($bh.Text -ne 'Рекомендация: Без ограничений (критично для пушей/фона)') { return $false }
            $bp.SelectedIndex = 0

            $bf.SelectedIndex = 2 # RAM/svc
            $bs.SelectedIndex = 0
            Gui-FillBattery
            if ($bg.Rows.Count -lt 1) { return $false }

            Set-Lang 'en'
            Reset-AppPresetsCache
            Gui-RefreshPresetCombos
            foreach ($g in (Get-AppPresetGroups)) {
                if ($g.Title -match '[\u0400-\u04FF]' -or $g.Description -match '[\u0400-\u04FF]') { return $false }
            }
            for ($i = 0; $i -lt $bp.Items.Count; $i++) { if ($bp.Items[$i].Id -eq 'ai_apps') { $bp.SelectedIndex = $i; break } }
            $bf.SelectedIndex = 1
            Gui-FillBattery
            if ($bg.Rows.Count -ne 0) { return $false }
            if ($bc.Text -match '[\u0400-\u04FF]' -or $bp.GetItemText($bp.SelectedItem) -match '[\u0400-\u04FF]') { return $false }
            if ($bh.Text -match '[\u0400-\u04FF]' -or $bh.Text -notlike 'Recommended:*') { return $false }
            if ($nh.Text -match '[\u0400-\u04FF]' -or $nh.Text -notlike 'Recommended:*') { return $false }
            if (-not (Test-IsBatteryProtectedPackage -Package 'com.android.systemui')) { return $false }

            $form.Dispose()
            return $true
'@).AddArgument($Root).AddArgument($Fake)
        $res = @($ps.Invoke())
        return ($res.Count -gt 0 -and $res[-1] -eq $true)
    } finally {
        $ps.Dispose()
        $rs.Dispose()
    }
}

Test-Case 'Temp-Root (Stellar/SukiSU Nova/Shark-en), парсер GKI, OEM-фильтр transfer и новая Вики' {
    $cat = Get-Content -LiteralPath (Join-Path $Root 'config\catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $ids = @($cat.items | ForEach-Object { $_.id })
    $catOk = ($ids -contains 'stellar') -and ($ids -contains 'sukisu_nova') -and ($ids -contains 'shark_en')

    $script:Root = $Root
    . (Join-Path $Root 'lib\i18n.ps1')
    . (Join-Path $Root 'lib\i18n-extra.ps1')
    . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
    . (Join-Path $Root 'lib\device.ps1')
    $g1 = Get-GkiKernelInfo -Kernel '6.18.21-android17-5-gf957accaf563-ab15926176-4k'
    $g2 = Get-GkiKernelInfo -Kernel '5.15.194-android13-8-00019-gf4321180a397-ab15212794'
    $gkiOk = $g1.IsGki -and ($g1.KernelVer -eq '6.18') -and ($g1.AndroidVer -eq '17') -and
             $g2.IsGki -and ($g2.KernelVer -eq '5.15') -and ($g2.AndroidVer -eq '13')

    Reset-Fake
    $enRoot = With-Lang 'en' { Run @('root') }
    $rootEnOk = ($enRoot -match 'GKI 6\.18') -and ($enRoot -match 'Stellar') -and ($enRoot -match 'SukiSU Nova') -and ($enRoot -match 'Shark-en') -and ($enRoot -notmatch '\p{IsCyrillic}')

    $wikiDir = Join-Path $Root 'docs\wiki'
    $w1 = Get-Content -LiteralPath (Join-Path $wikiDir '01-glossary-root-and-adb.md') -Raw -Encoding UTF8
    $w3 = Get-Content -LiteralPath (Join-Path $wikiDir '03-coloros-17-and-colorgogle.md') -Raw -Encoding UTF8
    $w4 = Get-Content -LiteralPath (Join-Path $wikiDir '04-migration-and-root-guide.md') -Raw -Encoding UTF8
    $wikiOk = ($w1 -match 'Shark-en') -and ($w1 -match 'fastbootD') -and ($w3 -match 'SberPay') -and ($w4 -match 'Clone Phone')

    $rmTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\rootmod.ps1') -Raw -Encoding UTF8
    $rmOk = ($rmTxt -match 'modules_update/android_cn_global_patch') -and ($rmTxt -match 'control_cn_gms') -and ($rmTxt -match 'projection\.gearhead')
    $anTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\analyzer.ps1') -Raw -Encoding UTF8
    $stOk = ($anTxt -match 'roro\.stellar\.manager') -and ($anTxt -match 'libstellar\.so')

    $glTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\globalize.ps1') -Raw -Encoding UTF8
    $glOk = ($glTxt -match '\$sdkInt -ge 37') -and ($glTxt -match 'setsid -d') -and ($glTxt -match 'LastBatchStepCount')
    $coreTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\core.ps1') -Raw -Encoding UTF8
    $coreOk = ($coreTxt -match 'app_name\$') -and ($coreTxt -match 'device not found')
    $wikiUxOk = ($w3 -match 'Install Google Services') -and ($w3 -match 'com\.oplus\.appdetail')
    $enGuide = With-Lang 'en' { (T '• Что нажимает тулкит сам, а что — вы на экране:') + ' ' + (T '  ColorOS 17 / Android 17: оставляю com.oplus.appdetail включённым, чтобы в окне Smart Shield не пропадала кнопка «Установить» при установке APK с особыми правами.') }
    $enUxOk = ($enGuide -match 'Install button') -and ($enGuide -notmatch '\p{IsCyrillic}')

    . (Join-Path $Root 'lib\apps.ps1')
    . (Join-Path $Root 'lib\transfer.ps1')
    $icoTest = Get-ApkPreviewIcon -Title 'TestApp' -Package 'com.example.test' -Size 22
    $icoOk = ($null -ne $icoTest) -and ($icoTest.Width -eq 22)
    if ($icoTest) { $icoTest.Dispose() }
    Set-Lang 'ru'
    $m1Ru = Get-TransferMethodDescription -Method 'rootless'
    Set-Lang 'en'
    $m1En = Get-TransferMethodDescription -Method 'rootless'
    $script:Lang = $null
    $m1Ok = ($m1Ru -match 'переустановка') -and ($m1En -match 'reinstall') -and ($m1En -notmatch '\p{IsCyrillic}')
    $appsTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\apps.ps1') -Raw -Encoding UTF8
    $appVerOk = ($appsTxt -match 'AllowAlreadyNewer') -and ($appsTxt -match 'AlreadyNewer')
    $coreErrOk = ($coreTxt -match 'INSTALL_FAILED_VERSION_DOWNGRADE')

    $scanTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\scan.ps1') -Raw -Encoding UTF8
    $scanFixOk = ($scanTxt -match '/del-app/\|/preload/') -and ($scanTxt -match 'isVendorRow')
    $csvTxt = Get-Content -LiteralPath (Join-Path $Root 'config\packages.csv') -Raw -Encoding UTF8
    $csvFixOk = ($csvTxt -match 'tv\.danmaku\.bili') -and ($csvTxt -match 'com\.oneplus\.bbs') -and ($csvTxt -match 'com\.oplus\.olc') -and ($csvTxt -match 'com\.oplus\.pantanal\.ums')
    $gsList = @(Get-GlobalStockReplacements -Profile ([pscustomobject]@{ IsColorOs = $true; IsXiaomi = $false; IsVivo = $false }))
    $gsMi = @(Get-GlobalStockReplacements -Profile ([pscustomobject]@{ IsColorOs = $false; IsXiaomi = $true; IsVivo = $false }))
    $triIdx = $gsList.IndexOf(($gsList | Where-Object { $_.Id -eq 'pack_trichromelibrary64' } | Select-Object -First 1))
    $chrIdx = $gsList.IndexOf(($gsList | Where-Object { $_.Id -eq 'chrome' } | Select-Object -First 1))
    $gsOk = ($gsList.Count -ge 11) -and ($triIdx -ge 0) -and ($chrIdx -gt $triIdx) -and (@($gsList | Where-Object { $_.Id -eq 'pack_calculator2' }).Count -eq 1) -and (@($gsMi | Where-Object { $_.Id -eq 'chrome' }).Count -eq 1)
    $debTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\debloat.ps1') -Raw -Encoding UTF8
    $debSuOk = ($debTxt -match 'CurrentPlanHasRoot') -and ($debTxt -match 'pm disable-user --user 0 ')
    $asbOk = ($ids -contains 'autosystemboost') -and ($anTxt -match 'function Get-AiRootPrompt')
    $enRootPrompt = With-Lang 'en' { Run @('root', '-AiPrompt') }
    $enAiRootOk = ($enRootPrompt -match 'Temp-Root') -and ($enRootPrompt -notmatch '\p{IsCyrillic}')

    if (-not ($catOk -and $gkiOk -and $rootEnOk -and $wikiOk -and $rmOk -and $stOk -and $glOk -and $coreOk -and $wikiUxOk -and $enUxOk -and $icoOk -and $m1Ok -and $appVerOk -and $coreErrOk -and $scanFixOk -and $csvFixOk -and $gsOk -and $debSuOk -and $asbOk -and $enAiRootOk)) {
        Write-Host ("DBGTEMP catOk=$catOk gkiOk=$gkiOk rootEnOk=$rootEnOk wikiOk=$wikiOk rmOk=$rmOk stOk=$stOk glOk=$glOk coreOk=$coreOk wikiUxOk=$wikiUxOk enUxOk=$enUxOk icoOk=$icoOk m1Ok=$m1Ok appVerOk=$appVerOk coreErrOk=$coreErrOk scanFixOk=$scanFixOk csvFixOk=$csvFixOk gsOk=$gsOk debSuOk=$debSuOk asbOk=$asbOk enAiRootOk=$enAiRootOk")
    }
    return ($catOk -and $gkiOk -and $rootEnOk -and $wikiOk -and $rmOk -and $stOk -and $glOk -and $coreOk -and $wikiUxOk -and $enUxOk -and $icoOk -and $m1Ok -and $appVerOk -and $coreErrOk -and $scanFixOk -and $csvFixOk -and $gsOk -and $debSuOk -and $asbOk -and $enAiRootOk)
}

Test-Case 'Расширение шаблонов app-presets.json до 20 групп (582 пакета) и 6 новых категорий' {
    $cfg = Get-Content -LiteralPath (Join-Path $Root 'config\app-presets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ([int]$cfg.version -lt 2 -or @($cfg.groups).Count -lt 20) { return $false }
    $uniq = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($g in $cfg.groups) {
        foreach ($pk in @($g.packages)) { if ($pk) { [void]$uniq.Add([string]$pk) } }
    }
    if ($uniq.Count -lt 580) { return $false }
    foreach ($vPkg in @('wb.partners', 'ru.rt.video.app.mobile', 'gpm.tnt_premier', 'ru.start.androidmobile', 'ru.mts.books.droid', 'ru.mybook', 'ru.domclick.mortgage', 'ru.reso.app', 'ru.mts.mtstv', 'ru.docdoc.mobile')) {
        if (-not $uniq.Contains($vPkg)) { return $false }
    }
    return (& {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1')
        . (Join-Path $Root 'lib\i18n.ps1')
        . (Join-Path $Root 'lib\presets.ps1')
        Reset-AppPresetsCache
        foreach ($gid in @('vk_max_eco', 'work_business', 'crypto_web3', 'health_fitness', 'smart_home_iot', 'media_cinema_gaming')) {
            $grp = Resolve-AppPresetGroup -GroupId $gid
            if (-not $grp -or $grp.ExactSet.Count -lt 15) { return $false }
        }
        $vkMax = Resolve-AppPresetGroup -GroupId 'vk_max_eco'
        $work = Resolve-AppPresetGroup -GroupId 'work_business'
        $crypto = Resolve-AppPresetGroup -GroupId 'crypto_web3'
        $health = Resolve-AppPresetGroup -GroupId 'health_fitness'
        $iot = Resolve-AppPresetGroup -GroupId 'smart_home_iot'
        $media = Resolve-AppPresetGroup -GroupId 'media_cinema_gaming'
        return (
            (Test-PackageMatchesPreset -Package 'ru.oneme.app' -Group $vkMax) -and
            (Test-PackageMatchesPreset -Package 'ru.oneme.business' -Group $vkMax) -and
            (Test-PackageMatchesPreset -Package 'ru.tensor.sbis.crm' -Group $work) -and
            (Test-PackageMatchesPreset -Package 'com.ton_keeper' -Group $crypto) -and
            (Test-PackageMatchesPreset -Package 'ru.mts.smartmed' -Group $health) -and
            (Test-PackageMatchesPreset -Package 'io.homeassistant.companion.android' -Group $iot) -and
            (Test-PackageMatchesPreset -Package 'top.rootu.lampa' -Group $media)
        )
    })
}

Test-Case 'vivo OriginOS 7 (V2405A): глобализация, 12-пунктный чеклист, AOD important/all, Enable-Gms и QuickScreens' {
    Reset-Fake
    $res = & {
        $script:Root = $Root
        $script:GuiActive = $false
        $script:AdbPath = $Fake
        $script:Serial = $null
        $script:OptSerial = $null
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\device.ps1')
        . (Join-Path $Root 'lib\journal.ps1')
        . (Join-Path $Root 'lib\debloat.ps1')
        . (Join-Path $Root 'lib\scan.ps1')
        . (Join-Path $Root 'lib\presets.ps1')
        . (Join-Path $Root 'lib\notify.ps1')
        . (Join-Path $Root 'lib\battery.ps1')
        . (Join-Path $Root 'lib\extras.ps1')
        . (Join-Path $Root 'lib\wizard.ps1')
        . (Join-Path $Root 'lib\globalize.ps1')
        . (Join-Path $Root 'lib\analyzer.ps1')
        . (Join-Path $Root 'lib\smartads.ps1')
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')

        # 1. Расширенный VivoHardBlock, VivoHardBlockPatterns и 76-строчный packages-vivo.csv
        $vp = Get-DeviceProfile -Props @{
            'ro.product.model' = 'V2405A'; 'ro.product.device' = 'PD2405'
            'ro.product.brand' = 'vivo'; 'ro.product.manufacturer' = 'vivo'
            'ro.build.display.id' = 'PD2405_A_17.2.14.2.W10'
            'ro.vivo.os.build.display.id' = 'OriginOS 7'; 'ro.vivo.product.overseas' = 'no'
        }
        $hb = Get-FamilyHardBlock -Profile $vp
        $hbp = @(Get-FamilyHardBlockPatterns -Profile $vp)
        $csv = @(Import-Csv -LiteralPath (Join-Path $Root 'config\packages-vivo.csv') -Encoding UTF8)
        if (-not ($hb.ContainsKey('com.vivo.nfcbaseapp') -and $hb.ContainsKey('com.vivo.fingerprint') -and $hb.ContainsKey('com.vivo.doubleinstance'))) { return $false }
        if ($hbp.Count -lt 4 -or $csv.Count -lt 70) { return $false }
        foreach ($r in $csv) {
            if ($hb.ContainsKey($r.package)) { return $false }
            foreach ($pat in $hbp) { if ($r.package -match $pat) { return $false } }
        }

        # 2. SetupWizardSummary, 12-пунктный GlobalizationStatus на дефолтном девайсе и round-trip AOD
        Select-Device | Out-Null
        $wiz = Get-SetupWizardSummary
        if (-not $wiz -or ($wiz.MessengerPackages -notcontains 'org.telegram.messenger')) { return $false }
        $gPyb = @(Get-GlobalizationStatus)
        $aodPyb = $gPyb | Where-Object { $_.Id -eq 'vivo_aod' } | Select-Object -First 1
        if ($gPyb.Count -ne 12 -or -not $aodPyb -or $aodPyb.StatusKind -ne 'NotNeeded') { return $false }

        $null = Set-ToolSetting -Namespace 'secure' -Key 'allow_notification_applist_v3' -Value 'org.telegram.messenger;ru.sberbankmobile;'
        $aodSt = Get-VivoAodWhitelistState
        if ($aodSt.Key -ne 'allow_notification_applist_v3' -or -not $aodSt.ExistingSet.ContainsKey('org.telegram.messenger') -or -not $aodSt.ExistingSet.ContainsKey('ru.sberbankmobile')) { return $false }
        Invoke-CnPushBoost -Apply -AodWhitelist -AodOnly # non-vivo guard должен безопасно вернуться

        # 3. End-to-end на vivo7 mock profile
        Reset-Fake
        return (With-Device 'vivo7' {
            $script:DeviceProfile = $null
            $script:ScanRows = @{}
            $null = Select-Device
            $wizVivo = Get-SetupWizardSummary
            if (-not $wizVivo -or ($wizVivo.MessengerPackages -notcontains 'org.telegram.messenger') -or ($wizVivo.MessengerPackages -notcontains 'ru.oneme.app')) { return $false }
            $aodImp = @(Get-VivoAodCandidatePackages -Mode 'important')
            $aodAll = @(Get-VivoAodCandidatePackages -Mode 'all')
            if (($aodImp -notcontains 'org.telegram.messenger') -or ($aodImp -notcontains 'ru.oneme.app') -or ($aodImp -notcontains 'ru.sberbankmobile')) { return $false }
            if (($aodImp -contains 'ru.ozon.app.android') -or ($aodImp -contains 'com.google.android.youtube')) { return $false }
            if ($aodAll -notcontains 'ru.ozon.app.android') { return $false }

            $null = Invoke-Sh 'pm disable-user --user 0 com.android.vending'
            $stBefore = @(Get-GlobalizationStatus)
            if (($stBefore | Where-Object { $_.Id -eq 'vivo_aod' }).StatusKind -ne 'Pending') { return $false }
            if (($stBefore | Where-Object { $_.Id -eq 'linkwin' }).StatusKind -ne 'Pending') { return $false }
            if (($stBefore | Where-Object { $_.Id -eq 'nfc' }).StatusKind -ne 'Pending') { return $false }

            Enable-Gms
            $idleNow = @(Get-DeviceIdleWhitelist)
            if ($idleNow -notcontains 'com.android.vending') { return $false }

            Invoke-VivoQuickScreen -Action 'battery'
            Invoke-VivoQuickScreen -Action 'nfc'
            Invoke-VivoQuickScreen -Action 'defaults'
            Invoke-VivoQuickScreen -Action 'aod'
            if (-not (Test-AmStartOk 'Starting: Intent\nStatus: ok')) { return $false }
            if (Test-AmStartOk 'Starting: Intent\nError: Activity class does not exist.') { return $false }

            Invoke-CnPushBoost -Apply -AodWhitelist -AodMode important -AodOnly
            Invoke-GlobalizePreset -Apply
            $stAfter = @(Get-GlobalizationStatus)
            if (($stAfter | Where-Object { $_.Id -eq 'vivo_aod' }).StatusKind -ne 'Applied') { return $false }
            if (($stAfter | Where-Object { $_.Id -eq 'linkwin' }).StatusKind -ne 'Applied') { return $false }
            if (($stAfter | Where-Object { $_.Id -eq 'nfc' }).StatusKind -ne 'Applied') { return $false }
            return $true
        })
    }
    return [bool]$res
}

Test-Case 'AST New-UiFont/GUI, Вики vivo (05) и EN-локализация новых строк без кириллицы' {
    $allPs = @((Get-Item -LiteralPath (Join-Path $Root 'toolkit.ps1'))) + @(Get-ChildItem -LiteralPath (Join-Path $Root 'lib') -Filter '*.ps1' -File)
    $definedFuncs = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $uiFontAllowed = @('Size', 'Style', 'Mono')
    $parsedAsts = @()
    foreach ($pf in $allPs) {
        $tok = $null; $errs = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($pf.FullName, [ref]$tok, [ref]$errs)
        if ($errs -and $errs.Count -gt 0) { return $false }
        $parsedAsts += @{ File = $pf.Name; Ast = $ast }
        foreach ($fn in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
            [void]$definedFuncs.Add($fn.Name)
        }
    }
    foreach ($entry in $parsedAsts) {
        foreach ($cmd in $entry.Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)) {
            $name = $cmd.GetCommandName()
            if (-not $name) { continue }
            if ($name -eq 'New-UiFont') {
                foreach ($el in $cmd.CommandElements) {
                    if ($el -is [System.Management.Automation.Language.CommandParameterAst]) {
                        if ($uiFontAllowed -notcontains $el.ParameterName) { return $false }
                    }
                }
            }
            if ($name -match '^(Gui-|Style-|New-Themed|New-Grid|New-UiFont|New-RestorePoint|Install-SinglePackageFile|Get-ScanRows)') {
                if (-not $definedFuncs.Contains($name) -and $null -eq (Get-Command -Name $name -ErrorAction SilentlyContinue)) { return $false }
            }
        }
    }

    $wVivo = Get-Content -LiteralPath (Join-Path $Root 'docs\wiki\05-vivo-originos-guide.md') -Raw -Encoding UTF8
    $wReadme = Get-Content -LiteralPath (Join-Path $Root 'docs\wiki\README.md') -Raw -Encoding UTF8
    if ($wVivo -notmatch 'allow_notification_applist_v3' -or $wReadme -notmatch '05-vivo-originos-guide\.md') { return $false }

    $wizTxt = Get-Content -LiteralPath (Join-Path $Root 'lib\wizard.ps1') -Raw -Encoding UTF8
    if ($wizTxt -match "'Uninstall'" -or $wizTxt -match 'Get-ScanRows') { return $false }

    return (& {
        $script:Root = $Root
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\presets.ps1')
        . (Join-Path $Root 'lib\globalize.ps1')
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        Set-Lang 'en'
        Reset-AppPresetsCache
        foreach ($g in (Get-AppPresetGroups)) {
            if ($g.Title -match '\p{IsCyrillic}' -or $g.Description -match '\p{IsCyrillic}') { return $false }
        }
        $keys = @(
            'Чеклист твиков глобализации (12 пунктов)', 'Полная глобализация ColorOS / OriginOS (без root)',
            'vivo OriginOS: быстрые экраны настроек', 'OriginOS: белый список иконок уведомлений на AOD',
            'Режим AOD-списка:', 'Только важные приложения (рекомендуется)', 'Все сторонние (-3)',
            'Автозапуск и Связанный запуск', 'Батарея и режим ожидания во сне',
            'Выдать WRITE_SECURE_SETTINGS для SetEdit', '6. vivo / OriginOS',
            'Глобализация vivo OriginOS / FuntouchOS (обзор)', 'Базовая глобализация vivo OriginOS (без root) выполнена.',
            'Часы, браслеты и наушники', 'Питание и режим ожидания во сне (vivo OriginOS)',
            'Настройки NFC-оплаты (vivo OriginOS)', 'Приложения по умолчанию (vivo OriginOS)',
            'Настройки экрана и AOD (vivo OriginOS)', 'Разрешение WRITE_SECURE_SETTINGS для SetEdit',
            'HeySynergy отсутствует или отключён, Link to Windows настроен',
            'nfc_payment_foreground=1, vivo Pay / UnionPay TSM отключены или отсутствуют',
            'Режим -AodOnly предназначен только для vivo / iQOO (OriginOS).',
            ' [Только ColorOS / OriginOS]', ' [Только vivo / iQOO]',
            'V-Appstore (Настройки)', 'Браузер vivo (Настройки)',
            'Время', ' (экран)', 'на батарее: ', 'экран (SoT): ', ' · От зарядки: ', ' · Экран: '
        )
        foreach ($k in $keys) {
            if ((T $k) -match '\p{IsCyrillic}') { Write-Host "DBG_LEAK: $k -> $(T $k)"; return $false }
        }
        if ((T '  Белый список AOD (secure/allow_notification_applist_v3, режим: важные приложения): в списке 2, целевых: 5, отсутствует: 3') -match '\p{IsCyrillic}') { return $false }
        if ((T '  Левый экран (HiBoard): сейчас 1, нужно 0') -match '\p{IsCyrillic}') { return $false }
        Set-Lang 'ru'
        Reset-AppPresetsCache
        return $true
    })
}

Test-Case 'pushboost раздельные флаги (-GmsOnly, -ThirdOnly, -NoGms) и globalize GMS Doze' {
    Reset-Fake
    $gmsOut = Run @('pushboost', '-Apply', '-GmsOnly', '-NoFreezer')
    $gmsOk = ($gmsOut -match 'только GMS в фоне') -and ($gmsOut -match 'Анти-заморозка.*без изменений')

    Reset-Fake
    $thOut = Run @('pushboost', '-Apply', '-ThirdOnly', '-NoFreezer')
    $thOk = ($thOut -match 'только сторонние -3 в фоне, без GMS') -and ($thOut -notmatch 'use_freezer = false')

    Reset-Fake
    $frzOut = Run @('pushboost', '-Apply', '-NoGms', '-GmsOnly')
    $frzOk = ($frzOut -match 'фон пакетов не меняется') -and ($frzOut -match 'анти-заморозка применена')

    Reset-Fake
    $emptyOut = Run @('pushboost', '-Apply', '-NoGms', '-GmsOnly', '-NoFreezer')
    $emptyOk = ($emptyOut -match 'Не выбран ни один пункт')

    Reset-Fake
    $gRev = Run @('globalize')
    $gApp = Run @('globalize', '-Apply')
    $gOk = ($gRev -match 'GMS Doze') -and ($gApp -match 'добавлен в белый список Doze') -and ($gApp -match 'pushboost -Apply')

    $enPb = With-Lang 'en' { Run @('pushboost', '-ThirdOnly', '-NoFreezer') }
    $enGlob = With-Lang 'en' { Run @('globalize') }
    $enGmsLine = ($enGlob -split "`r?`n" | Where-Object { $_ -match 'GMS Doze' }) -join "`n"
    $enOk = ($enPb -match '3rd-party -3 background only') -and ($enPb -notmatch '\p{IsCyrillic}') -and ($enGmsLine -match 'in Doze whitelist') -and ($enGmsLine -notmatch '\p{IsCyrillic}')

    if (-not ($gmsOk -and $thOk -and $frzOk -and $emptyOk -and $gOk -and $enOk)) {
        Write-Host ("DBGPB gms=$gmsOk th=$thOk frz=$frzOk empty=$emptyOk g=$gOk en=$enOk`nGMS=$gmsOut`nTH=$thOut`nFRZ=$frzOut`nEMPTY=$emptyOut`nGREV=$gRev`nGAPP=$gApp`nEN=$enPb")
    }
    return ($gmsOk -and $thOk -and $frzOk -and $emptyOk -and $gOk -and $enOk)
}

Test-Case 'battery -Optimize: аудит, советы и обратимые твики экономии заряда (RU+EN)' {
    Reset-Fake
    $rev = Run @('battery', '-Optimize')
    $revOk = ($rev -match 'Аудит и экономия заряда') -and ($rev -match 'wifi_scan_always_enabled') -and ($rev -match 'Советы по экономии заряда')

    $app = Run @('battery', '-Optimize', '-Apply', '-FreezeCached', '-Timeout60', '-AutoRefresh')
    $appOk = ($app -match 'wifi_scan_always_enabled =') -and ($app -match 'mobile_data_always_on =') -and ($app -match 'Оптимизация экономии заряда завершена') -and ($app -match 'restore -Point')

    $enBat = With-Lang 'en' { Run @('battery', '-Optimize') }
    $enOk = ($enBat -match 'Battery audit & saving') -and ($enBat -match 'Battery-saving tips:') -and ($enBat -notmatch '\p{IsCyrillic}')

    if (-not ($revOk -and $appOk -and $enOk)) {
        Write-Host ("DBGBAT rev=$revOk app=$appOk en=$enOk`nREV=$rev`nAPP=$app`nEN=$enBat")
    }
    return ($revOk -and $appOk -and $enOk)
}

Test-Case 'ColorOS 17: ll_cb_banner vs cb_banner, importance=NONE, ChannelDetails и skip уже настроенных' {
    Reset-Fake
    return (& {
        $script:Root = $Root
        . (Join-Path $Root 'lib\i18n.ps1'); . (Join-Path $Root 'lib\i18n-dict.ps1'); . (Join-Path $Root 'lib\i18n-extra.ps1')
        . (Join-Path $Root 'lib\core.ps1'); Initialize-Paths
        . (Join-Path $Root 'lib\notify.ps1')
        . (Join-Path $Root 'lib\battery.ps1')
        . (Join-Path $Root 'lib\journal.ps1')

        # 1. ll_cb_banner wrapper (checkable=false, checked=false) MUST NOT be matched over cb_banner (checkable=true, checked=true).
        [xml]$c17 = @"
<hierarchy rotation="0">
  <node class="android.widget.LinearLayout" package="com.oplus.notificationmanager" checkable="false" checked="false" bounds="[0,0][1272,2772]">
    <node resource-id="android:id/title" class="android.widget.TextView" text="Разрешить уведомления" package="com.oplus.notificationmanager" bounds="[112,409][950,485]">
      <node resource-id="android:id/switch_widget" class="android.widget.Switch" checkable="true" checked="true" package="com.oplus.notificationmanager" bounds="[1006,405][1160,489]" />
    </node>
    <node resource-id="com.oplus.notificationmanager:id/ll_cb_banner" class="android.widget.LinearLayout" checkable="false" checked="false" package="com.oplus.notificationmanager" bounds="[636,1597][1198,1737]">
      <node resource-id="com.oplus.notificationmanager:id/cb_banner" class="android.widget.CompoundButton" checkable="true" checked="true" package="com.oplus.notificationmanager" bounds="[875,1625][959,1709]" />
    </node>
    <node resource-id="com.oplus.notificationmanager:id/ll_cb_lock" class="android.widget.LinearLayout" checkable="false" checked="false" package="com.oplus.notificationmanager" bounds="[74,1597][636,1737]">
      <node resource-id="com.oplus.notificationmanager:id/cb_lock_screen_notification" class="android.widget.CompoundButton" checkable="true" checked="true" package="com.oplus.notificationmanager" bounds="[313,1625][397,1709]" />
    </node>
  </node>
</hierarchy>
"@
        $st = Get-ScreenState -Xml $c17
        $uiOk = $st.ContainsKey('banner') -and
                ($st['banner'].Node.GetAttribute('resource-id') -eq 'com.oplus.notificationmanager:id/cb_banner') -and
                ($st['banner'].Value -eq $true) -and
                $st.ContainsKey('lock') -and
                ($st['lock'].Node.GetAttribute('resource-id') -eq 'com.oplus.notificationmanager:id/cb_lock_screen_notification') -and
                ($st['lock'].Value -eq $true)

        # 2. Android 17 importance=NONE + ChannelDetails parsing.
        $prevMock = $env:OP16_FAKE_LEGACY_BAN
        try {
            $bundle = Get-NotificationStateBundle
            $chOk = ($null -ne $bundle) -and ($null -ne $bundle.ChannelDetails) -and $bundle.ChannelDetails.ContainsKey('org.telegram.messenger')
        } finally {
            $env:OP16_FAKE_LEGACY_BAN = $prevMock
        }
        $noneMatch = ('  AppSettings: com.example.muted (10453) importance=NONE userSet=false' -match '\bimportance=(?:0|NONE)\b')

        # 3. Set-AppUnrestricted instant skip when already allowed.
        $bs = [pscustomobject]@{
            IdleAll        = @{ 'org.telegram.messenger' = $true }
            IdleUser       = @{ 'org.telegram.messenger' = $true }
            IdleSystem     = @{}
            RestrictedOps  = @{}
            StandbyBuckets = @{}
        }
        $script:Serial = 'FAKE123'
        $skipOut = (Set-AppUnrestricted -Package 'org.telegram.messenger' -NoSnapshot -NoHome -BatteryState $bs *>&1 | Out-String)
        $skipOk = ($skipOut -match 'Уже в режиме')

        # 4. New-RestorePoint collects batched settings keys.
        $snap = New-RestorePoint -Reason 'batched-test' -Packages @('org.telegram.messenger')
        $snapOk = ($null -ne $snap) -and ($snap.Path -and (Test-Path -LiteralPath $snap.Path))

        if (-not ($uiOk -and $chOk -and $noneMatch -and $skipOk -and $snapOk)) {
            Write-Host "DBG_C17 ui=$uiOk ch=$chOk none=$noneMatch skip=$skipOk snap=$snapOk"
        }
        return ($uiOk -and $chOk -and $noneMatch -and $skipOk -and $snapOk)
    })
}

Write-Host ''
Write-Host ('Пройдено: ' + $script:Pass + ', провалено: ' + $script:Fail)
if ($script:Fail -gt 0) { exit 1 }
exit 0
