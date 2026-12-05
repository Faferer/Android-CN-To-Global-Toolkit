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

function New-SupportBundle {
    param([string]$Package)
    Ensure-Device
    $stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $stage = Join-Path $script:ReportsDir ('support-' + $stamp)
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Path $stage -Force | Out-Null

    $props = Get-SafeProps
    $profile = Get-DeviceProfile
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

    $zip = Join-Path $script:ReportsDir ('support-' + $stamp + '.zip')
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal
    Remove-Item -LiteralPath $stage -Recurse -Force
    Ok ('Бандл собран: ' + $zip)
    Say '  Прикрепите его к issue на GitHub и опишите, что не работает.'
    return $zip
}
