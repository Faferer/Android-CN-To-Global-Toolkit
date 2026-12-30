# rootmod.ps1 - опциональный конструктор Root-патча (Magisk / KernelSU / APatch) и Soft Reboot.
# Не содержит эксплойтов: работает только если пользователь уже получил root (su).
# Метод bind-mount XML для ColorOS адаптирован из открытых наработок сообщества и ColorOS-Globalizer.

$script:RootCheckCache = @{ Serial = ''; Time = [DateTime]::MinValue; Value = $false }

function Test-DeviceRoot {
    param([switch]$Fresh)
    $ser = [string]$script:Serial
    if (-not $Fresh -and $ser -and $script:RootCheckCache.Serial -eq $ser) {
        $age = ([DateTime]::UtcNow - $script:RootCheckCache.Time).TotalSeconds
        if ($age -ge 0 -and $age -lt 15) {
            return [bool]$script:RootCheckCache.Value
        }
    }
    $out = (Invoke-Sh "su -c id 2>/dev/null || true" -AllowFail).Trim()
    $res = ($out -match 'uid=0')
    $script:RootCheckCache = @{ Serial = $ser; Time = [DateTime]::UtcNow; Value = $res }
    return $res
}

function Invoke-SuShell {
    param([string]$Command)
    $escaped = $Command.Replace("'", "'\''")
    return (Invoke-Sh ("su -c '" + $escaped + "'") -AllowFail)
}

function Get-RootModuleRows {
    # Читает /data/adb/modules без догадок: id, name, version, disabled.
    # Без root возвращает пустой список, а не «модулей нет».
    if (-not (Test-DeviceRoot)) { return @() }
    $cmd = 'for f in /data/adb/modules/*/module.prop; do ' +
           '[ -f "$f" ] || continue; d=${f%/module.prop}; id=$(basename "$d"); ' +
           'name=$(grep "^name=" "$f" | head -n1 | cut -d= -f2-); ' +
           'ver=$(grep "^version=" "$f" | head -n1 | cut -d= -f2-); ' +
           'dis=0; [ -f "$d/disable" ] && dis=1; ' +
           'echo "$id|$name|$ver|$dis"; done'
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($line in ((Invoke-SuShell $cmd) -split "`r?`n")) {
        $t = $line.Trim()
        if (-not $t) { continue }
        $parts = $t -split '\|'
        if ($parts.Count -lt 4) { continue }
        if ($parts[0] -notmatch '^[A-Za-z0-9_.-]+$') { continue }
        $rows.Add([pscustomobject]@{
            Id       = $parts[0]
            Name     = $parts[1]
            Version  = $parts[2]
            Disabled = ($parts[3] -eq '1')
        })
    }
    return $rows.ToArray()
}

function Get-BootId {
    return (Invoke-Sh 'cat /proc/sys/kernel/random/boot_id 2>/dev/null || true' -AllowFail).Trim()
}

function Get-BootCompleted {
    return ((Invoke-Sh 'getprop sys.boot_completed' -AllowFail).Trim() -eq '1')
}

