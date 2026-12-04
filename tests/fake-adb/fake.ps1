# fake.ps1 - имитация adb для проверки логики без телефона.
# Состояние хранится в state.json рядом с этим файлом; удалите его для сброса.
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$StateFile = Join-Path $PSScriptRoot 'state.json'

$all = @(
    'com.heytap.browser', 'com.heytap.music', 'com.heytap.video', 'com.heytap.news',
    'com.heytap.pictorial', 'com.heytap.market', 'com.heytap.cloud', 'com.heytap.vip',
    'com.heytap.quicksearchbox', 'com.oppo.quicksearchbox', 'com.iflytek.inputmethod',
    'com.coloros.alarmclock', 'com.coloros.calculator', 'com.coloros.weather2',
    'com.coloros.karaoke', 'com.oplus.ocar', 'com.oplus.cardigitalkey',
    'com.eg.android.AlipayGphone', 'com.tencent.mm', 'com.tencent.mtt',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'org.telegram.messenger', 'ru.rostel',
    'com.android.launcher', 'com.oplus.account', 'com.example.game'
)
$system = @(
    'com.heytap.browser', 'com.heytap.music', 'com.heytap.video', 'com.heytap.news',
    'com.heytap.pictorial', 'com.heytap.market', 'com.heytap.cloud', 'com.heytap.vip',
    'com.heytap.quicksearchbox', 'com.oppo.quicksearchbox', 'com.iflytek.inputmethod',
    'com.coloros.alarmclock', 'com.coloros.calculator', 'com.coloros.weather2',
    'com.coloros.karaoke', 'com.oplus.ocar', 'com.oplus.cardigitalkey',
    'com.google.android.gms', 'com.google.android.gsf', 'com.android.vending',
    'com.google.android.googlequicksearchbox', 'com.android.launcher', 'com.oplus.account'
)
$thirdParty = @('com.example.game', 'org.telegram.messenger', 'ru.rostel')

