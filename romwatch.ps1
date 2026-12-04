<#
  romwatch.ps1 - следит за появлением кастомных прошивок под OnePlus 16 (PYB110).

  .\romwatch.ps1            проверить сейчас
  .\romwatch.ps1 -Test      тестовое уведомление
  .\romwatch.ps1 -Register  ежедневная проверка в 12:00
  .\romwatch.ps1 -Unregister убрать задачу
  .\romwatch.ps1 -List      что уже найдено

  Состояние: logs\romwatch-state.json, журнал: logs\romwatch.log
#>

param(
    [switch]$Register,
    [switch]$Unregister,
    [switch]$Test,
    [switch]$List
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root      = $PSScriptRoot
$LogsDir   = Join-Path $Root 'logs'
$StateFile = Join-Path $LogsDir 'romwatch-state.json'
$LogFile   = Join-Path $LogsDir 'romwatch.log'
$TaskName  = 'OnePlus16-Toolkit-ROM-Watch'
$Aumid     = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'

if (-not (Test-Path $LogsDir)) { New-Item -ItemType Directory -Path $LogsDir | Out-Null }

function Say  ($m) { Write-Host $m }
function Ok   ($m) { Write-Host "  [new]  $m" -ForegroundColor Green }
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
$Romish = '(?i)\brom\b|lineage|crdroid|evolution|rising|derp|nameless|aosp|gsi|recovery|twrp|orangefox|ofox|device.?tree|vendor|kernel'

$script:SourcesOk = 0
$script:SourcesFailed = 0
$script:PageHashes = @{}

function Get-GitHubItems {
    $out = @()
    $queries = @('PYB110', 'oneplus+16+rom', 'oneplus16+kernel')
    foreach ($q in $queries) {
        $url = "https://api.github.com/search/repositories?q=$q&sort=updated&order=desc&per_page=40"
        try {
            $r = Invoke-RestMethod -Uri $url -Headers @{ 'User-Agent' = 'op16-toolkit'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 30
            $script:SourcesOk++
        } catch {
            Info ("GitHub недоступен: " + $_.Exception.Message)
            $script:SourcesFailed++
            continue
        }
        foreach ($item in $r.items) {
            $text = "$($item.full_name) $($item.description)"
            if ($text -notmatch '(?i)pyb110|oneplus[ _-]?16') { continue }
            if ($text -match $Noise) { continue }
            if ($text -notmatch $Romish) { continue }
            $out += [pscustomobject]@{
                id    = 'gh:' + $item.full_name
                title = $item.full_name
                desc  = $item.description
                url   = $item.html_url
            }
        }
        Start-Sleep -Milliseconds 400
    }
    return $out
}

function Get-PageHit {
    param([string]$Name, [string]$Url)
    try {
        $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 30 -Headers @{ 'User-Agent' = 'Mozilla/5.0' }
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
    if ($r.Content -match '(?i)pyb110|oneplus\s*16') {
        return @([pscustomobject]@{
            id    = "page:$Name"
            title = "${Name}: страница устройств упоминает OnePlus 16"
            desc  = 'Страница поддерживаемых устройств содержит OnePlus 16'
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
    $shown = Show-Toast 'OnePlus 16: проверка' 'Уведомления romwatch работают.'
    if ($shown) { Say 'Тестовое уведомление отправлено.' } else { Say 'Тост не сработал, будет только запись в журнал.' }
    return
}

if ($List) {
    $state = Get-State
    $props = @($state.PSObject.Properties)
    if ($props.Count -eq 0) { Say 'Пока ничего не найдено.'; return }
    foreach ($p in $props) { Say ("  " + $p.Value + "  " + $p.Name) }
    return
}

if ($Register) {
    $arg = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
    $action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
    $trigger = New-ScheduledTaskTrigger -Daily -At '12:00'
    $set     = New-ScheduledTaskSettingsSet -StartWhenAvailable -DontStopOnIdleEnd -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $set `
        -Description 'Проверка появления кастомных прошивок для OnePlus 16 (PYB110)' -Force | Out-Null
    Say "Задача '$TaskName' создана: ежедневно в 12:00."
    Say ('Проверить: schtasks /query /tn "' + $TaskName + '"')
    return
}

if ($Unregister) {
    try { Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false } catch { Say 'Задача не найдена.' }
    Say "Задача '$TaskName' удалена."
    return
}

$state = Get-State
$items = Get-AllItems

if ($script:SourcesOk -eq 0) {
    Say 'Не удалось проверить ни один источник. Состояние не менялось.'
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

if (-not $new) {
    Say ("Проверено " + (Get-Date -Format 'dd.MM.yyyy HH:mm') + ": нового нет.")
} else {
    Say ("Новое (" + $new.Count + "):")
    foreach ($i in $new) {
        Ok $i.title
        if ($i.desc) { Info $i.desc }
        Info $i.url
        Add-Log ($i.title + " | " + $i.url)
    }
    $titles = @($new | ForEach-Object { $_.title })
    $body = if ($titles.Count -eq 1) { $titles[0] } else { "$($titles.Count) новых: " + (($titles | Select-Object -First 3) -join '; ') }
    [void](Show-Toast 'OnePlus 16: прошивки' $body)
}
if ($script:SourcesFailed -gt 0) {
    Say ("Часть источников недоступна: " + $script:SourcesFailed + ". Проверьте интернет.")
}
Save-State $state