function Get-ModulesOutDir {
    $dir = Join-Path $script:DataDir 'modules'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Add-ZipTextEntry {
    param($Archive, [string]$EntryName, [string]$Content)
    $entry = $Archive.CreateEntry($EntryName, [System.IO.Compression.CompressionLevel]::Optimal)
    $stream = $entry.Open()
    $bytes = [Text.Encoding]::UTF8.GetBytes(($Content -replace "`r`n", "`n"))
    try {
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
}

function Build-GlobalRootPatchZip {
    param(
        [bool]$Gms = $true,
        [bool]$WearOS = $true,
        [bool]$Discover = $true,
        [bool]$GlobalDoze = $true,
        [bool]$AntiHans = $true,
        [bool]$ExpFeatures = $false,
        [bool]$Desktop = $false,
        [bool]$Carrier = $false
    )
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $outDir = Get-ModulesOutDir
    $zipPath = Join-Path $outDir 'op16-global-patch.zip'
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

    $parts = New-Object System.Collections.Generic.List[string]
    if ($Gms) { $parts.Add('Global GMS (8 paths)') }
    if ($WearOS) { $parts.Add('Wear OS / Watch Fix') }
    if ($AntiHans) { $parts.Add('Anti-HANS / Doze Net Fix') }
    if ($Discover) { $parts.Add('Google Discover (REGION_NAME=IN)') }
    if ($GlobalDoze) { $parts.Add('Doze Whitelist') }
    if ($ExpFeatures) { $parts.Add('Exp Features / Autofill / Lens / Wi-Fi 7') }
    if ($Desktop) { $parts.Add('Extended Desktop') }
    if ($Carrier) { $parts.Add('VoLTE/VoWiFi props') }

    $moduleProp = @(
        'id=android_cn_global_patch'
        'name=Android CN-to-Global Toolkit Patch'
        'version=v1.2'
        'versionCode=120'
        'author=Android-CN-To-Global-Toolkit'
        ('description=' + $(if ($parts.Count -gt 0) { $parts -join ', ' } else { 'ColorOS Global Patch' }))
    ) -join "`n"

    $xmlGmsFeatures = @'
<?xml version="1.0" encoding="utf-8"?>
<permissions>
    <feature name="com.google.android.feature.GOOGLE_BUILD" />
    <feature name="com.google.android.feature.GOOGLE_EXPERIENCE" />
    <feature name="com.google.android.feature.EXCHANGE_6_2" />
    <feature name="com.google.android.paid.chrome" />
    <feature name="com.google.android.paid.gms" />
    <feature name="com.google.android.feature.TURBO_PRELOAD" />
    <feature name="com.google.android.feature.WELLBEING" />
</permissions>
'@

    $xmlEmptyPerms = @'
<?xml version="1.0" encoding="utf-8"?>
<permissions>
</permissions>
'@

    $xmlControlCnGms = @'
<oplus-config>
    <oplus-feature name="oplus.software.display_extended_mode" />
</oplus-config>
'@

    $xmlLensConfig = @'
<?xml version="1.0" encoding="utf-8"?>
<config>
  <feature name="com.google.lens.feature.CAMERA_INTEGRATION" />
  <feature name="com.google.lens.feature.IMAGE_INTEGRATION" />
</config>
'@

    $xmlGmsWhitelist = @'
<?xml version="1.0" encoding="utf-8"?>
<config>
    <version>20260515</version>
    <core_app pkg="com.google.android.gms" />
    <enable_component pkg="com.google.android.gms.accountsettings.mg.ui.main.MainActivity" />
    <switch value="enable" />
</config>
'@

    $sysProps = New-Object System.Collections.Generic.List[string]
    if ($Carrier) {
        $sysProps.Add('persist.dbg.ims_volte_enable=1')
        $sysProps.Add('persist.dbg.volte_avail_ovr=1')
        $sysProps.Add('persist.dbg.vt_avail_ovr=1')
        $sysProps.Add('persist.dbg.allow_ims_off=1')
        $sysProps.Add('persist.dbg.wfc_avail_ovr=1')
    }
    if ($ExpFeatures) {
        $sysProps.Add('ro.oplus.wifi.11be_disabled=0')
        $sysProps.Add('ro.opa.eligible_device=true')
    }

    $apply = New-Object System.Collections.Generic.List[string]
    $apply.Add('#!/system/bin/sh')
    $apply.Add('MODDIR="${0%/*}"')
    $apply.Add('PATH=/data/adb/ksu/bin:/data/adb/ap/bin:/system/bin:$PATH')
    $apply.Add('')
    $apply.Add('bind_one() {')
    $apply.Add('  SRC="$1"; DST="$2"')
    $apply.Add('  [ -f "$SRC" ] && [ -f "$DST" ] || return 0')
    $apply.Add('  chmod 0644 "$SRC" 2>/dev/null || true')
    $apply.Add('  chown 0:0 "$SRC" 2>/dev/null || true')
    $apply.Add('  chcon u:object_r:system_file:s0 "$SRC" 2>/dev/null || true')
    $apply.Add('  umount -l "$DST" 2>/dev/null || umount "$DST" 2>/dev/null || true')
    $apply.Add('  mount --bind "$SRC" "$DST" 2>/dev/null || true')
    $apply.Add('  mount -o remount,bind,ro "$DST" 2>/dev/null || true')
    $apply.Add('}')
    $apply.Add('')

    if ($Gms -or $WearOS) {
        $apply.Add('# Patch control_cn_gms.xml cleanly without losing existing display features')
        $apply.Add('CTRL_XML="/my_product/etc/permissions/oplus.feature.control_cn_gms.xml"')
        $apply.Add('CTRL_TMP="$MODDIR/files/patched_control_cn_gms.xml"')
        $apply.Add('umount -l "$CTRL_XML" 2>/dev/null || umount "$CTRL_XML" 2>/dev/null || true')
        $apply.Add('if [ -f "$CTRL_XML" ]; then')
        $apply.Add('  grep -v "oplus.software.disable_cn_gms" "$CTRL_XML" > "$CTRL_TMP"')
        if ($Desktop) {
            $apply.Add('  if ! grep -q "display_extended_mode" "$CTRL_TMP"; then')
            $apply.Add('    grep -v "</oplus-config>" "$CTRL_TMP" > "$CTRL_TMP.1"')
            $apply.Add('    printf "    <oplus-feature name=\"oplus.software.display_extended_mode\" />\n</oplus-config>\n" >> "$CTRL_TMP.1"')
            $apply.Add('    mv "$CTRL_TMP.1" "$CTRL_TMP"')
            $apply.Add('  fi')
        }
        $apply.Add('  bind_one "$CTRL_TMP" "$CTRL_XML"')
        $apply.Add('fi')
        $apply.Add('bind_one "$MODDIR/files/sys_gms_download_app_whitelist.xml" "/my_product/etc/config/sys_gms_download_app_whitelist.xml"')
        $apply.Add('setprop persist.sys.oplus.gservicesRestricted 0 2>/dev/null || true')
        $apply.Add('command -v resetprop >/dev/null 2>&1 && resetprop persist.sys.oplus.gservicesRestricted 0 2>/dev/null || true')
        if ($Gms) {
            $apply.Add('pm enable com.google.android.projection.gearhead 2>/dev/null || true')
        }
        $apply.Add('')
        $apply.Add('# Multi-partition unlock-cn-gms (strips cn.google.services / services_updater cleanly via sed)')
        $apply.Add('idx=0')
        $apply.Add('for f in /my_bigball/etc/permissions/oplus_google_cn_gms_features.xml /my_product/etc/permissions/oplus_google_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_features.xml /product/etc/permissions/cn.google.services.xml /product/etc/permissions/services.cn.google.xml /vendor/etc/permissions/services.cn.google.xml /system/etc/permissions/services.cn.google.xml /system/etc/permissions/com.oppo.features.cn_google.xml /system_ext/etc/permissions/cn.google.services.xml /my_product/etc/permissions/cn.google.services.xml; do')
        $apply.Add('  idx=$((idx + 1))')
        $apply.Add('  umount -l "$f" 2>/dev/null || umount "$f" 2>/dev/null || true')
        $apply.Add('  [ -f "$f" ] || continue')
        $apply.Add('  OUT_XML="$MODDIR/files/patched_cn_gms_${idx}.xml"')
        $apply.Add('  sed "/cn\.google\.services/d;/services_updater/d" "$f" > "$OUT_XML"')
        if ($Gms) {
            $apply.Add('  if [ "${f#*oplus_google_cn_gms_features}" != "$f" ] && ! grep -q "GOOGLE_EXPERIENCE" "$OUT_XML"; then')
            $apply.Add('    cp -f "$MODDIR/files/oplus_google_cn_gms_features.xml" "$OUT_XML"')
            $apply.Add('  fi')
        }
        $apply.Add('  bind_one "$OUT_XML" "$f"')
        $apply.Add('done')
    }

    if ($WearOS) {
        $apply.Add('[ "$(getprop persist.sys.bluetooth.wearcheck_support 2>/dev/null)" = "false" ] && setprop persist.sys.bluetooth.wearcheck_support true 2>/dev/null || true')
        $apply.Add('pm enable com.google.android.gms/com.google.android.gms.wearable.service.WearableService 2>/dev/null || true')
        $apply.Add('pm enable com.google.android.gms/com.google.android.gms.wearable.service.WearableControlService 2>/dev/null || true')
    }

    if ($AntiHans) {
        $apply.Add('# Anti-HANS & Doze network fix for CN ColorOS notifications')
        $apply.Add('BAT_XML="/my_product/etc/permissions/oplusfeature.region_cn.com.oplus.battery.xml"')
        $apply.Add('BAT_TMP="$MODDIR/files/patched_cn_battery.xml"')
        $apply.Add('umount -l "$BAT_XML" 2>/dev/null || umount "$BAT_XML" 2>/dev/null || true')
        $apply.Add('if [ -f "$BAT_XML" ]; then')
        $apply.Add('  sed "/hans_restriction/d;/deviceidle_network_optimization/d" "$BAT_XML" > "$BAT_TMP"')
        $apply.Add('  bind_one "$BAT_TMP" "$BAT_XML"')
        $apply.Add('fi')
    }

    if ($Discover) {
        $apply.Add('REG_XML="/my_region/etc/extension/com.oplus.app-features.xml"')
        $apply.Add('TMP_XML="$MODDIR/files/patched_region_features.xml"')
        $apply.Add('umount -l "$REG_XML" 2>/dev/null || umount "$REG_XML" 2>/dev/null || true')
        $apply.Add('if [ -f "$REG_XML" ]; then')
        $apply.Add('  grep -v "</extend_features>" "$REG_XML" > "$TMP_XML"')
        $apply.Add('  if grep -q "com.android.launcher.REGION_NAME" "$TMP_XML"; then')
        $apply.Add('    sed -E "s/(com\.android\.launcher\.REGION_NAME[^>]*args=\"String:)[^\"]*(\")/\1IN\2/g" "$TMP_XML" > "$TMP_XML.1" && mv "$TMP_XML.1" "$TMP_XML"')
        $apply.Add('  else')
        $apply.Add('    printf "\t<app_feature name=\"com.android.launcher.REGION_NAME\" args=\"String:IN\"/>\n" >> "$TMP_XML"')
        $apply.Add('  fi')
        $apply.Add('  printf "</extend_features>\n" >> "$TMP_XML"')
        $apply.Add('  bind_one "$TMP_XML" "$REG_XML"')
        $apply.Add('fi')
    }

    if ($GlobalDoze) {
        $apply.Add('DOZE_XML="/my_region/etc/battery/sys_deviceidle_whitelist.xml"')
        $apply.Add('TMP_DOZE="$MODDIR/files/patched_deviceidle_whitelist.xml"')
        $apply.Add('umount -l "$DOZE_XML" 2>/dev/null || umount "$DOZE_XML" 2>/dev/null || true')
        $apply.Add('if [ -f "$DOZE_XML" ]; then')
        $apply.Add('  grep -v "</filter-conf>" "$DOZE_XML" > "$TMP_DOZE"')
        $apply.Add('  for pkg in org.telegram.messenger org.telegram.messenger.web com.google.android.gm com.microsoft.appmanager com.discord com.google.android.wearable.app com.google.android.apps.wear.companion com.samsung.android.app.watchmanager com.samsung.android.geargplugin com.samsung.android.waterplugin com.heytap.health.international; do')
        $apply.Add('    grep -q "$pkg" "$TMP_DOZE" || printf "    <wl>%s</wl>\n" "$pkg" >> "$TMP_DOZE"')
        $apply.Add('  done')
        $apply.Add('  printf "</filter-conf>\n" >> "$TMP_DOZE"')
        $apply.Add('  bind_one "$TMP_DOZE" "$DOZE_XML"')
        $apply.Add('fi')
    }

    if ($ExpFeatures) {
        $apply.Add('# Global ColorOS features (exp, Autofill, Assistant, Google Lens) injected cleanly before </permissions>')
        $apply.Add('ALLNET_XML="/my_product/etc/permissions/com.oppo.features_allnet_android.xml"')
        $apply.Add('ALLNET_TMP="$MODDIR/files/patched_allnet_android.xml"')
        $apply.Add('umount -l "$ALLNET_XML" 2>/dev/null || umount "$ALLNET_XML" 2>/dev/null || true')
        $apply.Add('if [ -f "$ALLNET_XML" ]; then')
        $apply.Add('  grep -v "</permissions>" "$ALLNET_XML" > "$ALLNET_TMP"')
        $apply.Add('  for feat in oppo.exp.default.browser android.software.autofill com.oplus.assistantscreen.google_play_exp oppo.version.exp; do')
        $apply.Add('    grep -q "$feat" "$ALLNET_TMP" || printf "    <feature name=\"%s\" />\n" "$feat" >> "$ALLNET_TMP"')
        $apply.Add('  done')
        $apply.Add('  printf "</permissions>\n" >> "$ALLNET_TMP"')
        $apply.Add('  bind_one "$ALLNET_TMP" "$ALLNET_XML"')
        $apply.Add('fi')
        $apply.Add('bind_one "$MODDIR/files/oplus_google_lens_config.xml" "/my_product/etc/permissions/oplus_google_lens_config.xml"')
        $apply.Add('for p in ro.oplus.wifi.11be_disabled=0 ro.opa.eligible_device=true; do')
        $apply.Add('  k="${p%%=*}"; v="${p#*=}"')
        $apply.Add('  command -v resetprop >/dev/null 2>&1 && resetprop "$k" "$v" 2>/dev/null || true')
        $apply.Add('done')
    }

    if ($Desktop) {
        $apply.Add('setprop persist.wm.debug.enforce_display_extended_mode true 2>/dev/null || true')
        $apply.Add('command -v resetprop >/dev/null 2>&1 && resetprop persist.wm.debug.enforce_display_extended_mode true 2>/dev/null || true')
    }

    if ($Carrier) {
        $apply.Add('for p in persist.dbg.ims_volte_enable persist.dbg.volte_avail_ovr persist.dbg.vt_avail_ovr persist.dbg.allow_ims_off persist.dbg.wfc_avail_ovr; do')
        $apply.Add('  setprop "$p" 1 2>/dev/null || true')
        $apply.Add('  command -v resetprop >/dev/null 2>&1 && resetprop "$p" 1 2>/dev/null || true')
        $apply.Add('done')
    }

    $hookSh = "#!/system/bin/sh`nsh `"`${0%/*}/apply.sh`"`n"
    $bootSh = "#!/system/bin/sh`nsleep 5`nsh `"`${0%/*}/apply.sh`"`n"
    $uninstallSh = @(
        '#!/system/bin/sh',
        'for u in /my_bigball/etc/permissions/oplus_google_cn_gms_features.xml /my_product/etc/permissions/oplus_google_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_features.xml /my_product/etc/permissions/oplus.feature.control_cn_gms.xml /my_product/etc/permissions/oplusfeature.region_cn.com.oplus.battery.xml /my_product/etc/config/sys_gms_download_app_whitelist.xml /my_product/etc/permissions/com.oppo.features_allnet_android.xml /my_product/etc/permissions/oplus_google_lens_config.xml /product/etc/permissions/cn.google.services.xml /product/etc/permissions/services.cn.google.xml /vendor/etc/permissions/services.cn.google.xml /system/etc/permissions/services.cn.google.xml /system/etc/permissions/com.oppo.features.cn_google.xml /system_ext/etc/permissions/cn.google.services.xml /my_product/etc/permissions/cn.google.services.xml /my_region/etc/extension/com.oplus.app-features.xml /my_region/etc/battery/sys_deviceidle_whitelist.xml; do',
        '  umount -l "$u" 2>/dev/null || umount "$u" 2>/dev/null || true',
        'done'
    ) -join "`n"
    $customizeSh = @(
        '#!/system/bin/sh',
        "ui_print '- Installing Android CN-to-Global Toolkit Patch...'",
        'chmod 0755 $MODPATH/apply.sh $MODPATH/post-fs-data.sh $MODPATH/service.sh $MODPATH/boot-completed.sh $MODPATH/uninstall.sh',
        'sh "$MODPATH/apply.sh" 2>/dev/null || true',
        "ui_print '- Done! Use Soft Reboot (zygote restart) if on temp-root.'"
    ) -join "`n"

    $archive = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        Add-ZipTextEntry $archive 'module.prop' ($moduleProp + "`n")
        if ($sysProps.Count -gt 0) {
            Add-ZipTextEntry $archive 'system.prop' (($sysProps -join "`n") + "`n")
        }
        Add-ZipTextEntry $archive 'customize.sh' ($customizeSh + "`n")
        Add-ZipTextEntry $archive 'apply.sh' (($apply -join "`n") + "`n")
        Add-ZipTextEntry $archive 'post-fs-data.sh' $hookSh
        Add-ZipTextEntry $archive 'service.sh' $hookSh
        Add-ZipTextEntry $archive 'boot-completed.sh' $bootSh
        Add-ZipTextEntry $archive 'uninstall.sh' ($uninstallSh + "`n")
        Add-ZipTextEntry $archive 'skip_mount' ''
        Add-ZipTextEntry $archive 'files/oplus_google_cn_gms_features.xml' $xmlGmsFeatures
        Add-ZipTextEntry $archive 'files/oplus.feature.control_cn_gms.xml' $xmlControlCnGms
        Add-ZipTextEntry $archive 'files/oplus_google_lens_config.xml' $xmlLensConfig
        Add-ZipTextEntry $archive 'files/sys_gms_download_app_whitelist.xml' $xmlGmsWhitelist
        Add-ZipTextEntry $archive 'files/empty_permissions.xml' $xmlEmptyPerms
    } finally {
        $archive.Dispose()
    }
    return $zipPath
}

function Install-RootModuleZip {
    param([string]$ZipPath)
    if (-not (Test-Path -LiteralPath $ZipPath)) { throw ('ZIP-модуль не найден: ' + $ZipPath) }
    Ensure-Device
    if (-not (Test-DeviceRoot)) {
        throw 'Root (su) не обнаружен. Прошивка модуля невозможна.'
    }
    $remote = '/data/local/tmp/op16-module.zip'
    [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $ZipPath, $remote) -Timeout 60)
    $cmd = 'PATH=/data/adb/ksu/bin:/data/adb/ap/bin:/system/bin:$PATH; ' +
           'if command -v ksud >/dev/null 2>&1; then ksud module install "' + $remote + '"; ' +
           'elif command -v apd >/dev/null 2>&1; then apd module install "' + $remote + '"; ' +
           'elif command -v magisk >/dev/null 2>&1; then magisk --install-module "' + $remote + '"; ' +
           'else echo "NO_MANAGER"; exit 2; fi'
    $out = Invoke-SuShell $cmd
    Invoke-Sh ('rm -f ' + $remote) -AllowFail | Out-Null
    if ($out -match 'NO_MANAGER') {
        throw 'Не найден менеджер модулей (ksud / apd / magisk). Прошейте ZIP вручную: ' + $ZipPath
    }
    Ok ('Модуль установлен: ' + [IO.Path]::GetFileName($ZipPath))
    if ($out) { Say ('  ' + ($out -split "`r?`n" | Select-Object -First 3) -join ' ') }
}

