# fake.ps1 - имитация adb для проверки логики без телефона.
# Состояние хранится в state.json рядом с этим файлом; удалите его для сброса.
# Вариант устройства: переменная OP16_FAKE_DEVICE (oppo, lineage, hyperos, hyperos-eea, blocked).
# Количество устройств: OP16_FAKE_DEVICES=2.
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$StateFile = Join-Path $PSScriptRoot 'state.json'
$Variant = [string]$env:OP16_FAKE_DEVICE
$DeviceCount = 1
if ($env:OP16_FAKE_DEVICES) { [void][int]::TryParse($env:OP16_FAKE_DEVICES, [ref]$DeviceCount) }

$ColorOsAll = @(
    'com.heytap.browser', 'com.heytap.music', 'com.heytap.video', 'com.heytap.news',
    'com.heytap.pictorial', 'com.heytap.market', 'com.heytap.cloud', 'com.heytap.vip',
    'com.heytap.quicksearchbox', 'com.oppo.quicksearchbox', 'com.iflytek.inputmethod',
    'com.coloros.alarmclock', 'com.coloros.calculator', 'com.coloros.weather2',
    'com.coloros.karaoke', 'com.oplus.ocar', 'com.oplus.cardigitalkey',
    'com.oplus.appdetail', 'com.finshell.wallet', 'com.opos.ads', 'com.oplus.statistics.rom',
    'com.oplus.heysynergy', 'com.microsoft.appmanager', 'com.google.android.dialer',
    'com.eg.android.AlipayGphone', 'com.tencent.mm', 'com.tencent.mtt',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'org.telegram.messenger', 'ru.rostel',
    'com.android.launcher', 'com.oplus.account', 'com.example.game', 'com.android.systemui',
    'com.android.settings', 'com.android.phone', 'com.heytap.speechassist'
)
$ColorOsSystem = @(
    'com.heytap.browser', 'com.heytap.music', 'com.heytap.video', 'com.heytap.news',
    'com.heytap.pictorial', 'com.heytap.market', 'com.heytap.cloud', 'com.heytap.vip',
    'com.heytap.quicksearchbox', 'com.oppo.quicksearchbox', 'com.iflytek.inputmethod',
    'com.coloros.alarmclock', 'com.coloros.calculator', 'com.coloros.weather2',
    'com.coloros.karaoke', 'com.oplus.ocar', 'com.oplus.cardigitalkey',
    'com.oplus.appdetail', 'com.finshell.wallet', 'com.opos.ads', 'com.oplus.statistics.rom',
    'com.oplus.heysynergy', 'com.google.android.dialer',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'com.android.launcher', 'com.oplus.account',
    'com.android.systemui', 'com.android.settings', 'com.android.phone', 'com.heytap.speechassist'
)
$ColorOsThird = @('com.example.game', 'org.telegram.messenger', 'ru.rostel', 'com.tencent.mtt', 'com.eg.android.AlipayGphone', 'com.tencent.mm', 'com.microsoft.appmanager')

$XiaomiAll = @(
    'com.miui.analytics', 'com.miui.bugreport', 'com.miui.miservice', 'com.miui.android.fashiongallery',
    'com.mi.globalminusscreen', 'com.miui.videoplayer', 'com.miui.player', 'com.miui.yellowpage',
    'com.xiaomi.mtb', 'com.miui.vsimcore', 'com.miui.touchassistant', 'com.miui.audiomonitor',
    'com.miui.extraphoto', 'com.miui.phrase', 'com.miui.cit', 'com.miui.msa.global', 'com.miui.daemon',
    'com.xiaomi.mipicks', 'com.mi.globalbrowser', 'com.miui.weather2', 'com.miui.gallery',
    'com.miui.cleaner', 'com.xiaomi.joyose', 'com.mi.android.globalFileexplorer', 'com.miui.cloudservice',
    'com.miui.cloudbackup', 'com.miui.calculator', 'com.miui.notes', 'com.miui.compass',
    'com.xiaomi.calendar', 'com.xiaomi.scanner', 'com.miui.screenrecorder', 'com.miui.screenshot',
    'com.miui.mediaeditor', 'com.miui.aod', 'com.miui.misound', 'com.miui.qr', 'com.xiaomi.smarthome',
    'com.mi.healthglobal', 'com.xiaomi.aiservice', 'com.xiaomi.aiasst.vision', 'com.xiaomi.continuity.sdkapp',
    'com.xiaomi.mi_connect.service', 'com.xiaomi.entitlement.o2', 'com.xiaomi.ugd',
    'com.xiaomi.simactivate.service', 'com.xiaomi.trustservice', 'com.miui.euicc', 'com.miui.cotaservice',
    'com.miui.backup', 'com.miui.mishare.connectivity', 'com.xiaomi.mirror', 'com.miui.systemAdSolution',
    'com.miui.securitycenter', 'com.miui.securitycore', 'com.miui.securityadd', 'com.lbe.security.miui',
    'com.miui.home', 'com.miui.powerkeeper', 'com.xiaomi.xmsf', 'com.xiaomi.xmsfkeeper',
    'com.xiaomi.account', 'com.xiaomi.finddevice', 'com.miui.micloudsync', 'com.miui.guardprovider',
    'com.miui.global.packageinstaller', 'com.miui.core', 'com.miui.system', 'com.miui.rom',
    'com.miui.miwallpaper', 'com.miui.miwallpaper.overlay.customize', 'com.android.updater',
    'com.xiaomi.discover', 'com.android.thememanager', 'com.google.android.setupwizard',
    'com.android.provision', 'com.google.android.partnersetup', 'com.xiaomi.phone', 'com.xiaomi.incallui',
    'com.xiaomi.bluetooth', 'com.android.systemui', 'com.android.settings', 'com.android.phone',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'com.xiaomi.market', 'com.taobao.taobao',
    'com.taobao.idlefish', 'org.telegram.messenger', 'com.example.game', 'com.android.launcher'
)
$XiaomiSystem = @(
    'com.miui.analytics', 'com.miui.bugreport', 'com.miui.miservice', 'com.miui.android.fashiongallery',
    'com.mi.globalminusscreen', 'com.miui.videoplayer', 'com.miui.player', 'com.miui.yellowpage',
    'com.xiaomi.mtb', 'com.miui.vsimcore', 'com.miui.touchassistant', 'com.miui.audiomonitor',
    'com.miui.extraphoto', 'com.miui.phrase', 'com.miui.cit', 'com.miui.msa.global', 'com.miui.daemon',
    'com.xiaomi.mipicks', 'com.mi.globalbrowser', 'com.miui.weather2', 'com.miui.gallery',
    'com.miui.cleaner', 'com.xiaomi.joyose', 'com.mi.android.globalFileexplorer', 'com.miui.cloudservice',
    'com.miui.cloudbackup', 'com.miui.calculator', 'com.miui.notes', 'com.miui.compass',
    'com.xiaomi.calendar', 'com.xiaomi.scanner', 'com.miui.screenrecorder', 'com.miui.screenshot',
    'com.miui.mediaeditor', 'com.miui.aod', 'com.miui.misound', 'com.miui.qr', 'com.xiaomi.smarthome',
    'com.mi.healthglobal', 'com.xiaomi.aiservice', 'com.xiaomi.aiasst.vision', 'com.xiaomi.continuity.sdkapp',
    'com.xiaomi.mi_connect.service', 'com.xiaomi.entitlement.o2', 'com.xiaomi.ugd',
    'com.xiaomi.simactivate.service', 'com.xiaomi.trustservice', 'com.miui.euicc', 'com.miui.cotaservice',
    'com.miui.backup', 'com.miui.mishare.connectivity', 'com.xiaomi.mirror',
    'com.miui.securitycenter', 'com.miui.securitycore', 'com.miui.securityadd', 'com.lbe.security.miui',
    'com.miui.home', 'com.miui.powerkeeper', 'com.xiaomi.xmsf', 'com.xiaomi.xmsfkeeper',
    'com.xiaomi.account', 'com.xiaomi.finddevice', 'com.miui.micloudsync', 'com.miui.guardprovider',
    'com.miui.global.packageinstaller', 'com.miui.core', 'com.miui.system', 'com.miui.rom',
    'com.miui.miwallpaper', 'com.miui.miwallpaper.overlay.customize', 'com.android.updater',
    'com.xiaomi.discover', 'com.android.thememanager', 'com.google.android.setupwizard',
    'com.android.provision', 'com.google.android.partnersetup', 'com.xiaomi.phone', 'com.xiaomi.incallui',
    'com.xiaomi.bluetooth', 'com.android.systemui', 'com.android.settings', 'com.android.phone',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'com.android.launcher'
)
$XiaomiThird = @('com.xiaomi.market', 'com.taobao.taobao', 'com.taobao.idlefish', 'org.telegram.messenger', 'com.example.game')

