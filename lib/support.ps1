# support.ps1 - диагностический бандл и пользовательские профили.

$script:SupportPropPrefixes = @(
    'ro.product.', 'ro.build.', 'ro.boot.', 'ro.hardware', 'ro.board',
    'ro.miui.', 'ro.mi.os.', 'ro.oplus', 'ro.realme', 'ro.oppo',
    'ro.vivo.', 'ro.samsung.', 'ro.hihonor.', 'ro.vendor.',
    'persist.sys.locale', 'ro.sf.', 'ro.treble', 'ro.crypto', 'ro.secure', 'ro.debuggable'
)
$script:SupportPropDeny = '(?i)serial|imei|imsi|iccid|msisdn|account|email|android_id|macaddr|mac$'

function Get-ProfilesDir {
    return (Join-Path $script:Root 'profiles')
}

function Get-CommunityProfiles {
    $list = New-Object System.Collections.Generic.List[object]
    $dir = Get-ProfilesDir
    if (-not (Test-Path -LiteralPath $dir)) { return $list.ToArray() }
    foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.json' -File | Sort-Object Name)) {
        if ($f.Name -like '*.schema.json') { continue }
        try {
            $j = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            $list.Add($j)
        } catch {
            Warn ('Профиль ' + $f.Name + ' не прочитан: ' + $_.Exception.Message)
        }
    }
    return $list.ToArray()
}

function Get-CommunityMap {
    param([string]$Kind)
    $map = @{}
    foreach ($p in (Get-CommunityProfiles)) {
        if (-not $p.PSObject.Properties[$Kind]) { continue }
        foreach ($prop in $p.$Kind.PSObject.Properties) {
            if (Test-PackageName $prop.Name) { $map[$prop.Name] = [string]$prop.Value }
        }
    }
    return $map
}

function Get-CommunityPackages {
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($p in (Get-CommunityProfiles)) {
        if (-not $p.PSObject.Properties['packages']) { continue }
        foreach ($r in $p.packages) {
            if (-not $r.package -or -not (Test-PackageName ([string]$r.package))) { continue }
            $rows.Add([pscustomobject]@{
                package   = [string]$r.package
                tier      = [string]$r.tier
                recommend = [string]$r.recommend
                family    = [string]$r.family
                region    = [string]$r.region
                note      = [string]$r.note
            })
        }
    }
    return $rows.ToArray()
}

function Get-SafeProps {
    $all = Get-PropMap
    $safe = [ordered]@{}
    foreach ($k in ($all.Keys | Sort-Object)) {
        if ($k -match $script:SupportPropDeny) { continue }
        $ok = $false
        foreach ($prefix in $script:SupportPropPrefixes) {
            if ($k.StartsWith($prefix)) { $ok = $true; break }
        }
        if ($ok) { $safe[$k] = [string]$all[$k] }
    }
    return $safe
}

function Get-SettingNamespaceMap {
    param([string]$Namespace)
    $map = @{}
    if ($Namespace -notin @('global', 'secure', 'system')) { return $map }
    $out = Invoke-Sh ('settings list ' + $Namespace) -AllowFail
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^([A-Za-z0-9_.]+)=(.*)$') { $map[$Matches[1]] = $Matches[2] }
    }
    return $map
}