function Show-RootPatchStatus {
    Ensure-Device
    Head 'Статус Root-патча и системных флагов'
    $hasRoot = Test-DeviceRoot
    if ($hasRoot) { Ok 'Root (su) активен' } else { Warn 'Root (su) не найден — доступна только сборка ZIP без прошивки' }
    if ($hasRoot) {
        $modDir = (Invoke-SuShell 'if [ -d /data/adb/modules/android_cn_global_patch ] || [ -d /data/adb/modules_update/android_cn_global_patch ] || [ -d /data/adb/modules/op16_global_patch ]; then echo YES; else echo NO; fi').Trim()
        $mounts = (Invoke-SuShell 'grep -E "cn\.google\.services|oplus_google_cn_gms|control_cn_gms|sys_gms_download_app_whitelist|app-features|deviceidle_whitelist|oplusfeature\.region_cn\.com\.oplus\.battery|features_allnet_android|oplus_google_lens_config" /proc/1/mounts 2>/dev/null | wc -l').Trim()
        $wearSvc = (Invoke-SuShell 'pm list packages -d 2>/dev/null | grep -q com.google.android.gms || echo ACTIVE').Trim()
        Say ('  Модуль android_cn_global_patch: ' + $(if ($modDir -match 'YES') { 'установлен' } else { 'не установлен' }))
        Say ('  Активных bind-mount:            ' + $mounts)
        Say ('  GMS:                            ' + $wearSvc)
    }
}

