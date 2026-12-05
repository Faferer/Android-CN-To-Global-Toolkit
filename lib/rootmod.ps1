# rootmod.ps1 - опциональный конструктор Root-патча (Magisk / KernelSU / APatch) и Soft Reboot.
# Не содержит эксплойтов: работает только если пользователь уже получил root (su).
# Метод bind-mount XML для ColorOS адаптирован из открытых наработок сообщества и ColorOS-Globalizer.

function Test-DeviceRoot {
    $out = (Invoke-Sh "su -c id 2>/dev/null || true" -AllowFail).Trim()
    return ($out -match 'uid=0')
}

function Invoke-SuShell {
    param([string]$Command)
    $escaped = $Command.Replace("'", "'\''")
    return (Invoke-Sh ("su -c '" + $escaped + "'") -AllowFail)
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
        [bool]$Desktop = $false,
        [bool]$Carrier = $false
    )
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $outDir = Get-ModulesOutDir
    $zipPath = Join-Path $outDir 'op16-global-patch.zip'
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

    $parts = New-Object System.Collections.Generic.List[string]
    if ($Gms) { $parts.Add('Global GMS') }
    if ($WearOS) { $parts.Add('Wear OS / OHealth Global Fix') }
    if ($Discover) { $parts.Add('Google Discover (REGION_NAME=IN)') }
    if ($GlobalDoze) { $parts.Add('Doze Whitelist') }
    if ($Desktop) { $parts.Add('Extended Desktop') }
    if ($Carrier) { $parts.Add('VoLTE/VoWiFi props') }

    $moduleProp = @(
        'id=android_cn_global_patch'
        'name=Android CN-to-Global Toolkit Patch'
        'version=v1.0'
        'versionCode=100'
        'author=Android-CN-To-Global-Toolkit (bind-mount method adapted from ColorOS-Globalizer)'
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

    $xmlGmsWhitelist = @'
<?xml version="1.0" encoding="utf-8"?>
<config>
    <version>20260515</version>
    <core_app pkg="com.google.android.gms" />
    <enable_component pkg="com.google.android.gms.accountsettings.mg.ui.main.MainActivity" />
    <switch value="enable" />
</config>
'@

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
        $apply.Add('bind_one "$MODDIR/files/oplus_google_cn_gms_features.xml" "/my_product/etc/permissions/oplus_google_cn_gms_features.xml"')
        $apply.Add('bind_one "$MODDIR/files/oplus.feature.control_cn_gms.xml" "/my_product/etc/permissions/oplus.feature.control_cn_gms.xml"')
        $apply.Add('bind_one "$MODDIR/files/sys_gms_download_app_whitelist.xml" "/my_product/etc/config/sys_gms_download_app_whitelist.xml"')
        $apply.Add('setprop persist.sys.oplus.gservicesRestricted 0 2>/dev/null || true')
        $apply.Add('command -v resetprop >/dev/null 2>&1 && resetprop persist.sys.oplus.gservicesRestricted 0 2>/dev/null || true')
    }

    if ($WearOS) {
        $apply.Add('for f in /product/etc/permissions/cn.google.services.xml /system/etc/permissions/cn.google.services.xml /system_ext/etc/permissions/cn.google.services.xml /my_product/etc/permissions/cn.google.services.xml; do')
        $apply.Add('  bind_one "$MODDIR/files/empty_permissions.xml" "$f"')
        $apply.Add('done')
        $apply.Add('[ "$(getprop persist.sys.bluetooth.wearcheck_support 2>/dev/null)" = "false" ] && setprop persist.sys.bluetooth.wearcheck_support true 2>/dev/null || true')
        $apply.Add('pm enable com.google.android.gms/com.google.android.gms.wearable.service.WearableService 2>/dev/null || true')
        $apply.Add('pm enable com.google.android.gms/com.google.android.gms.wearable.service.WearableControlService 2>/dev/null || true')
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

    if ($Desktop) {
        $apply.Add('setprop persist.wm.debug.enforce_display_extended_mode true 2>/dev/null || true')
        $apply.Add('command -v resetprop >/dev/null 2>&1 && resetprop persist.wm.debug.enforce_display_extended_mode true 2>/dev/null || true')
    }

    if ($Carrier) {
        $apply.Add('for p in persist.dbg.ims_volte_enable persist.dbg.volte_avail_ovr persist.dbg.vt_avail_ovr persist.dbg.wfc_avail_ovr; do')
        $apply.Add('  setprop "$p" 1 2>/dev/null || true')
        $apply.Add('  command -v resetprop >/dev/null 2>&1 && resetprop "$p" 1 2>/dev/null || true')
        $apply.Add('done')
    }

    $hookSh = "#!/system/bin/sh`nsh `"`${0%/*}/apply.sh`"`n"
    $bootSh = "#!/system/bin/sh`nsleep 5`nsh `"`${0%/*}/apply.sh`"`n"
    $uninstallSh = @(
        '#!/system/bin/sh',
        'umount -l /my_product/etc/permissions/oplus_google_cn_gms_features.xml 2>/dev/null || true',
        'umount -l /my_product/etc/permissions/oplus.feature.control_cn_gms.xml 2>/dev/null || true',
        'umount -l /my_product/etc/config/sys_gms_download_app_whitelist.xml 2>/dev/null || true',
        'umount -l /product/etc/permissions/cn.google.services.xml 2>/dev/null || true',
        'umount -l /system/etc/permissions/cn.google.services.xml 2>/dev/null || true',
        'umount -l /system_ext/etc/permissions/cn.google.services.xml 2>/dev/null || true',
        'umount -l /my_product/etc/permissions/cn.google.services.xml 2>/dev/null || true',
        'umount -l /my_region/etc/extension/com.oplus.app-features.xml 2>/dev/null || true',
        'umount -l /my_region/etc/battery/sys_deviceidle_whitelist.xml 2>/dev/null || true'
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
        Add-ZipTextEntry $archive 'customize.sh' ($customizeSh + "`n")
        Add-ZipTextEntry $archive 'apply.sh' (($apply -join "`n") + "`n")
        Add-ZipTextEntry $archive 'post-fs-data.sh' $hookSh
        Add-ZipTextEntry $archive 'service.sh' $hookSh
        Add-ZipTextEntry $archive 'boot-completed.sh' $bootSh
        Add-ZipTextEntry $archive 'uninstall.sh' ($uninstallSh + "`n")
        Add-ZipTextEntry $archive 'skip_mount' ''
        Add-ZipTextEntry $archive 'files/oplus_google_cn_gms_features.xml' $xmlGmsFeatures
        Add-ZipTextEntry $archive 'files/oplus.feature.control_cn_gms.xml' $xmlControlCnGms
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
        $modDir = (Invoke-SuShell '[ -d /data/adb/modules/op16_global_patch ] && echo YES || echo NO').Trim()
        $mounts = (Invoke-SuShell 'grep -E "cn\.google\.services|oplus_google_cn_gms|app-features|deviceidle_whitelist" /proc/1/mounts 2>/dev/null | wc -l').Trim()
        $wearSvc = (Invoke-SuShell 'pm list packages -d 2>/dev/null | grep -q com.google.android.gms || echo ACTIVE').Trim()
        Say ('  Модуль op16_global_patch: ' + $(if ($modDir -match 'YES') { 'установлен' } else { 'не установлен' }))
        Say ('  Активных bind-mount:      ' + $mounts)
        Say ('  GMS:                      ' + $wearSvc)
    }
}

function Remove-RootPatch {
    Ensure-Device
    if (-not (Test-DeviceRoot)) { throw 'Root (su) не обнаружен.' }
    Head 'Удаление Root-патча'
    $cmd = 'MOD=/data/adb/modules/op16_global_patch; [ -f "$MOD/uninstall.sh" ] && sh "$MOD/uninstall.sh"; rm -rf "$MOD"; echo REMOVED'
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
    $zip = Build-GlobalRootPatchZip -Gms:$Gms -WearOS:$WearOS -Discover:$Discover -GlobalDoze:$GlobalDoze -Desktop:$Desktop -Carrier:$Carrier
    Ok ('ZIP-модуль собран: ' + $zip)
    if (-not $Apply) {
        Say '  Прошить через su (KernelSU/Magisk/APatch): .\toolkit.ps1 rootpatch -Apply'
        Say '  Удалить модуль: .\toolkit.ps1 rootpatch -Remove'
        return
    }
    Install-RootModuleZip -ZipPath $zip
    Say '  Чтобы изменения вступили в силу без потери temp-root: .\toolkit.ps1 reboot -Soft'
}