function Get-CapabilityData {
    # Что реально доступно на этом телефоне: root, менеджер, модули, Zygisk,
    # SUSFS, sysfs-интерфейсы и наличие ключей settings. Только чтение.
    Ensure-Device
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    $nsMaps = [ordered]@{}
    foreach ($ns in @('global', 'secure', 'system')) { $nsMaps[$ns] = Get-SettingNamespaceMap -Namespace $ns }

    $keyState = [ordered]@{}
    $present = 0
    $absent = 0
    foreach ($key in (Get-ToolSettingKeys)) {
        $parts = $key -split ' '
        if ($parts.Count -ne 2) { continue }
        $exists = $nsMaps[$parts[0]].ContainsKey($parts[1])
        $keyState[$key] = $(if ($exists) { 'present' } else { 'absent' })
        if ($exists) { $present++ } else { $absent++ }
    }

    $hasRoot = Test-DeviceRoot
    $manager = ''
    $managerVersion = ''
    $susfs = $false
    $modules = @()
    if ($hasRoot) {
        $manager = (Invoke-SuShell 'if [ -d /data/adb/ksu ]; then echo KernelSU; elif [ -d /data/adb/ap ]; then echo APatch; elif [ -d /data/adb/magisk ]; then echo Magisk; else echo su; fi').Trim()
        $managerVersion = (Invoke-SuShell 'magisk -v 2>/dev/null || ksud -V 2>/dev/null || apd -V 2>/dev/null || true').Trim()
        $susfs = ((Invoke-SuShell 'ls /data/adb/ksu/bin 2>/dev/null | grep -ci susfs || true').Trim() -match '^[1-9]')
        $modules = @(Get-RootModuleRows)
    }
    $zygisk = @($modules | Where-Object { ($_.Id + ' ' + $_.Name) -match '(?i)zygisk' })
    $governor = ((Invoke-Sh 'test -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor && echo yes || echo no' -AllowFail).Trim() -eq 'yes')
    $thermal = 0
    [void][int]::TryParse((Invoke-Sh 'ls -d /sys/class/thermal/thermal_zone* 2>/dev/null | wc -l' -AllowFail).Trim(), [ref]$thermal)

    return [pscustomobject]@{
        Time            = (Get-Date -Format 's')
        Model           = [string]$props['ro.product.model']
        Device          = [string]$props['ro.product.device']
        Build           = [string]$props['ro.build.display.id']
        Android         = [string]$props['ro.build.version.release']
        Sdk             = [string]$props['ro.build.version.sdk']
        Abi             = [string]$props['ro.product.cpu.abi']
        Kernel          = (Invoke-Sh 'uname -r' -AllowFail).Trim()
        Profile         = (Format-DeviceProfile $profile)
        SupportLevel    = [string]$profile.LevelLabel
        Root            = $hasRoot
        Manager         = $manager
        ManagerVersion  = $managerVersion
        Susfs           = $susfs
        Modules         = $modules
        Zygisk          = $zygisk
        Governor        = $governor
        ThermalZones    = $thermal
        SettingsPresent = $present
        SettingsAbsent  = $absent
        Settings        = $keyState
    }
}

function Format-CapabilityText {
    param($Data)
    if (-not $Data) { return 'Возможности устройства не определены.' }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('Возможности устройства (' + $Data.Time + ')')
    [void]$sb.AppendLine('Модель: ' + $Data.Model + ' (' + $Data.Device + ') · сборка ' + $Data.Build)
    [void]$sb.AppendLine('Android ' + $Data.Android + ' / SDK ' + $Data.Sdk + ' · ABI ' + $Data.Abi + ' · ядро ' + $Data.Kernel)
    [void]$sb.AppendLine('Профиль: ' + $Data.Profile + ' · поддержка: ' + $Data.SupportLevel)
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('Root: ' + $(if ($Data.Root) { 'есть' } else { 'нет (только ADB)' }))
    if ($Data.Root) {
        [void]$sb.AppendLine('Менеджер: ' + $Data.Manager + $(if ($Data.ManagerVersion) { ' · ' + $Data.ManagerVersion } else { '' }))
        [void]$sb.AppendLine('SUSFS: ' + $(if ($Data.Susfs) { 'присутствует' } else { 'не найден' }))
        [void]$sb.AppendLine('Root-модулей: ' + @($Data.Modules).Count)
        foreach ($m in @($Data.Modules)) {
            [void]$sb.AppendLine('  ' + $m.Id + ' · ' + $m.Name + ' ' + $m.Version + $(if ($m.Disabled) { ' [disable]' } else { '' }))
        }
        $zg = @($Data.Zygisk)
        [void]$sb.AppendLine('Zygisk-провайдер: ' + $(if ($zg.Count -gt 0) { (($zg | ForEach-Object { $_.Id + ' (' + $_.Name + ')' }) -join ', ') } else { 'модулем не виден (возможен встроенный Zygisk Magisk)' }))
    } else {
        [void]$sb.AppendLine('Модули и SUSFS не проверяются без root — это не значит, что их нет.')
    }
    [void]$sb.AppendLine('sysfs CPU governor: ' + $(if ($Data.Governor) { 'доступен' } else { 'нет' }))
    [void]$sb.AppendLine('Термальных зон: ' + $Data.ThermalZones)
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('Ключи настроек тулкита: ' + $Data.SettingsPresent + ' есть, ' + $Data.SettingsAbsent + ' отсутствуют.')
    foreach ($k in $Data.Settings.Keys) {
        if ($Data.Settings[$k] -eq 'absent') { [void]$sb.AppendLine('  отсутствует: ' + $k) }
    }
    return $sb.ToString()
}