function Remove-RootPatch {
    Ensure-Device
    if (-not (Test-DeviceRoot)) { throw 'Root (su) не обнаружен.' }
    Head 'Удаление Root-патча'
    $umountList = '/my_bigball/etc/permissions/oplus_google_cn_gms_features.xml /my_product/etc/permissions/oplus_google_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_gms_features.xml /my_heytap/etc/permissions/my_heytap_cn_features.xml /my_product/etc/permissions/oplus.feature.control_cn_gms.xml /my_product/etc/permissions/oplusfeature.region_cn.com.oplus.battery.xml /my_product/etc/config/sys_gms_download_app_whitelist.xml /my_product/etc/permissions/com.oppo.features_allnet_android.xml /my_product/etc/permissions/oplus_google_lens_config.xml /product/etc/permissions/cn.google.services.xml /product/etc/permissions/services.cn.google.xml /vendor/etc/permissions/services.cn.google.xml /system/etc/permissions/services.cn.google.xml /system/etc/permissions/com.oppo.features.cn_google.xml /system_ext/etc/permissions/cn.google.services.xml /my_product/etc/permissions/cn.google.services.xml /my_region/etc/extension/com.oplus.app-features.xml /my_region/etc/battery/sys_deviceidle_whitelist.xml'
    $cmd = 'for ID in android_cn_global_patch op16_global_patch; do for BASE in /data/adb/modules /data/adb/modules_update; do MOD="$BASE/$ID"; if [ -d "$MOD" ]; then [ -f "$MOD/uninstall.sh" ] && sh "$MOD/uninstall.sh"; rm -rf "$MOD"; fi; done; done; for u in ' + $umountList + '; do umount -l "$u" 2>/dev/null || umount "$u" 2>/dev/null || true; done; echo REMOVED'
    $out = Invoke-SuShell $cmd
    if ($out -match 'REMOVED') {
        Ok 'Root-патч размонтирован и удалён. Сделайте Soft Reboot для применения.'
    } else {
        Warn ('Ответ su: ' + $out)
    }
}