$Vivo7System = @(
    'com.android.settings', 'com.android.systemui', 'com.android.phone',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'com.vivo.pay', 'com.vivo.quickpay', 'com.vivo.hiboard'
)
$Vivo7Third = @('org.telegram.messenger', 'ru.oneme.app', 'ru.sberbankmobile', 'ru.ozon.app.android', 'com.google.android.youtube', 'com.microsoft.appmanager')
$Vivo7All = $Vivo7System + $Vivo7Third

if ($Variant -in @('hyperos', 'hyperos-eea')) {
    $all = $XiaomiAll
    $system = $XiaomiSystem
    $thirdParty = $XiaomiThird
    if ($Variant -eq 'hyperos-eea') {
        $all = @($all | Where-Object { $_ -ne 'com.xiaomi.market' })
        $system = @($system | Where-Object { $_ -ne 'com.xiaomi.market' })
        $thirdParty = @($thirdParty | Where-Object { $_ -ne 'com.xiaomi.market' })
    }
} elseif ($Variant -eq 'vivo7') {
    $all = $Vivo7All
    $system = $Vivo7System
    $thirdParty = $Vivo7Third
} else {
    $all = $ColorOsAll
    $system = $ColorOsSystem
    $thirdParty = $ColorOsThird
}

# --- состояние ---
$state = $null
if (Test-Path -LiteralPath $StateFile) {
    try { $state = Get-Content -LiteralPath $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
}
if (-not $state) {
    $state = [pscustomobject]@{
        removed     = @('com.heytap.video')
        disabled    = @('com.heytap.news')
        notif       = [pscustomobject]@{}
        lastPkg     = ''
        lastIntent  = ''
        power       = 1
        search      = 0
        appops      = [pscustomobject]@{}
        idle        = @()
        unrestricted = [pscustomobject]@{}
        user        = '0'
    }
}
foreach ($prop in @('notif', 'appops', 'unrestricted', 'settings', 'locales', 'roles', 'buckets')) {
    if (-not $state.PSObject.Properties[$prop]) { $state | Add-Member -NotePropertyName $prop -NotePropertyValue ([pscustomobject]@{}) -Force }
}
foreach ($prop in @('lastPkg', 'lastIntent', 'user')) {
    if (-not $state.PSObject.Properties[$prop]) { $state | Add-Member -NotePropertyName $prop -NotePropertyValue '' -Force }
}
foreach ($prop in @('power', 'search')) {
    if (-not $state.PSObject.Properties[$prop]) { $state | Add-Member -NotePropertyName $prop -NotePropertyValue 0 -Force }
}
if (-not $state.PSObject.Properties['idle']) { $state | Add-Member -NotePropertyName idle -NotePropertyValue @() -Force }
if (-not $state.PSObject.Properties['removed']) { $state | Add-Member -NotePropertyName removed -NotePropertyValue @() -Force }
if (-not $state.PSObject.Properties['disabled']) { $state | Add-Member -NotePropertyName disabled -NotePropertyValue @() -Force }

$removed  = @($state.removed)
$disabled = @($state.disabled)

function Save-State {
    ($state | ConvertTo-Json -Depth 8) | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

function Get-FakeProps {
    switch ($Variant) {
        'oppo' {
            return @{
                'ro.product.brand' = 'OPPO'; 'ro.product.manufacturer' = 'OPPO'
                'ro.product.model' = 'CPH2581'; 'ro.product.device' = 'OP5D2B'
                'ro.build.display.id' = 'CPH2581_15.0.0.1(EX01)'
                'ro.build.version.oplusrom' = 'ColorOS 15.0'; 'ro.build.version.opporom' = 'ColorOS 15.0'
                'ro.build.version.release' = '15'; 'ro.build.version.sdk' = '35'
                'ro.build.version.security_patch' = '2026-10-01'
                'ro.boot.slot_suffix' = '_a'; 'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'OPPO/CPH2581/OP5D2B:15/AP3A.240617.008/1:user/release-keys'
                'ro.build.version.incremental' = '1'
                'persist.sys.locale' = 'ru-RU'
            }
        }
        'lineage' {
            return @{
                'ro.product.brand' = 'OnePlus'; 'ro.product.manufacturer' = 'OnePlus'
                'ro.product.model' = 'PYB110'; 'ro.product.device' = 'OP16'
                'ro.build.display.id' = 'lineage-23.0-20261101-UNOFFICIAL-OP16'
                'ro.build.version.release' = '16'; 'ro.build.version.sdk' = '36'
                'ro.build.version.security_patch' = '2026-11-01'
                'ro.build.fingerprint' = 'OnePlus/lineage_OP16/OP16:16/BQ2A.230505.002/1:userdebug/test-keys'
                'ro.build.version.incremental' = 'lineage'
                'persist.sys.locale' = 'ru-RU'
            }
        }
        'hyperos' {
            return @{
                'ro.product.brand' = 'Xiaomi'; 'ro.product.manufacturer' = 'Xiaomi'
                'ro.product.model' = '2210132C'; 'ro.product.device' = 'nuwa'
                'ro.build.display.id' = 'BP2A.250605.031.A3'
                'ro.mi.os.version.name' = 'OS3.0'; 'ro.mi.os.version.code' = '3'
                'ro.mi.os.version.incremental' = 'OS3.0.304.0.WMBCNXM'
                'ro.miui.ui.version.name' = 'V816'; 'ro.miui.ui.version.code' = '816'
                'ro.miui.build.region' = 'cn'
                'ro.build.version.release' = '16'; 'ro.build.version.sdk' = '36'
                'ro.build.version.security_patch' = '2026-10-01'
                'ro.boot.slot_suffix' = '_a'; 'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'Xiaomi/nuwa/nuwa:16/BP2A.250605.031.A3/OS3.0.304.0.WMBCNXM:user/release-keys'
                'ro.build.version.incremental' = 'OS3.0.304.0.WMBCNXM'
                'ro.product.locale' = 'zh-CN'
            }
        }
        'hyperos-eea' {
            return @{
                'ro.product.brand' = 'Xiaomi'; 'ro.product.manufacturer' = 'Xiaomi'
                'ro.product.model' = '2210132G'; 'ro.product.device' = 'nuwa'
                'ro.build.display.id' = 'BP2A.250605.031.A3'
                'ro.mi.os.version.name' = 'OS3.0'; 'ro.mi.os.version.code' = '3'
                'ro.mi.os.version.incremental' = 'OS3.0.304.0.WMBEUXM'
                'ro.miui.ui.version.name' = 'V816'; 'ro.miui.ui.version.code' = '816'
                'ro.miui.build.region' = 'eea'
                'ro.build.version.release' = '16'; 'ro.build.version.sdk' = '36'
                'ro.build.version.security_patch' = '2026-10-01'
                'ro.boot.slot_suffix' = '_a'; 'ro.boot.verifiedbootstate' = 'orange'; 'ro.boot.flash.locked' = '0'
                'ro.build.fingerprint' = 'Xiaomi/nuwa_eea/nuwa:16/BP2A.250605.031.A3/OS3.0.304.0.WMBEUXM:user/release-keys'
                'ro.build.version.incremental' = 'OS3.0.304.0.WMBEUXM'
                'ro.product.locale' = 'en-GB'
            }
        }
        'samsung' {
            return @{
                'ro.product.brand' = 'samsung'; 'ro.product.manufacturer' = 'samsung'
                'ro.product.model' = 'SM-A546E'; 'ro.product.device' = 'a54x'
                'ro.build.display.id' = 'CP2A.260605.016.A546EXXUNGZJ5'
                'ro.build.version.oneui' = '90000'
                'ro.csc.sales_code' = 'XME'
                'ro.build.version.release' = '17'; 'ro.build.version.sdk' = '37'
                'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'samsung/a54xnsxx/a54x:17/CP2A/1:user/release-keys'
                'persist.sys.locale' = 'ru-RU'
            }
        }
        'vivo' {
            return @{
                'ro.product.brand' = 'vivo'; 'ro.product.manufacturer' = 'vivo'
                'ro.product.model' = 'V2417A'; 'ro.product.device' = 'PD2417'
                'ro.build.display.id' = 'PD2417_A_15.0.8.2'
                'ro.build.version.release' = '15'; 'ro.build.version.sdk' = '35'
                'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'vivo/V2417A/PD2417:15/AP3A/1:user/release-keys'
                'persist.sys.locale' = 'zh-CN'
            }
        }
        'vivo7' {
            return @{
                'ro.product.brand' = 'vivo'; 'ro.product.manufacturer' = 'vivo'
                'ro.product.model' = 'V2405A'; 'ro.product.device' = 'PD2405'
                'ro.build.display.id' = 'PD2405_A_17.2.14.2.W10'
                'ro.vivo.os.build.display.id' = 'OriginOS 7'
                'ro.vivo.os.version' = '17.0'
                'ro.vivo.product.overseas' = 'no'
                'ro.build.version.release' = '17'; 'ro.build.version.sdk' = '37'
                'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'vivo/PD2405/PD2405:17/release-keys'
                'persist.sys.locale' = 'zh-CN'
            }
        }
        'honor' {
            return @{
                'ro.product.brand' = 'HONOR'; 'ro.product.manufacturer' = 'HONOR'
                'ro.product.model' = 'PNM-AN10'; 'ro.product.device' = 'HNPNM'
                'ro.build.display.id' = '9.0.0.120(C00E120R1P2)'
                'ro.build.version.release' = '15'; 'ro.build.version.sdk' = '35'
                'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'HONOR/PNM-AN10/HNPNM:15/MagicOS9/1:user/release-keys'
                'persist.sys.locale' = 'zh-CN'
            }
        }
        default {
            return @{
                'ro.product.brand' = 'OnePlus'; 'ro.product.manufacturer' = 'OnePlus'
                'ro.product.model' = 'PYB110'; 'ro.product.device' = 'OP16'
                'ro.build.display.id' = 'PYB110_17.0.1.201(CN01)'
                'ro.build.version.oplusrom' = 'ColorOS 17.0'; 'ro.build.version.opporom' = 'ColorOS 17.0'
                'ro.build.version.release' = '17'; 'ro.build.version.sdk' = '37'
                'ro.build.version.security_patch' = '2026-11-01'
                'ro.boot.slot_suffix' = '_a'; 'ro.boot.verifiedbootstate' = 'green'; 'ro.boot.flash.locked' = '1'
                'ro.build.fingerprint' = 'OnePlus/PYB110/OP16:17/TP1A.221005.002/1:user/release-keys'
                'ro.build.version.incremental' = '1'
                'persist.sys.locale' = 'ru-RU'
            }
        }
    }
}

function Get-NotifState([string]$Pkg) {
    $n = $state.notif.PSObject.Properties[$Pkg]
    if (-not $n) {
        $fresh = [pscustomobject]@{ allow = $false; banner = $false; lock = $false }
        $state.notif | Add-Member -NotePropertyName $Pkg -NotePropertyValue $fresh -Force
        return $fresh
    }
    return $n.Value
}

function Get-AppOpsState([string]$Key) {
    $n = $state.appops.PSObject.Properties[$Key]
    if (-not $n) { return 'default' }
    return [string]$n.Value
}

function Fail-Fake([string]$Msg) {
    if ($env:OP16_FAKE_ADB_INPROC -eq '1') {
        $global:__FakeAdbCode = 1
        $global:__FakeAdbErr = $Msg
    } else {
        [Console]::Error.WriteLine($Msg)
        exit 1
    }
}

$installed = @($all | Where-Object { $removed -notcontains $_ })

$uid = @{}
$i = 0
foreach ($p in $all) { $uid[$p] = (10120 + $i); $i++ }

$paths = @{}
foreach ($p in $all) {
    if ($p -in @('com.heytap.browser', 'com.heytap.music', 'com.heytap.video', 'com.heytap.news', 'com.heytap.pictorial')) {
        $paths[$p] = '/my_preload/del-app/' + $p + '/base.apk'
    } elseif ($p -in $system) {
        $paths[$p] = '/system/app/' + $p + '/base.apk'
    } else {
        $paths[$p] = '/data/app/~~x==' + $p + '-1==/base.apk'
    }
}

$argv = @($args)
if ($argv.Count -ge 2 -and $argv[0] -eq '-s') { $argv = @($argv[2..($argv.Count - 1)]) }
$line = ($argv -join ' ')
$cmd = ''
if ($line -match 'shell\s+(.+)$') { $cmd = $Matches[1] }

$blocked = ($Variant -eq 'blocked')

if ($line -match '^devices') {
    Write-Output 'List of devices attached'
    Write-Output ("FAKE123`tdevice product:OP16 model:PYB110 device:OP16 transport_id:1")
    if ($DeviceCount -gt 1) {
        Write-Output ("FAKE456`tdevice product:OP16 model:PYB110 device:OP16 transport_id:2")
    }
    return
}
if ($line -match '^version') {
    Write-Output 'Android Debug Bridge version 1.0.41'
    Write-Output 'Version 35.0.2-12147458'
    return
}
if ($line -match '^pull\s+(\S+)\s+(.+)$') {
    $remote = $Matches[1]
    $local = $Matches[2].Trim('"')
    try {
        if ($env:OP16_FAKE_DIGESTS_LOCKED -eq '1' -and $remote -notmatch '\.apk$') {
            Fail-Fake "adb: error: failed to copy '$remote/base.digests': remote open failed: Permission denied"
            return
        }
        if ($local -match '\.(jpg|jpeg)$') {
            $parent = Split-Path $local -Parent
            if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            if (-not (Test-Path -LiteralPath $local)) { [IO.File]::WriteAllText($local, '0123456789', [Text.UTF8Encoding]::new($false)) }
        } elseif ($local -match '\.(apk|png|obb|tar\.gz|zip)$') {
            $parent = Split-Path $local -Parent
            if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            if (-not (Test-Path -LiteralPath $local)) { Set-Content -LiteralPath $local -Value 'fake-binary-data' -Encoding UTF8 }
        } else {
            if (-not (Test-Path -LiteralPath $local)) { New-Item -ItemType Directory -Path $local -Force | Out-Null }
            $name = Split-Path $remote -Leaf
            $sub = Join-Path $local $name
            if (-not (Test-Path -LiteralPath $sub)) { New-Item -ItemType Directory -Path $sub -Force | Out-Null }
            $target = Join-Path $sub 'base.apk'
            if (-not (Test-Path -LiteralPath $target)) { Set-Content -LiteralPath $target -Value 'fake-apk' -Encoding UTF8 }
        }
        Write-Output ($remote + ': 1 file pulled.')
    } catch { }
    return
}
if ($line -match '^tcpip\s+\d+') {
    Write-Output ('restarting in TCP mode port: 5555')
    return
}
if ($line -match '^install-multiple') {
    foreach ($a in $argv) {
        if ($a -like '*.apk') {
            $pkg = [IO.Path]::GetFileNameWithoutExtension($a)
            if ($removed -contains $pkg) { $state.removed = @($removed | Where-Object { $_ -ne $pkg }) }
        }
    }
    Save-State
    Write-Output 'Success'
    return
}
if ($line -match '^push\s+') {
    Write-Output '1 file pushed.'
    return
}
if ($line -match '^install\s') {
    if ($env:OP16_FAKE_STREAMED_FAIL -eq 'user_restricted') {
        Write-Output 'Performing Streamed Install'
        Fail-Fake 'adb: failed to install test.apk: Failure [INSTALL_FAILED_USER_RESTRICTED]'
        return
    }
    if ($env:OP16_FAKE_STREAMED_FAIL -eq '1') {
        Write-Output 'Performing Streamed Install'
        Fail-Fake 'adb: failed to install test.apk: Failure [INSTALL_FAILED_INTERNAL_ERROR]'
        return
    }
    $apk = @($argv | Where-Object { $_ -like '*.apk' }) | Select-Object -First 1
    if ($apk) {
        $pkg = [IO.Path]::GetFileNameWithoutExtension($apk)
        if ($removed -contains $pkg) { $state.removed = @($removed | Where-Object { $_ -ne $pkg }) }
        Save-State
    }
    Write-Output 'Success'
    return
}
if ($line -match '^pair\s+(\S+)\s+(\S+)$') {
    Write-Output ('Successfully paired to ' + $Matches[1] + ' [guid=fake]')
    return
}
if ($line -match '^connect\s+(\S+)$') {
    Write-Output ('connected to ' + $Matches[1])
    return
}
if (-not $cmd) { return }

if ($cmd -match '^getprop\s+(\S+)$') {
    $props = Get-FakeProps
    Write-Output $props[$Matches[1]]
    return
}
if ($cmd -eq 'getprop') {
    $props = Get-FakeProps
    foreach ($k in $props.Keys) { Write-Output ('[' + $k + ']: [' + $props[$k] + ']') }
    return
}
if ($cmd -match "^echo '@@K0@@';") {
    $matchesK = [regex]::Matches($cmd, "echo '@@K(\d+)@@';\s*settings get ([^\s;]+) ([^\s;]+)")
    foreach ($mk in $matchesK) {
        $ki = $mk.Groups[1].Value
        $ns = $mk.Groups[2].Value
        $key = $mk.Groups[3].Value
        Write-Output ("@@K$ki@@")
        if ($key -eq 'supportIndicatorEntryMenu') { Write-Output ([string]$state.search) }
        elseif ($key -eq 'speech_assist_power_wakeup') { Write-Output ([string]$state.power) }
        elseif ($key -eq 'default_input_method') { Write-Output 'com.iflytek.inputmethod/.ImeService' }
        else {
            $sk = $ns + ' ' + $key
            $sp = $state.settings.PSObject.Properties[$sk]
            if ($sp) { Write-Output ([string]$sp.Value) } else { Write-Output 'null' }
        }
    }
    return
}
if ($cmd -match '^(pm (?:grant|revoke)\s+\S+\s+android\.permission\.POST_NOTIFICATIONS[^;]*)(;\s*cmd appops set\s+\S+\s+\S+\s+\S+.*)?$') {
    foreach ($seg in ($cmd -split ';')) {
        $s = ($seg -replace '\s*2>/dev/null\s*', '').Trim()
        if ($s -match '^pm grant\s+(\S+)\s+android\.permission\.POST_NOTIFICATIONS') {
            $ns = Get-NotifState $Matches[1]; $ns.allow = $true; Save-State
        } elseif ($s -match '^pm revoke\s+(\S+)\s+android\.permission\.POST_NOTIFICATIONS') {
            $ns = Get-NotifState $Matches[1]; $ns.allow = $false; Save-State
        } elseif ($s -match '^cmd appops set\s+(\S+)\s+(\S+)\s+(\S+)$') {
            $key = $Matches[1] + '|' + $Matches[2]
            $state.appops | Add-Member -NotePropertyName $key -NotePropertyValue $Matches[3] -Force
            Save-State
        }
    }
    return
}
if ($cmd -match '^settings get (\S+) (\S+)') {
    $ns = $Matches[1]; $key = $Matches[2]
    if ($key -eq 'supportIndicatorEntryMenu') { Write-Output ([string]$state.search); return }
    if ($key -eq 'speech_assist_power_wakeup') { Write-Output ([string]$state.power); return }
    if ($key -eq 'default_input_method') { Write-Output 'com.iflytek.inputmethod/.ImeService'; return }
    $sk = $ns + ' ' + $key
    $sp = $state.settings.PSObject.Properties[$sk]
    if ($sp) { Write-Output ([string]$sp.Value) } else { Write-Output 'null' }
    return
}
if ($cmd -match '^settings list (\S+)$') {
    $ns = $Matches[1] + ' '
    foreach ($prop in $state.settings.PSObject.Properties) {
        if ($prop.Name.StartsWith($ns)) { Write-Output ($prop.Name.Substring($ns.Length) + '=' + [string]$prop.Value) }
    }
    return
}
if ($cmd -match '^settings put (\S+) supportIndicatorEntryMenu (\S+)') { $state.search = [int]$Matches[2]; Save-State; return }
if ($cmd -match '^settings delete (\S+) supportIndicatorEntryMenu') { $state.search = -1; Save-State; return }
if ($cmd -match '^settings put (\S+) speech_assist_power_wakeup (\S+)') { $state.power = [int]$Matches[2]; Save-State; return }
if ($cmd -match '^settings put (\S+) (\S+) (.+)$') {
    $sk = $Matches[1] + ' ' + $Matches[2]
    $sVal = $Matches[3].Trim()
    if ($sVal.Length -ge 2 -and $sVal.StartsWith("'") -and $sVal.EndsWith("'")) {
        $sVal = $sVal.Substring(1, $sVal.Length - 2).Replace("'\''", "'")
    }
    $state.settings | Add-Member -NotePropertyName $sk -NotePropertyValue $sVal -Force
    Save-State
    return
}
if ($cmd -match '^settings delete (\S+) (\S+)$') {
    $sk = $Matches[1] + ' ' + $Matches[2]
    $state.settings.PSObject.Properties.Remove($sk)
    Save-State
    return
}
if ($cmd -match '^device_config put (\S+) (\S+) (\S+)$') {
    $sk = 'dc|' + $Matches[1] + '|' + $Matches[2]
    $state.settings | Add-Member -NotePropertyName $sk -NotePropertyValue $Matches[3] -Force
    Save-State
    return
}
if ($cmd -match '^device_config get (\S+) (\S+)$') {
    $sk = 'dc|' + $Matches[1] + '|' + $Matches[2]
    $prop = $state.settings.PSObject.Properties[$sk]
    if ($prop) { Write-Output ([string]$prop.Value) } else { Write-Output 'null' }
    return
}
if ($cmd -match '^settings (put|delete)') { return }
if ($cmd -match '^am get-current-user') { Write-Output ([string]$state.user); return }
if ($cmd -match '^uname -r') { Write-Output '6.18.21-android17-5-gf957accaf563-ab15926176-4k'; return }

if ($cmd -match '^pm path\s+(\S+)$') {
    $p = $Matches[1]
    if ($p -eq 'moe.shizuku.privileged.api' -and $env:OP16_FAKE_SHIZUKU -eq '1') {
        Write-Output 'package:/data/app/~~abc==/moe.shizuku.privileged.api-1==/base.apk'
    } elseif ($paths.ContainsKey($p) -and $removed -notcontains $p) {
        Write-Output ('package:' + $paths[$p])
        if ($env:OP16_FAKE_DIGESTS_LOCKED -eq '1') {
            $splitPath = ([IO.Path]::GetDirectoryName($paths[$p]) -replace '\\', '/') + '/split_config.arm64_v8a.apk'
            Write-Output ('package:' + $splitPath)
        }
    }
    return
}
if ($cmd -match '^pm install\s') {
    Write-Output 'Success'
    return
}
if ($cmd -match '^pm list users') {
    Write-Output 'Users:'
    Write-Output "`tUserInfo{0:Owner:4c13} running"
    if ($env:OP16_FAKE_CLONE -eq '1') {
        Write-Output "`tUserInfo{999:MultiApp:40010010} running"
    }
    return
}
if ($cmd -match '^pm list packages -f -u') {
    foreach ($p in $all) { Write-Output ('package:' + $paths[$p] + '=' + $p) }
    return
}
if ($cmd -match '^pm list packages -U') {
    foreach ($p in $installed) { Write-Output ('package:' + $p + ' uid:' + $uid[$p]) }
    return
}
if ($cmd -match '^pm list packages -d') {
    foreach ($p in $disabled) { Write-Output ('package:' + $p) }
    return
}
if ($cmd -match '^pm list packages -3 -i') {
    foreach ($p in $thirdParty) {
        if ($removed -contains $p) { continue }
        $inst = if ($p -eq 'org.telegram.messenger') { 'com.android.vending' } elseif ($p -eq 'ru.rostel') { 'ru.vk.store' } else { 'null' }
        Write-Output ('package:' + $p + '  installer=' + $inst)
    }
    return
}
if ($cmd -match '^pm list packages -3') {
    foreach ($p in $thirdParty) { if ($removed -notcontains $p) { Write-Output ('package:' + $p) } }
    return
}
if ($cmd -match '^pm list packages -s -u') {
    foreach ($p in $system) { Write-Output ('package:' + $p) }
    return
}
if ($cmd -match '^pm list packages') {
    foreach ($p in $installed) { Write-Output ('package:' + $p) }
    return
}
if ($cmd -match '^cmd role get-role-holders.*?\s+(\S+)$') {
    $roleName = $Matches[1]
    $rp = $state.roles.PSObject.Properties[$roleName]
    if ($rp -and $rp.Value) { Write-Output ([string]$rp.Value) }
    elseif ($roleName -match '\.HOME$') { Write-Output 'com.android.launcher' }
    return
}
if ($cmd -match '^cmd role add-role-holder.*?\s+(android\.app\.role\.\S+)\s+(\S+)$') {
    $state.roles | Add-Member -NotePropertyName $Matches[1] -NotePropertyValue $Matches[2] -Force
    Save-State
    return
}
if ($cmd -match '^cmd locale get-app-locales\s+(\S+)$') {
    $lp = $state.locales.PSObject.Properties[$Matches[1]]
    if ($lp -and $lp.Value) { Write-Output ('Locales for ' + $Matches[1] + ': [' + $lp.Value + ']') }
    else { Write-Output ('Locales for ' + $Matches[1] + ': []') }
    return
}
if ($cmd -match '^cmd locale set-app-locales\s+(\S+)\s+--locales\s+(\S+)$') {
    $state.locales | Add-Member -NotePropertyName $Matches[1] -NotePropertyValue $Matches[2] -Force
    Save-State
    return
}
if ($cmd -match '^cmd package list packages -U') {
    foreach ($p in $installed) { Write-Output ('package:' + $p + ' uid:' + $uid[$p]) }
    return
}
if ($cmd -match '^cmd package query-activities') {
    Write-Output 'com.android.launcher/com.android.launcher.Launcher'
    Write-Output 'com.heytap.browser/com.heytap.browser.BrowserActivity'
    Write-Output 'org.telegram.messenger/org.telegram.ui.LaunchActivity'
    return
}
if ($cmd -match '^dumpsys package\s+([A-Za-z0-9_.]+)$' -and $Matches[1] -ne 'packages') {
    $pk = $Matches[1]
    $ns = Get-NotifState $pk
    $grant = if ($ns.allow) { 'true' } else { 'false' }
    Write-Output ('Package [' + $pk + '] (fake):')
    Write-Output '  userId=10255'
    Write-Output '  versionCode=120 minSdk=26 targetSdk=35'
    Write-Output '  versionName=1.2.0'
    Write-Output '  User 0:'
    Write-Output ('    android.permission.POST_NOTIFICATIONS: granted=' + $grant)
    return
}
if ($cmd -match '^dumpsys activity services') {
    Write-Output '  * ServiceRecord{a1 u0 org.telegram.messenger/.NotificationService}'
    Write-Output '  * ServiceRecord{b2 u0 ru.rostel/.BgWorkerService}'
    return
}
if ($cmd -match '^dumpsys usagestats') {
    $todayStr = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    Write-Output ("      package=org.telegram.messenger totalTimeUsed=`"09:47`" lastTimeUsed=`"$todayStr`" appLaunchCount=4")
    Write-Output ('      package=com.example.game totalTimeUsed="00:00" lastTimeUsed="1970-01-01 07:00:00" appLaunchCount=0')
    Write-Output ('      package=ru.rostel totalTimeUsed="01:10" lastTimeUsed="2025-05-01 12:00:00" appLaunchCount=1')
    return
}
if ($cmd -match '^ps -A -o RSS,NAME') {
    Write-Output ' 84200 org.telegram.messenger'
    Write-Output ' 24600 ru.rostel'
    return
}
if ($cmd -match '^su -c ') {
    if ($env:OP16_FAKE_ROOT -eq '1') {
        Write-Output 'uid=0(root) gid=0(root) context=u:r:su:s0'
    } else {
        Write-Output '/system/bin/sh: su: inaccessible or not found'
    }
    return
}
if ($cmd -match '^screencap\s') { return }
if ($cmd -match '^dumpsys package packages') {
    foreach ($p in $all) {
        $ns = Get-NotifState $p
        $grant = if ($ns.allow) { 'true' } else { 'false' }
        Write-Output ('Package [' + $p + '] (abc):')
        Write-Output '  User 0:'
        Write-Output ('    android.permission.POST_NOTIFICATIONS: granted=' + $grant)
        if ($p -eq 'com.heytap.browser') {
            Write-Output '    android.permission.ACCESS_FINE_LOCATION: granted=true'
        }
        Write-Output '  User 1:'
        Write-Output '    android.permission.POST_NOTIFICATIONS: granted=false'
    }
    Write-Output 'Hidden system packages:'
    return
}
if ($cmd -match '^dumpsys notification') {
    if ($env:OP16_FAKE_EMPTY_NOTIF -eq '1') { return }
    foreach ($p in $all) {
        $ns = Get-NotifState $p
        $imp = if ($ns.allow) { 4 } else { 0 }
        Write-Output ('  AppSettings: ' + $p + ' (' + $uid[$p] + ')')
        Write-Output ("    NotificationChannel{mId='default', mName=Default, mImportance=$imp, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
        if ($p -eq 'org.telegram.messenger') {
            Write-Output ("    NotificationChannel{mId='messages', mName=Messages, mImportance=$imp, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
        }
        if ($p -eq 'com.heytap.market') {
            $chPromoName = if ($env:OP16_LANG -eq 'en') { 'Recommended Offers' } else { 'Рекомендуемые акции' }
            $chDlName = if ($env:OP16_LANG -eq 'en') { 'Downloads and Updates' } else { 'Загрузки и обновления' }
            Write-Output ("    NotificationChannel{mId='hot_promo', mName=$chPromoName, mImportance=3, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
            Write-Output ("    NotificationChannel{mId='download_ok', mName=$chDlName, mImportance=3, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
        }
    }
    if ($env:OP16_FAKE_LEGACY_BAN) {
        Write-Output ('  AppSettings: ' + $env:OP16_FAKE_LEGACY_BAN + ' (10999) importance=0')
    }
    return
}
if ($cmd -match '^cmd notification set_channel_importance (\d+) (\S+) (\S+) (\d+)') {
    Write-Output ('Channel muted: ' + $Matches[2] + '::' + $Matches[3])
    return
}
if ($cmd -match '^dumpsys batterystats') {
    Write-Output 'Statistics since last charge:'
    Write-Output '  Time on battery: 3h 10m 0s 0ms (90.0%) realtime, 1h 50m 0s 0ms uptime'
    Write-Output '  Screen on: 1h 45m 0s 0ms (55.0%) 12x, Interactive: 1h 44m 0s 0ms'
    Write-Output '  Uid u0a123: 42.5 ( cpu=1 )'
    Write-Output '  Uid u0a124: 7.1 ( cpu=1 )'
    Write-Output '  Uid u0a125: 1.2 ( cpu=1 )'
    Write-Output '  u0a123:'
    Write-Output '    Foreground activities: 1h 25m 10s 0ms realtime (4 times)'
    Write-Output '    Total cpu time: u=2m 0s 0ms s=1m 0s 0ms '
    return
}

if ($cmd -match 'cmd appops query-op') {
    if ($cmd -match 'POST_NOTIFICATION') {
        Write-Output '@@IG@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|POST_NOTIFICATION' -and $prop.Value -eq 'ignore') { Write-Output ($prop.Name -split '\|')[0] }
        }
        Write-Output '@@DN@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|POST_NOTIFICATION' -and $prop.Value -eq 'deny') { Write-Output ($prop.Name -split '\|')[0] }
        }
    } elseif ($cmd -match 'RUN_ANY_IN_BACKGROUND') {
        Write-Output '@@RA_IG@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|RUN_ANY_IN_BACKGROUND' -and $prop.Value -eq 'ignore') { Write-Output ($prop.Name -split '\|')[0] }
        }
        Write-Output '@@RA_DN@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|RUN_ANY_IN_BACKGROUND' -and $prop.Value -eq 'deny') { Write-Output ($prop.Name -split '\|')[0] }
        }
        Write-Output '@@RB_IG@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|RUN_IN_BACKGROUND' -and $prop.Value -eq 'ignore') { Write-Output ($prop.Name -split '\|')[0] }
        }
        Write-Output '@@RB_DN@@'
        foreach ($prop in $state.appops.PSObject.Properties) {
            if ($prop.Name -like '*|RUN_IN_BACKGROUND' -and $prop.Value -eq 'deny') { Write-Output ($prop.Name -split '\|')[0] }
        }
    }
    return
}
if ($cmd -match '^am get-standby-bucket\s*$') {
    Write-Output 'com.google.android.gms 5'
    foreach ($prop in $state.buckets.PSObject.Properties) {
        Write-Output ($prop.Name + ' ' + $prop.Value)
    }
    return
}
if ($cmd -match '^am set-standby-bucket\s+(\S+)\s+(\S+)$') {
    $bMap = @{ 'exempted' = 5; 'active' = 10; 'working_set' = 20; 'frequent' = 30; 'rare' = 40; 'restricted' = 45 }
    $bVal = if ($bMap.ContainsKey($Matches[2])) { $bMap[$Matches[2]] } else { 30 }
    $state.buckets | Add-Member -NotePropertyName $Matches[1] -NotePropertyValue $bVal -Force
    Save-State
    return
}
if ($cmd -match '^cmd appops get\s+(\S+)\s+(\S+)$') {
    $key = $Matches[1] + '|' + $Matches[2]
    Write-Output ($Matches[2] + ': ' + (Get-AppOpsState $key))
    return
}
if ($cmd -match '^cmd appops set\s+(\S+)\s+(\S+)\s+(\S+)$') {
    $key = $Matches[1] + '|' + $Matches[2]
    $state.appops | Add-Member -NotePropertyName $key -NotePropertyValue $Matches[3] -Force
    Save-State
    return
}
if ($cmd -match '^cmd deviceidle whitelist\s+([+-])(\S+)$') {
    $sign = $Matches[1]
    $p = $Matches[2]
    $idle = @($state.idle)
    if ($sign -eq '+') { if ($idle -notcontains $p) { $state.idle = @($idle + $p) } }
    else { $state.idle = @($idle | Where-Object { $_ -ne $p }) }
    Save-State
    return
}
if ($cmd -match '^cmd deviceidle whitelist\s*$') {
    foreach ($p in @($state.idle)) { Write-Output ('user,' + $p + ',10123') }
    return
}