function Get-DiagnosticVerdict {
    param($Caps)
    $facts = New-Object System.Collections.Generic.List[string]
    $hypotheses = New-Object System.Collections.Generic.List[string]
    $recommendations = New-Object System.Collections.Generic.List[string]
    if ($Caps) {
        $facts.Add('Модель ' + $Caps.Model + ' (' + $Caps.Device + '), сборка ' + $Caps.Build + ', Android ' + $Caps.Android + ' / SDK ' + $Caps.Sdk + '.')
        $facts.Add('Ядро: ' + $Caps.Kernel + '. Root: ' + $(if ($Caps.Root) { 'есть (' + $Caps.Manager + ')' } else { 'нет' }))
        $facts.Add('Ключи settings: ' + $Caps.SettingsPresent + ' присутствуют, ' + $Caps.SettingsAbsent + ' отсутствуют.')
        if (@($Caps.Modules).Count -gt 0) { $facts.Add('Root-модулей: ' + @($Caps.Modules).Count + '. Zygisk-модулей: ' + @($Caps.Zygisk).Count + '.') }
        if ($Caps.Susfs) { $facts.Add('SUSFS присутствует в /data/adb/ksu/bin.') }
        if ($Caps.SettingsAbsent -gt 0) {
            $hypotheses.Add('Отсутствующие ключи settings — не ошибка: прошивка или регион их не публикует, запись будет проигнорирована.')
        }
        if (-not $Caps.Root) {
            $hypotheses.Add('Без root модули, ядро и SUSFS не проверяются; ограничения ADB-режима не говорят о неисправности телефона.')
        }
        if ($Caps.Root -and @($Caps.Zygisk).Count -eq 0) {
            $hypotheses.Add('Zygisk-модуль не найден: возможен встроенный Zygisk Magisk или провайдер не установлен.')
        }
    }
    if ($script:OtaChanged) {
        $hypotheses.Add('После OTA (' + $script:OtaChanged + ') часть настроек могла вернуться к стоковым значениям.')
        $recommendations.Add('Проверить возврат пакетов и настроек: toolkit.cmd post-ota -Apply')
    }
    $recommendations.Add('Полный текстовый отчёт: toolkit.cmd report')
    $recommendations.Add('Повторить проверку после изменений: toolkit.cmd caps')
    if ($Caps -and $Caps.SettingsAbsent -gt 0) {
        $recommendations.Add('Не считать отсутствующие ключи ошибкой: смотрите итог «не поддерживается прошивкой».')
    }
    return [pscustomobject]@{
        Facts           = $facts.ToArray()
        Hypotheses      = $hypotheses.ToArray()
        Recommendations = $recommendations.ToArray()
    }
}

function Format-VerdictText {
    param($Verdict)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('=== Факты ===')
    foreach ($f in $Verdict.Facts) { [void]$sb.AppendLine('- ' + $f) }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('=== Гипотезы (требуют проверки) ===')
    if (@($Verdict.Hypotheses).Count -eq 0) { [void]$sb.AppendLine('- нет') }
    foreach ($h in $Verdict.Hypotheses) { [void]$sb.AppendLine('- ' + $h) }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('=== Рекомендации ===')
    foreach ($r in $Verdict.Recommendations) { [void]$sb.AppendLine('- ' + $r) }
    return $sb.ToString()
}

