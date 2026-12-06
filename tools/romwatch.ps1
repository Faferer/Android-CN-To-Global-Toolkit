<#
  romwatch.ps1 - поиск кастомных прошивок (LineageOS, crDroid, Evolution X и др.)
  для подключённого устройства или указанной модели.

  .\tools\romwatch.ps1                                 проверить для подключённого телефона
  .\tools\romwatch.ps1 -Model "2211133G" -Device fuxi  проверить для конкретной модели
  .\tools\romwatch.ps1 -Register                       ежедневная проверка в 12:00
  .\tools\romwatch.ps1 -Unregister                     убрать задачу
  .\tools\romwatch.ps1 -List                           что уже найдено
#>

param(
    [switch]$Register,
    [switch]$Unregister,
    [switch]$Test,
    [switch]$List,
    [string]$Model = '',
    [string]$Device = '',
    [string]$Family = ''
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root      = Split-Path -Parent $PSScriptRoot
$LogsDir   = Join-Path $Root 'logs'
$StateFile = Join-Path $LogsDir 'romwatch-state.json'
$LogFile   = Join-Path $LogsDir 'romwatch.log'
$TaskName  = 'Android-CN-To-Global-Toolkit-ROM-Watch'
$Aumid     = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'

if (-not (Test-Path $LogsDir)) { New-Item -ItemType Directory -Path $LogsDir | Out-Null }

function Say  ($m) { Write-Host $m }
function Ok   ($m) { Write-Host "  [ok]   $m" -ForegroundColor Green }
function Info ($m) { Write-Host "  $m" }

function Show-Toast {
    param([string]$Title, [string]$Body)
    try {
        [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom, ContentType = WindowsRuntime]
        $t = [Security.SecurityElement]::Escape($Title)
        $b = [Security.SecurityElement]::Escape($Body)
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml("<toast><visual><binding template='ToastGeneric'><text>$t</text><text>$b</text></binding></visual></toast>")
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($Aumid).Show($toast)
        return $true
    } catch {
        return $false
    }
}

function Get-State {
    if (Test-Path $StateFile) {
        try { return (Get-Content -Raw -LiteralPath $StateFile | ConvertFrom-Json) } catch { }
    }
    return [pscustomobject]@{}
}

function Save-State ($state) {
    $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

function Add-Log ($line) {
    Add-Content -LiteralPath $LogFile -Value ("[" + (Get-Date -Format 'yyyy-MM-dd HH:mm') + "] " + $line) -Encoding UTF8
}

$Noise  = '(?i)case|glass|skin|wallpaper|theme|charger|cable|battery|holder|film|protector|magsafe|jailbreak|exploit|cve-|kernelsu|sukisu|finasu|bakasu|magisk|droidspaces'
$Romish = '(?i)\brom\b|lineage|crdroid|evolution|rising|derp|nameless|aosp|gsi|recovery|twrp|orangefox|ofox|device.?tree|vendor|kernel|hyperos|xiaomi\.eu'

$targetLabel = 'Android'
$terms = @()
if ($Model -or $Device) {
    $targetLabel = (@($Family, $Model, $Device) | Where-Object { $_ -and $_ -ne 'Другое' }) -join ' '
    $rawTerms = New-Object System.Collections.Generic.List[string]
    foreach ($t in @($Device, $Model)) {
        $clean = ([string]$t).Trim()
        if ($clean.Length -ge 3 -and -not $rawTerms.Contains($clean)) { $rawTerms.Add($clean) }
    }
    if ($rawTerms.Count -gt 0) { $terms = $rawTerms.ToArray() }
}

if (-not $Register -and -not $Unregister -and -not $Test -and -not $List -and $terms.Count -eq 0) {
    Say 'Модель/код устройства не переданы (подключите телефон и нажмите «Анализировать» или укажите -Model / -Device).'
    return
}

$termRx = if ($terms.Count -gt 0) {
    '(?i)' + (($terms | ForEach-Object { [regex]::Escape($_) -replace '\\ ', '[ _-]?' }) -join '|')
} else { '^$' }

$script:SourcesOk = 0
$script:SourcesFailed = 0
$script:PageHashes = @{}

function Get-GitHubItems {
    $out = @()
    $queries = New-Object System.Collections.Generic.List[string]
    foreach ($t in $terms) {
        $q = [uri]::EscapeDataString($t)
        $queries.Add($q + '+rom')
        $queries.Add($q + '+lineage')
        $queries.Add($q + '+crdroid')
    }
    $seenIds = @{}
    foreach ($q in ($queries | Select-Object -First 4)) {
        $url = "https://api.github.com/search/repositories?q=$q&sort=stars&order=desc&per_page=25"
        try {
            $r = Invoke-RestMethod -Uri $url -Headers @{ 'User-Agent' = 'op16-toolkit'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 25
            $script:SourcesOk++
        } catch {
            Info ("GitHub недоступен: " + $_.Exception.Message)
            $script:SourcesFailed++
            continue
        }
        foreach ($item in $r.items) {
            $text = "$($item.full_name) $($item.description)"
            if ($text -notmatch $termRx) { continue }
            if ($text -match $Noise) { continue }
            if ($text -notmatch $Romish) { continue }
            $id = 'gh:' + $item.full_name
            if ($seenIds.ContainsKey($id)) { continue }
            $seenIds[$id] = $true
            $out += [pscustomobject]@{
                id    = $id
                title = $item.full_name + ' (' + $item.stargazers_count + '★)'
                desc  = $item.description
                url   = $item.html_url
            }
        }
        Start-Sleep -Milliseconds 300
    }
    return $out
}

function Get-PageHit {
    param([string]$Name, [string]$Url)
    try {
        $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 25 -Headers @{ 'User-Agent' = 'Mozilla/5.0' }
        $script:SourcesOk++
    } catch {
        Info ("$Name недоступен: " + $_.Exception.Message)
        $script:SourcesFailed++
        return @()
    }
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$r.Content))
    } finally {
        $sha.Dispose()
    }
    $hash = ([BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant().Substring(0, 12)
    $script:PageHashes["page:$Name"] = $hash
    if ($r.Content -match $termRx) {
        return @([pscustomobject]@{
            id    = "page:${Name}:" + ($terms[0].ToLowerInvariant())
            title = "${Name}: устройство найдено в списке поддерживаемых ($targetLabel)"
            desc  = 'Официальная страница поддерживаемых устройств упоминает ' + ($terms -join ' / ')
            url   = $Url
        })
    }
    return @()
}

function Get-AllItems {
    $items = @()
    $items += Get-GitHubItems
    $items += Get-PageHit 'crDroid' 'https://crdroid.net/devices'
    $items += Get-PageHit 'LineageOS' 'https://wiki.lineageos.org/devices/'
    return $items
}

if ($Test) {
    $shown = Show-Toast 'ROM Watch: проверка' 'Уведомления romwatch работают.'
    if ($shown) { Say 'Тестовое уведомление отправлено.' } else { Say 'Тост не сработал, будет только запись в журнал.' }
    return
}

if ($List) {
    Say ("Устройство: $targetLabel")
    $state = Get-State
    $props = @($state.PSObject.Properties | Where-Object { $_.Name -notlike '*:hash' })
    if ($props.Count -eq 0) { Say 'Пока ничего не найдено (запустите «Проверить сейчас»).'; return }
    Say ('Найденные ранее записи (' + $props.Count + '):')
    foreach ($p in $props) { Info ("[" + $p.Value + "] " + $p.Name) }
    return
}

if ($Register) {
    $arg = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
    $action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
    $trigger = New-ScheduledTaskTrigger -Daily -At '12:00'
    $set     = New-ScheduledTaskSettingsSet -StartWhenAvailable -DontStopOnIdleEnd -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $set `
        -Description 'Ежедневная проверка кастомных прошивок' -Force | Out-Null
    Ok "Задача '$TaskName' создана: ежедневно в 12:00."
    Info ('Проверить: schtasks /query /tn "' + $TaskName + '"')
    return
}

if ($Unregister) {
    try { Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false } catch { Say 'Задача не найдена.'; return }
    Ok "Задача '$TaskName' удалена."
    return
}

Say ("Поиск кастомных прошивок для: $targetLabel (запросы: " + ($terms -join ', ') + ')')
$state = Get-State
$items = @(Get-AllItems)

if ($script:SourcesOk -eq 0) {
    Say 'Не удалось проверить ни один источник (GitHub / crDroid / LineageOS). Проверьте интернет.'
    return
}

$new = @()
foreach ($i in $items) {
    if (-not $state.PSObject.Properties[$i.id]) {
        $new += $i
        $state | Add-Member -NotePropertyName $i.id -NotePropertyValue (Get-Date -Format 'yyyy-MM-dd') -Force
    }
}
foreach ($kv in $script:PageHashes.GetEnumerator()) {
    $state | Add-Member -NotePropertyName ($kv.Key + ':hash') -NotePropertyValue $kv.Value -Force
}

Say ("Проверено источников: $($script:SourcesOk), найдено совпадений: $($items.Count), новых: $($new.Count)")
if ($items.Count -eq 0) {
    Info "Для $targetLabel ничего не найдено по коду ($($terms -join ', '))."
    Info "Попробуйте проверить вручную (нужно кодовое имя устройства, например fuxi для Xiaomi 13):"
    Info '  - https://wiki.lineageos.org/devices/'
    Info '  - https://crdroid.net/devices'
    Info '  - https://xdaforums.com/'
} else {
    foreach ($i in ($items | Select-Object -First 15)) {
        $tag = if ($new -contains $i) { '[NEW] ' } else { '' }
        Ok ($tag + $i.title + ' — ' + $i.url)
        if ($i.desc) { Info ('      ' + $i.desc) }
    }
    if ($new.Count -gt 0) {
        foreach ($i in $new) { Add-Log ($i.title + ' | ' + $i.url) }
        $titles = @($new | ForEach-Object { $_.title })
        $body = if ($titles.Count -eq 1) { $titles[0] } else { "$($titles.Count) новых: " + (($titles | Select-Object -First 3) -join '; ') }
        [void](Show-Toast "Прошивки: $targetLabel" $body)
    }
    Say ''
    Say '=== Маршрут установки найденной прошивки (Этап 1 -> Этап 2) ==='
    $codename = ([string]$Device).Trim()
    $famLow = ([string]$Family).ToLowerInvariant()
    if ($famLow -match 'vivo|iqoo|honor') {
        Info '  Этап 1 (Загрузчик): для этого бренда официальная разблокировка ЗАКРЫТА производителем — установка кастомов невозможна.'
    } elseif ($famLow -match 'xiaomi|redmi|poco') {
        Info '  Этап 1 (Разблокировка): привяжите Mi-аккаунт + HyperOS Bypass / MiUnlockTool -> https://github.com/MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass'
    } elseif ($famLow -match 'samsung') {
        Info '  Этап 1 (Разблокировка): ВНИМАНИЕ — Knox e-fuse 0x1 необратим; OEM Unlock -> Download Mode -> https://www.xdaforums.com/'
    } else {
        Info '  Этап 1 (Разблокировка): Deep Testing (CN) / OEM Unlock -> fastboot flashing unlock + проверка ARB -> https://oparb.pages.dev/'
    }
    $wikiInst = if ($codename) { 'https://wiki.lineageos.org/devices/' + $codename + '/install' } else { 'https://wiki.lineageos.org/devices/' }
    Info ('  Этап 2 (Прошивка ПОСЛЕ разблокировки): бэкап -> fastboot flash boot/recovery -> Format Data -> adb sideload rom.zip | ' + $wikiInst)
}
if ($script:SourcesFailed -gt 0) {
    Say ("Часть источников недоступна: " + $script:SourcesFailed)
}
Save-State $state