if ($cmd -match '^pm uninstall[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    if ($blocked -and $system -contains $p) {
        Write-Output 'Failure [only root can delete system app for a particular user]'
        return
    }
    if ($removed -notcontains $p) { $state.removed = @($removed + $p) }
    Save-State
    Write-Output 'Success'
    return
}
if ($cmd -match '^pm disable-user[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    if ($blocked -and $system -contains $p) {
        Write-Output 'java.lang.SecurityException: Cannot disable system packages'
        return
    }
    $dList = New-Object System.Collections.Generic.List[string]
    foreach ($x in @($disabled)) { if ($x -and -not $dList.Contains([string]$x)) { [void]$dList.Add([string]$x) } }
    if (-not $dList.Contains($p)) { [void]$dList.Add($p) }
    $state.disabled = [string[]]$dList.ToArray()
    Save-State
    Write-Output 'Package new state: disabled-user'
    return
}
if ($cmd -match '^pm enable[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    $dList = New-Object System.Collections.Generic.List[string]
    foreach ($x in @($disabled)) { if ($x -and [string]$x -ne $p -and -not $dList.Contains([string]$x)) { [void]$dList.Add([string]$x) } }
    $state.disabled = [string[]]$dList.ToArray()
    Save-State
    Write-Output 'Package new state: enabled'
    return
}
if ($cmd -match '^cmd package install-existing[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    if ($all -notcontains $p) {
        Write-Output ("Package " + $p + " does not exist")
        return
    }
    $state.removed = @($removed | Where-Object { $_ -ne $p })
    Save-State
    Write-Output 'Package installed for user: 0'
    return
}