function Invoke-CapabilityReport {
    param([switch]$Json)
    Ensure-Device
    $data = Get-CapabilityData
    Head 'Возможности устройства'
    Say ('  ' + $data.Model + ' (' + $data.Device + ') · ' + $data.Build + ' · Android ' + $data.Android + ' / SDK ' + $data.Sdk)
    Say ('  Ядро: ' + $data.Kernel + ' · ABI ' + $data.Abi)
    if ($data.Root) {
        Ok ('  Root: есть · менеджер: ' + $data.Manager + $(if ($data.ManagerVersion) { ' · ' + $data.ManagerVersion } else { '' }))
        Say ('  SUSFS: ' + $(if ($data.Susfs) { 'есть' } else { 'не найден' }) + ' · root-модулей: ' + @($data.Modules).Count)
        foreach ($m in @($data.Modules)) {
            Say ('    ' + $m.Id + ' · ' + $m.Name + ' ' + $m.Version + $(if ($m.Disabled) { ' [disable]' } else { '' }))
        }
        $zg = @($data.Zygisk)
        if ($zg.Count -gt 0) {
            Ok ('  Zygisk: ' + (($zg | ForEach-Object { $_.Id + ' (' + $_.Name + ')' }) -join ', '))
        } else {
            Warn '  Zygisk-модуль не найден: возможен встроенный Zygisk Magisk или провайдер не установлен.'
        }
    } else {
        Warn '  Root: нет — модули, SUSFS и ядро не проверяются (это не значит, что их нет).'
    }
    Say ('  sysfs CPU governor: ' + $(if ($data.Governor) { 'доступен' } else { 'нет' }) + ' · термальных зон: ' + $data.ThermalZones)
    Say ('  Ключи settings: ' + $data.SettingsPresent + ' есть, ' + $data.SettingsAbsent + ' отсутствуют.')
    foreach ($k in $data.Settings.Keys) {
        if ($data.Settings[$k] -eq 'absent') { Say ('    отсутствует: ' + $k) }
    }
    if ($Json) {
        $file = Join-Path $script:ReportsDir ('caps-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.json')
        ($data | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $file -Encoding UTF8
        Ok ('Снимок сохранён: ' + $file)
    }
    return $data
}

function Get-SupportBundleDir {
    # Готовый ZIP кладём туда, где пользователь его точно заметит — на Рабочий стол.
    if ($env:OP16_SUPPORT_DIR) { return $env:OP16_SUPPORT_DIR }
    if ($env:OP16_REPORTS_DIR) { return $script:ReportsDir }
    $desktop = [Environment]::GetFolderPath('Desktop')
    if ($desktop -and (Test-Path -LiteralPath $desktop)) { return $desktop }
    return $script:ReportsDir
}

function New-SupportBundle {
    param([string]$Package)
    Ensure-Device
    $stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $stage = Join-Path $script:ReportsDir ('support-' + $stamp)
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Path $stage -Force | Out-Null

    $props = Get-SafeProps
    $profile = Get-DeviceProfile
    $caps = $null
    try { $caps = Get-CapabilityData } catch { $caps = $null }
    if ($caps) {
        Set-Content -LiteralPath (Join-Path $stage 'capabilities.txt') -Value (Format-CapabilityText $caps) -Encoding UTF8
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('Android CN-to-Global Toolkit ' + $script:Version + ' (Android-CN-To-Global-Toolkit)')
    [void]$sb.AppendLine('Дата: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    [void]$sb.AppendLine('Устройство (хеш): ' + $script:DeviceHash)
    [void]$sb.AppendLine('Профиль: ' + (Format-DeviceProfile $profile))
    [void]$sb.AppendLine('Поддержка: ' + $profile.LevelLabel + ' — ' + $profile.Detail)
    [void]$sb.AppendLine('Ядро: ' + (Invoke-Sh 'uname -r' -AllowFail).Trim())
    [void]$sb.AppendLine('ADB: ' + ((Invoke-Adb @('version')) -split "`r?`n")[0])
    [void]$sb.AppendLine('Windows: ' + [Environment]::OSVersion.VersionString)
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('=== Свойства телефона (без личных данных) ===')
    foreach ($k in $props.Keys) { [void]$sb.AppendLine('[' + $k + ']: [' + $props[$k] + ']') }
    Set-Content -LiteralPath (Join-Path $stage 'device.txt') -Value $sb.ToString() -Encoding UTF8

    $pk = New-Object System.Text.StringBuilder
    foreach ($flags in @('', '-s -u', '-d', '-3', '-f -u')) {
        [void]$pk.AppendLine('=== pm list packages ' + $flags + ' ===')
        $out = Invoke-Sh ('pm list packages ' + $flags + ' --user 0') -AllowFail
        [void]$pk.AppendLine($out)
        [void]$pk.AppendLine('')
    }
    Set-Content -LiteralPath (Join-Path $stage 'packages.txt') -Value $pk.ToString() -Encoding UTF8

    try {
        $rows = Invoke-Scan -Quiet
        $export = @($rows.Values | Select-Object Package, Name, System, Installed, Disabled, Preload, UserApp, Launchable, Keep, HardBlock, Optional, Tier, Recommend, Grant, Note)
        ($export | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath (Join-Path $stage 'scan.json') -Encoding UTF8
    } catch {
        Set-Content -LiteralPath (Join-Path $stage 'scan-error.txt') -Value $_.Exception.Message -Encoding UTF8
    }

    $verdict = Get-DiagnosticVerdict -Caps $caps
    Set-Content -LiteralPath (Join-Path $stage 'verdict.txt') -Value (Format-VerdictText $verdict) -Encoding UTF8

    $journal = New-Object System.Text.StringBuilder
    $entries = @()
    try { $entries = @(Get-JournalEntries) } catch { }
    foreach ($j in ($entries | Select-Object -Last 300)) { [void]$journal.AppendLine(($j | ConvertTo-Json -Compress)) }
    Set-Content -LiteralPath (Join-Path $stage 'journal.txt') -Value $journal.ToString() -Encoding UTF8

    $adbLog = Join-Path $script:LogsDir 'adb.jsonl'
    if (Test-Path -LiteralPath $adbLog) {
        $traceTail = @(Get-Content -LiteralPath $adbLog -Encoding UTF8 -Tail 120 -ErrorAction SilentlyContinue)
        if ($traceTail.Count -gt 0) {
            Set-Content -LiteralPath (Join-Path $stage 'adb-trace.jsonl') -Value $traceTail -Encoding UTF8
        }
    }
    $svcDump = New-Object System.Text.StringBuilder
    [void]$svcDump.AppendLine('=== dumpsys -l ===')
    [void]$svcDump.AppendLine((Invoke-Sh 'dumpsys -l 2>/dev/null || true' -AllowFail))
    [void]$svcDump.AppendLine('=== cmd role dump ===')
    [void]$svcDump.AppendLine((Invoke-Sh 'cmd role dump 2>/dev/null | head -n 80 || true' -AllowFail))
    Set-Content -LiteralPath (Join-Path $stage 'services.txt') -Value $svcDump.ToString() -Encoding UTF8

    if ($Package) {
        $dumpDir = Join-Path $stage 'screens'
        New-Item -ItemType Directory -Path $dumpDir -Force | Out-Null
        $note = New-Object System.Text.StringBuilder
        foreach ($attempt in @('notify', 'battery')) {
            try {
                if ($attempt -eq 'notify') {
                    Open-NotificationScreen -Package $Package
                } else {
                    Open-BatteryScreen -Package $Package
                }
                $tmp = '/data/local/tmp/op16-support-' + [guid]::NewGuid().ToString('N') + '.xml'
                Invoke-Sh ('uiautomator dump ' + $tmp) -AllowFail | Out-Null
                $xml = Invoke-Sh ('cat ' + $tmp) -AllowFail
                Invoke-Sh ('rm -f ' + $tmp) -AllowFail | Out-Null
                if ($xml) { Set-Content -LiteralPath (Join-Path $dumpDir ($attempt + '.xml')) -Value $xml -Encoding UTF8 }
                Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
            } catch {
                [void]$note.AppendLine($attempt + ': ' + $_.Exception.Message)
            }
        }
        if ($note.Length -gt 0) { Set-Content -LiteralPath (Join-Path $dumpDir 'errors.txt') -Value $note.ToString() -Encoding UTF8 }
    }

    $readme = @'
Это диагностический бандл Android CN-to-Global Toolkit.

Что внутри:
  device.txt    — модель, прошивка и свойства телефона без личных данных
  capabilities.txt — что реально доступно: root, менеджер, модули, Zygisk, SUSFS, ключи settings
  verdict.txt   — факты, гипотезы и рекомендации (без выдуманных выводов)
  packages.txt  — списки пакетов телефона
  scan.json     — как программа увидела каждый пакет
  journal.txt   — журнал действий программы на этом телефоне
  services.txt  — системные сервисы и роли устройства
  screens\      — разметка экранов уведомлений и батареи (если снимали)

Как использовать:
  1. Создайте issue на GitHub: https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues
  2. Опишите, что делали и что пошло не так.
  3. Прикрепите этот архив.

Личные данные (серийный номер, IMEI, аккаунты) в архив не попадают.
'@
    Set-Content -LiteralPath (Join-Path $stage 'README.txt') -Value $readme -Encoding UTF8

    $zipDir = Get-SupportBundleDir
    if (-not (Test-Path -LiteralPath $zipDir)) { New-Item -ItemType Directory -Path $zipDir -Force | Out-Null }
    $zip = Join-Path $zipDir ('support-' + $stamp + '.zip')
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal
    Remove-Item -LiteralPath $stage -Recurse -Force
    Ok ('Бандл собран: ' + $zip)
    Say '  Прикрепите его к issue на GitHub и опишите, что не работает.'
    return $zip
}

function Get-SupportUploadConfig {
    $path = Join-Path $script:DataDir 'support-upload.json'
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { return (Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}

function Send-SupportBundle {
    # Автоотправка работает только если пользователь сам задал endpoint
    # в data\support-upload.json: { "url": "https://...", "field": "file", "token": "..." }
    param([string]$Path, $Config)
    if (-not $Config -or -not $Config.url) { return $false }
    $url = [string]$Config.url
    if ($url -notmatch '^https?://') { throw 'URL загрузки должен начинаться с http(s)://' }
    $field = if ($Config.field) { [string]$Config.field } else { 'file' }
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        $curlArgs = @('-sS', '--max-time', '60', '-F', ($field + '=@' + $Path))
        if ($Config.token) { $curlArgs += @('-H', ('Authorization: Bearer ' + [string]$Config.token)) }
        $curlArgs += $url
        $out = & $curl.Source @curlArgs 2>&1
        if ($LASTEXITCODE -ne 0) { throw ('curl: ' + ($out -join ' ')) }
        return $true
    }
    Invoke-WebRequest -Uri $url -Method Post -InFile $Path -UseBasicParsing -TimeoutSec 60 -Headers @{ 'Content-Type' = 'application/zip' } | Out-Null
    return $true
}

function Invoke-QuickShare {
    <#
    .SYNOPSIS
        Одна кнопка: собрать обезличенный бандл, по возможности отправить,
        открыть issue с уже заполненным описанием и выделить файл.
    #>
    param([switch]$NoOpen)
    Ensure-Device
    $zip = New-SupportBundle
    if (-not $zip) { return }

    $uploaded = $false
    $cfg = Get-SupportUploadConfig
    if ($cfg -and $cfg.url) {
        try {
            $uploaded = Send-SupportBundle -Path $zip -Config $cfg
            if ($uploaded) { Ok 'Отчёт отправлен на сервер поддержки.' }
        } catch {
            Warn ('Автоотправка не удалась: ' + $_.Exception.Message)
        }
    }

    try { Set-Clipboard -Value $zip } catch { }
    $props = Get-PropMap
    $body = @(
        'Модель: ' + $props['ro.product.model'] + ' (' + $props['ro.product.device'] + ')',
        'Сборка: ' + $props['ro.build.display.id'],
        'Android: ' + $props['ro.build.version.release'] + ' SDK ' + $props['ro.build.version.sdk'],
        'Тулкит: ' + $script:Version,
        'Root: ' + $(if (Test-DeviceRoot) { 'есть' } else { 'нет' }),
        '',
        'Что случилось (опишите здесь):',
        '',
        '---',
        'Support ZIP: ' + (Split-Path $zip -Leaf),
        'Файл выделен в проводнике, путь скопирован в буфер — прикрепите его к issue.'
    ) -join "`r`n"
    $title = 'Support: ' + $props['ro.product.model'] + ' / ' + $props['ro.build.display.id']
    $issue = 'https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new?title=' + [uri]::EscapeDataString($title) + '&body=' + [uri]::EscapeDataString($body)

    if (-not $NoOpen) {
        try { Start-Process $issue } catch { Warn ('Откройте issue вручную: ' + $issue) }
        try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + $zip + '"') } catch { }
    }
    Say ('  Файл:   ' + $zip)
    Say ('  Issue:  ' + $issue)
    if (-not $uploaded) {
        Say '  Прикрепите ZIP к issue: файл уже выделен в проводнике, путь в буфере обмена.'
    }
}