# --- состояние ---
$state = $null
if (Test-Path -LiteralPath $StateFile) {
    try { $state = Get-Content -LiteralPath $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
}
if (-not $state) {
    $state = [pscustomobject]@{
        removed  = @('com.heytap.video')
        disabled = @('com.heytap.news')
        notif    = [pscustomobject]@{}
        lastPkg  = ''
        power    = 1
        search   = 0
    }
}
if (-not $state.PSObject.Properties['notif'])  { $state | Add-Member -NotePropertyName notif -NotePropertyValue ([pscustomobject]@{}) -Force }
if (-not $state.PSObject.Properties['lastPkg']) { $state | Add-Member -NotePropertyName lastPkg -NotePropertyValue '' -Force }
if (-not $state.PSObject.Properties['power'])   { $state | Add-Member -NotePropertyName power -NotePropertyValue 1 -Force }
if (-not $state.PSObject.Properties['search'])  { $state | Add-Member -NotePropertyName search -NotePropertyValue 0 -Force }

$removed  = @($state.removed)
$disabled = @($state.disabled)

function Save-State {
    ($state | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

function Get-FakeProps {
    $variant = [string]$env:OP16_FAKE_DEVICE
    if ($variant -eq 'oppo') {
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
    if ($variant -eq 'lineage') {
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

function Get-NotifState([string]$Pkg) {
    $n = $state.notif.PSObject.Properties[$Pkg]
    if (-not $n) {
        $fresh = [pscustomobject]@{ allow = $false; banner = $false; lock = $false }
        $state.notif | Add-Member -NotePropertyName $Pkg -NotePropertyValue $fresh -Force
        return $fresh
    }
    return $n.Value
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
        $paths[$p] = '/data/app/' + $p + '/base.apk'
    }
}

$line = ($args -join ' ')
$cmd = ''
if ($line -match 'shell\s+(.+)$') { $cmd = $Matches[1] }

if ($line -match '^devices') {
    Write-Output 'List of devices attached'
    Write-Output ("FAKE123`tdevice product:OP16 model:PYB110 device:OP16 transport_id:1")
    return
}
if ($line -match '^version') {
    Write-Output 'Android Debug Bridge version 1.0.41'
    Write-Output 'Version 35.0.2-12147458'
    return
}
if (-not $cmd) { return }

if ($cmd -match '^getprop\s+(\S+)$') {
    $key = $Matches[1]
    $props = Get-FakeProps
    Write-Output $props[$key]
    return
}
if ($cmd -eq 'getprop') {
    $props = Get-FakeProps
    foreach ($k in $props.Keys) { Write-Output ('[' + $k + ']: [' + $props[$k] + ']') }
    return
}
if ($cmd -match '^settings get (\S+) (\S+)') {
    $key = $Matches[2]
    if ($key -eq 'supportIndicatorEntryMenu') { Write-Output ([string]$state.search); return }
    if ($key -eq 'speech_assist_power_wakeup') { Write-Output ([string]$state.power); return }
    if ($key -eq 'default_input_method') { Write-Output 'com.iflytek.inputmethod/.ImeService'; return }
    Write-Output 'null'
    return
}
if ($cmd -match '^settings put (\S+) supportIndicatorEntryMenu (\S+)') { $state.search = [int]$Matches[2]; Save-State; return }
if ($cmd -match '^settings delete (\S+) supportIndicatorEntryMenu') { $state.search = -1; Save-State; return }
if ($cmd -match '^settings put (\S+) speech_assist_power_wakeup (\S+)') { $state.power = [int]$Matches[2]; Save-State; return }
if ($cmd -match '^settings (put|delete)') { return }
if ($cmd -match '^am get-current-user') { Write-Output '0'; return }
if ($cmd -match '^uname -r') { Write-Output '6.18.21-android17-5-gf957accaf563-ab15926176-4k'; return }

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
if ($cmd -match '^cmd role get-role-holders') {
    if ($cmd -match '\.HOME$') { Write-Output 'com.android.launcher' }
    return
}
if ($cmd -match '^cmd package query-activities') {
    Write-Output 'com.android.launcher/com.android.launcher.Launcher'
    Write-Output 'com.heytap.browser/com.heytap.browser.BrowserActivity'
    Write-Output 'org.telegram.messenger/org.telegram.ui.LaunchActivity'
    return
}
if ($cmd -match '^dumpsys package packages') {
    foreach ($p in $all) {
        $ns = Get-NotifState $p
        $grant = if ($ns.allow) { 'true' } else { 'false' }
        Write-Output ('Package [' + $p + '] (abc):')
        Write-Output '  User 0:'
        Write-Output ('    android.permission.POST_NOTIFICATIONS: granted=' + $grant)
    }
    Write-Output 'Hidden system packages:'
    return
}
if ($cmd -match '^dumpsys notification') {
    foreach ($p in $all) {
        $ns = Get-NotifState $p
        $imp = if ($ns.allow) { 4 } else { 0 }
        Write-Output ('  AppSettings: ' + $p + ' (' + $uid[$p] + ')')
        Write-Output ("    NotificationChannel{mId='default', mName=Default, mImportance=$imp, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
        if ($p -eq 'org.telegram.messenger') {
            Write-Output ("    NotificationChannel{mId='messages', mName=Messages, mImportance=$imp, mSound=content://x, mVibrationEnabled=true, mDeleted=false}")
        }
    }
    return
}
if ($cmd -match '^dumpsys batterystats') {
    Write-Output '  Uid u0a123: 42.5 ( cpu=1 )'
    Write-Output '  Uid u0a124: 7.1 ( cpu=1 )'
    Write-Output '  Uid u0a125: 1.2 ( cpu=1 )'
    return
}

if ($cmd -match '^pm uninstall[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    if ($removed -notcontains $p) { $state.removed = @($removed + $p) }
    Save-State
    Write-Output 'Success'
    return
}
if ($cmd -match '^pm disable-user[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    if ($disabled -notcontains $p) { $state.disabled = @($disabled + $p) }
    Save-State
    Write-Output 'Package new state: disabled-user'
    return
}
if ($cmd -match '^pm enable[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    $state.disabled = @($disabled | Where-Object { $_ -ne $p })
    Save-State
    Write-Output 'Package new state: enabled'
    return
}
if ($cmd -match '^cmd package install-existing[^\s]*\s+.*?([A-Za-z0-9_.]+)\s*$') {
    $p = $Matches[1]
    $state.removed = @($removed | Where-Object { $_ -ne $p })
    Save-State
    Write-Output 'Package installed for user: 0'
    return
}

if ($cmd -match '^am start') {
    if ($cmd -match 'APP_PACKAGE\s+(\S+)') {
        $state.lastPkg = $Matches[1]
        Save-State
    }
    Write-Output 'Starting: Intent'
    Write-Output 'Status: ok'
    Write-Output 'Activity: com.oplus.notificationmanager/.NotificationSettingsActivity'
    return
}
if ($cmd -match '^uiautomator dump') { Write-Output 'UI hierchary dumped to: /data/local/tmp/x.xml'; return }
if ($cmd -match '^cat .*/data/local/tmp/') {
    $pkg = [string]$state.lastPkg
    if (-not $pkg) { $pkg = 'com.android.settings' }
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
    $x = [int]$Matches[1]; $y = [int]$Matches[2]
    $pkg = [string]$state.lastPkg
    if ($pkg) {
        $ns = Get-NotifState $pkg
        if ([Math]::Abs($x - 940) -lt 70 -and [Math]::Abs($y - 460) -lt 70) { $ns.allow = -not $ns.allow }
        elseif ([Math]::Abs($x - 540) -lt 70 -and [Math]::Abs($y - 610) -lt 70) { $ns.banner = -not $ns.banner }
        elseif ([Math]::Abs($x - 540) -lt 70 -and [Math]::Abs($y - 730) -lt 70) { $ns.lock = -not $ns.lock }
        Save-State
    }
    return
}
if ($cmd -match '^input ') { return }
if ($cmd -match '^rm ') { return }
if ($cmd -match '^command -v su') { Write-Output 'none'; return }
if ($cmd -match '^pm list packages moe.shizuku') { return }
if ($cmd -match '^cmd deviceidle whitelist') { return }
if ($cmd -match '^cmd appops set') { return }