function Invoke-SoftReboot {
    param([ValidateSet('soft', 'full')][string]$Mode = 'soft')
    Ensure-Device
    if ($Mode -eq 'full') {
        Warn 'Обычная перезагрузка сбросит временный root (если используется temp-root).'
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'reboot') -Timeout 20)
        Ok 'Команда полной перезагрузки отправлена.'
        return
    }
    if (-not (Test-DeviceRoot)) { throw 'Для Soft Reboot (перезапуск zygote) требуется root (su).' }
    Head 'Soft Reboot (перезапуск Android-оболочки)'
    Warn 'Временный root сохранится. Экран погаснет на 10-25 секунд.'
    [void](Invoke-SuShell 'setprop ctl.restart zygote')
    Ok 'Soft Reboot запущен.'
}

function Invoke-RootPatchCli {
    param(
        [bool]$Gms = $true,
        [bool]$WearOS = $true,
        [bool]$Discover = $true,
        [bool]$GlobalDoze = $true,
        [bool]$AntiHans = $true,
        [bool]$ExpFeatures = $false,
        [bool]$Desktop = $false,
        [bool]$Carrier = $false,
        [switch]$Apply,
        [switch]$Remove,
        [switch]$Status
    )
    if ($Status) { Show-RootPatchStatus; return }
    if ($Remove) { Remove-RootPatch; return }

    Head 'Конструктор Root-патча'
    Warn 'Внимание: Root-модификации (особенно temp-root) могут нарушить работу банков и Play Integrity.'
    $zip = Build-GlobalRootPatchZip -Gms:$Gms -WearOS:$WearOS -Discover:$Discover -GlobalDoze:$GlobalDoze -AntiHans:$AntiHans -ExpFeatures:$ExpFeatures -Desktop:$Desktop -Carrier:$Carrier
    Ok ('ZIP-модуль собран: ' + $zip)
    if (-not $Apply) {
        Say '  Прошить через su (KernelSU/Magisk/APatch): .\toolkit.ps1 rootpatch -Apply'
        Say '  Удалить модуль: .\toolkit.ps1 rootpatch -Remove'
        return
    }
    Install-RootModuleZip -ZipPath $zip
    Say '  Чтобы изменения вступили в силу без потери temp-root: .\toolkit.ps1 reboot -Soft'
}