if ($cmd -match '^am start') {
    if ($cmd -match 'APP_PACKAGE\s+(\S+)') {
        $state.lastPkg = $Matches[1]
        $state.lastIntent = 'notify'
    } elseif ($cmd -match 'VIEW_ADVANCED_POWER_USAGE_DETAIL') {
        if ($cmd -match 'package:(\S+)') { $state.lastPkg = $Matches[1] }
        $state.lastIntent = 'battery'
    } else {
        $state.lastIntent = 'other'
    }
    Save-State
    Write-Output 'Starting: Intent'
    Write-Output 'Status: ok'
    Write-Output 'Activity: com.android.settings/.Settings$AppNotificationSettingsActivity'
    return
}
if ($cmd -match '^uiautomator dump' -and $cmd -notmatch 'out=\$\(uiautomator dump') { Write-Output 'UI hierchary dumped to: /data/local/tmp/x.xml'; return }
if ($cmd -match '^cat .*/data/local/tmp/' -or $cmd -match 'out=\$\(uiautomator dump') {
    $pkg = [string]$state.lastPkg
    if (-not $pkg) { $pkg = 'com.android.settings' }
    if ([string]$state.lastIntent -eq 'battery') {
        $u = $false
        $n = $state.unrestricted.PSObject.Properties[$pkg]
        if ($n) { $u = [bool]$n.Value }
        $uc = if ($u) { 'true' } else { 'false' }
        $xml = @"
<?xml version='1.0' encoding='UTF-8' standalone='yes' ?>
<hierarchy rotation="0">
  <node index="0" text="" resource-id="" class="android.widget.FrameLayout" package="com.android.settings" bounds="[0,0][1080,2400]">
    <node index="0" text="Использование батареи" resource-id="android:id/title" class="android.widget.TextView" package="com.android.settings" bounds="[40,400][1040,520]" />
    <node index="1" text="Без ограничений" resource-id="android:id/title" class="android.widget.TextView" package="com.android.settings" bounds="[40,600][1040,720]">
      <node index="0" text="" resource-id="android:id/checkbox" class="android.widget.CheckBox" package="com.android.settings" checked="$uc" bounds="[900,650][980,710]" />
    </node>
  </node>
</hierarchy>
"@
        Write-Output $xml
        return
    }
    $ns = Get-NotifState $pkg
    $a = if ($ns.allow) { 'true' } else { 'false' }
    $b = if ($ns.banner) { 'true' } else { 'false' }
    $l = if ($ns.lock) { 'true' } else { 'false' }
    $xml = @"
<?xml version='1.0' encoding='UTF-8' standalone='yes' ?>
<hierarchy rotation="0">
  <node index="0" text="" resource-id="" class="android.widget.FrameLayout" package="com.android.settings" bounds="[0,0][1080,2400]">
    <node index="0" text="Разрешить уведомления" resource-id="com.android.settings:id/title" class="android.widget.TextView" package="com.android.settings" bounds="[40,400][1040,520]">
      <node index="0" text="" resource-id="android:id/switch_widget" class="android.widget.Switch" package="com.android.settings" checked="$a" bounds="[900,430][980,490]" />
    </node>
    <node index="1" text="Баннер" resource-id="com.android.settings:id/cb_banner" class="android.widget.CheckBox" package="com.android.settings" checked="$b" bounds="[40,560][1040,660]" />
    <node index="2" text="Экран блокировки" resource-id="com.android.settings:id/cb_lock_screen_notification" class="android.widget.CheckBox" package="com.android.settings" checked="$l" bounds="[40,680][1040,780]" />
  </node>
</hierarchy>
"@
    Write-Output $xml
    return
}
if ($cmd -match '^cat .*oplus-feature') {
    Write-Output '<feature name="oplus.software.speech_assist_for_breeno" />'
    return
}
if ($cmd -match '^cat ') { return }
if ($cmd -match '^input keyevent') { return }
if ($cmd -match '^input tap (\d+) (\d+)') {
    $pkg = [string]$state.lastPkg
    $tapMatches = [regex]::Matches($cmd, 'input tap (\d+) (\d+)')
    if ($pkg) {
        if ([string]$state.lastIntent -eq 'battery') {
            foreach ($tm in $tapMatches) {
                $x = [int]$tm.Groups[1].Value; $y = [int]$tm.Groups[2].Value
                if ([Math]::Abs($x - 940) -lt 70 -and [Math]::Abs($y - 680) -lt 70) {
                    $cur = $false
                    $n = $state.unrestricted.PSObject.Properties[$pkg]
                    if ($n) { $cur = [bool]$n.Value }
                    $state.unrestricted | Add-Member -NotePropertyName $pkg -NotePropertyValue (-not $cur) -Force
                }
            }
            Save-State
        } else {
            $ns = Get-NotifState $pkg
            foreach ($tm in $tapMatches) {
                $x = [int]$tm.Groups[1].Value; $y = [int]$tm.Groups[2].Value
                if ([Math]::Abs($x - 940) -lt 70 -and [Math]::Abs($y - 460) -lt 70) { $ns.allow = -not $ns.allow }
                elseif ([Math]::Abs($x - 540) -lt 70 -and [Math]::Abs($y - 610) -lt 70) { $ns.banner = -not $ns.banner }
                elseif ([Math]::Abs($x - 540) -lt 70 -and [Math]::Abs($y - 730) -lt 70) { $ns.lock = -not $ns.lock }
            }
            Save-State
        }
    }
    return
}
if ($cmd -match '^input ') { return }
if ($cmd -match '^rm ') { return }
if ($cmd -match '^monkey ') { return }
if ($cmd -match 'moe\.shizuku\.privileged\.api/start\.sh') {
    $state | Add-Member -NotePropertyName 'shizukuRunning' -NotePropertyValue $true -Force
    Save-State
    Write-Output 'shizuku starter ok'
    return
}
if ($cmd -match '^ps -A \| grep shizuku') {
    if ($state.PSObject.Properties['shizukuRunning'] -and $state.shizukuRunning) {
        Write-Output 'u0_a255 9111 1 0 0 S moe.shizuku.privileged.api:shizuku_server'
    }
    return
}
if ($cmd -match '^find\s+/sdcard/([A-Za-z0-9_/-]+)') {
    if ($Matches[1] -eq 'DCIM') {
        Write-Output '10|/sdcard/DCIM/Camera/test1.jpg'
        Write-Output '10|/sdcard/DCIM/Camera/test2.jpg'
    }
    return
}
if ($cmd -match '^ip route') {
    Write-Output '192.168.1.50'
    return
}
if ($cmd -match '^dumpsys display') {
    if ($env:OP16_FAKE_90HZ -eq '1') {
        Write-Output 'DisplayDeviceInfo{"Built-in", supportedModes [{id=1, width=1080, height=2400, fps=60.000004}, {id=2, width=1080, height=2400, fps=90.0}]}'
    } else {
        Write-Output 'DisplayDeviceInfo{"Built-in", supportedModes [{id=1, width=1240, height=2772, fps=60.0}, {id=2, width=1240, height=2772, fps=90.0}, {id=3, width=1240, height=2772, fps=120.0}]}'
    }
    return
}
if ($cmd -match '^pm has-feature android\.hardware\.nfc') { Write-Output 'true'; return }
if ($cmd -match '^command -v su') { Write-Output 'none'; return }
if ($cmd -match '^pm list packages moe.shizuku') { return }
if ($cmd -match '^for p in') {
    $names = @()
    foreach ($tok in ($cmd -split '\s+')) {
        if ($tok -match '^[A-Za-z0-9_.]+$' -and $tok -notin @('for', 'p', 'in', 'do', 'echo', 'done', 'cmd', 'overlay', 'lookup')) { $names += $tok }
    }
    $labelPrefix = if ($env:OP16_LANG -eq 'en') { 'Name ' } else { 'Название ' }
    foreach ($p in $names) {
        Write-Output $p
        Write-Output ($labelPrefix + $p)
    }
    return
}