function Get-ModguardPath {
    return (Join-Path (Get-DeviceDir) 'modguard.json')
}

function Read-ModguardState {
    $path = Get-ModguardPath
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { return (Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}

function Invoke-Modguard {
    <#
    .SYNOPSIS
        Сторож root-модулей: снимок до установки, проверка после загрузки и
        отключение только новых модулей, если телефон не загрузился.
    #>
    param(
        [ValidateSet('arm', 'check', 'recover', 'status')][string]$Action = 'status',
        [string]$Module = ''
    )
    Ensure-Device
    $path = Get-ModguardPath
    $state = Read-ModguardState

    switch ($Action) {
        'arm' {
            $hasRoot = Test-DeviceRoot
            $rows = @(Get-RootModuleRows)
            $modules = [ordered]@{}
            foreach ($m in $rows) {
                $modules[$m.Id] = [ordered]@{ name = $m.Name; version = $m.Version; disabled = [bool]$m.Disabled }
            }
            $snap = [ordered]@{
                armedAt       = (Get-Date -Format 's')
                device        = $script:DeviceHash
                build         = [string](Get-Prop 'ro.build.display.id')
                bootId        = (Get-BootId)
                bootCompleted = (Get-BootCompleted)
                root          = $hasRoot
                modules       = $modules
            }
            ($snap | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $path -Encoding UTF8
            Ok ('Сторож модулей взведён: ' + (Split-Path $path -Leaf))
            if ($hasRoot) {
                Say ('  Root-модулей до изменений: ' + $rows.Count)
            } else {
                Warn '  Без root список модулей недоступен — сохранено только состояние загрузки.'
            }
            Say '  После перезагрузки: toolkit.cmd modguard -Action check'
            Say '  Если телефон не загрузился: toolkit.cmd modguard -Action recover'
        }
        'check' {
            if (-not $state) { Warn 'Сторож не взведён: сначала toolkit.cmd modguard -Action arm.'; return }
            $bootId = Get-BootId
            $completed = Get-BootCompleted
            Say ('  Взведён: ' + $state.armedAt + ' · сборка ' + $state.build)
            if ($bootId -and $state.bootId -and $bootId -eq [string]$state.bootId) {
                Say '  Перезагрузки не было — сравнивать нечего.'
            } else {
                Ok '  Загрузка сменилась (boot_id другой).'
            }
            if ($completed) { Ok '  Загрузка завершена (sys.boot_completed=1).' } else { Warn '  Загрузка не завершена: sys.boot_completed != 1.' }
            if ($state.root -and (Test-DeviceRoot)) {
                $rows = @(Get-RootModuleRows)
                $beforeIds = @($state.modules.PSObject.Properties.Name)
                $nowIds = @($rows | ForEach-Object { $_.Id })
                $new = @($rows | Where-Object { $beforeIds -notcontains $_.Id })
                $missing = @($beforeIds | Where-Object { $nowIds -notcontains $_ })
                if ($new.Count -gt 0) {
                    Warn ('  Новые модули: ' + (($new | ForEach-Object { $_.Id }) -join ', '))
                } else {
                    Say '  Новых модулей нет.'
                }
                if ($missing.Count -gt 0) { Say ('  Пропали модули: ' + ($missing -join ', ')) }
                $off = @($rows | Where-Object { $_.Disabled })
                if ($off.Count -gt 0) { Warn ('  Отключены флагом disable: ' + (($off | ForEach-Object { $_.Id }) -join ', ')) }
            } else {
                Warn '  Список модулей не сравнить: сейчас нет root (или его не было при взводе).'
            }
        }
        'recover' {
            if (-not $state) { Warn 'Сторож не взведён: нечего восстанавливать.'; return }
            if (-not (Test-DeviceRoot)) { throw 'Для отключения модулей нужен root (su).' }
            $rows = @(Get-RootModuleRows)
            $beforeIds = @($state.modules.PSObject.Properties.Name)
            $targets = @()
            if ($Module) {
                if ($Module -notmatch '^[A-Za-z0-9_.-]+$') { throw 'Недопустимый id модуля.' }
                $targets = @($rows | Where-Object { $_.Id -eq $Module })
                if ($targets.Count -eq 0) { throw ('Модуль ' + $Module + ' не найден в /data/adb/modules.') }
            } else {
                $targets = @($rows | Where-Object { $beforeIds -notcontains $_.Id })
            }
            if ($targets.Count -eq 0) { Warn 'Новых модулей с момента взвода нет — отключать нечего.'; return }
            Head 'Отключение модулей, установленных после взвода'
            foreach ($m in $targets) {
                $cmd = 'touch /data/adb/modules/' + $m.Id + '/disable'
                [void](Invoke-SuShell $cmd)
                $check = (Invoke-SuShell ('[ -f /data/adb/modules/' + $m.Id + '/disable ] && echo YES || echo NO')).Trim()
                if ($check -eq 'YES') { Ok ('  Отключён: ' + $m.Id) } else { Warn ('  Не удалось отключить: ' + $m.Id) }
            }
            Say '  Перезагрузите телефон: .\toolkit.ps1 reboot -Full'
        }
        default {
            if (-not $state) { Warn 'Сторож не взведён: toolkit.cmd modguard -Action arm.'; return }
            Head 'Сторож root-модулей'
            Say ('  Взведён: ' + $state.armedAt + ' · сборка ' + $state.build)
            Say ('  Root при взводе: ' + $(if ($state.root) { 'да' } else { 'нет' }))
            Say ('  Модулей в снимке: ' + @($state.modules.PSObject.Properties | ForEach-Object { $_.Name }).Count)
            Say ('  Текущий boot_id: ' + $(if ((Get-BootId)) { 'есть' } else { 'не читается' }))
            Say ('  Загрузка завершена: ' + $(if (Get-BootCompleted) { 'да' } else { 'нет' }))
            Say ('  Файл: ' + $path)
        }
    }
}
