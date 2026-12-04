# notify.ps1 - пофайловое включение уведомлений и каналов через штатные экраны ColorOS.

$script:ImportantPackages = @(
    'org.telegram.messenger', 'org.telegram.messenger.web', 'com.whatsapp', 'com.viber.voip',
    'com.google.android.gm', 'ru.mail.mailapp', 'ru.yandex.mail', 'com.microsoft.todos',
    'com.vk.im', 'com.yandex.yamb', 'com.google.android.apps.tachyon', 'ru.yandex.telemost',
    'com.google.android.keep', 'ru.rostel', 'ru.gosuslugi.goskey', 'ru.yandex.key',
    'com.idamob.tinkoff.android', 'ru.gazprombank.android.mobilebank.app', 'ru.ozon.fintech.finance',
    'com.google.android.apps.messaging', 'com.google.android.dialer'
)

$script:UiLexiconCache = $null

function Get-UiLexicon {
    param([string]$Key, [string[]]$Fallback = @())
    if ($null -eq $script:UiLexiconCache) {
        $script:UiLexiconCache = @{}
        $lexFile = Join-Path $script:Root 'ui-lexicon.json'
        if (Test-Path -LiteralPath $lexFile) {
            try {
                $j = Get-Content -LiteralPath $lexFile -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($p in $j.PSObject.Properties) {
                    if ($p.Name -eq 'version') { continue }
                    $script:UiLexiconCache[$p.Name] = @($p.Value | ForEach-Object { [string]$_ })
                }
            } catch { }
        }
    }
    if ($script:UiLexiconCache.ContainsKey($Key) -and $script:UiLexiconCache[$Key].Count -gt 0) {
        return $script:UiLexiconCache[$Key]
    }
    return $Fallback
}

function Get-UiXml {
    param([string[]]$Packages, [string]$DumpName = '')
    $tmp = '/data/local/tmp/op16-' + [guid]::NewGuid().ToString('N') + '.xml'
    try {
        $dump = Invoke-Sh ("uiautomator dump " + $tmp) -AllowFail
        if ($dump -match 'null root node|ERROR') {
            throw 'телефон не отдал разметку экрана (uiautomator)'
        }
        $text = Invoke-Sh ("cat " + $tmp) -AllowFail
        if (-not $text -or $text -notmatch '<hierarchy') {
            throw 'не удалось прочитать интерфейс (uiautomator)'
        }
        if ($env:OP16_SAVE_DUMPS -eq '1' -and $script:ReportsDir) {
            try {
                $dumpDir = Join-Path $script:ReportsDir 'dumps'
                if (-not (Test-Path -LiteralPath $dumpDir)) { New-Item -ItemType Directory -Path $dumpDir -Force | Out-Null }
                $fname = $(if ($DumpName) { ($DumpName -replace '[^A-Za-z0-9_.-]+', '_') } else { (Get-Date -Format 'yyyyMMdd-HHmmss-fff') }) + '.xml'
                [IO.File]::WriteAllText((Join-Path $dumpDir $fname), $text, (New-Object Text.UTF8Encoding($false)))
            } catch { }
        }
        try { [xml]$xml = $text } catch { throw 'UI-дамп не является корректным XML' }
    } finally {
        Invoke-Sh ("rm -f " + $tmp) -AllowFail | Out-Null
    }
    if ($Packages -and $Packages.Count -gt 0) {
        $found = $false
        foreach ($p in $Packages) {
            if ($xml.SelectSingleNode("//node[@package='$p']")) { $found = $true; break }
        }
        if (-not $found) { throw 'Телефон сменил экран. Разблокируйте его и повторите.' }
    }
    return $xml
}

function Grant-NotificationPermission {
    param([string]$Package)
    Invoke-Sh ('pm grant ' + $Package + ' android.permission.POST_NOTIFICATIONS') -AllowFail | Out-Null
}

function Revoke-NotificationPermission {
    param([string]$Package)
    Invoke-Sh ('pm revoke ' + $Package + ' android.permission.POST_NOTIFICATIONS') -AllowFail | Out-Null
}

function Get-NodeText {
    param($Node)
    if ($null -eq $Node) { return '' }
    $t = [string]$Node.GetAttribute('text')
    if (-not $t) { $t = [string]$Node.GetAttribute('content-desc') }
    return (($t -replace '\s+', ' ').Trim())
}

function Find-UiNode {
    param(
        $Xml,
        [string[]]$Labels,
        [switch]$Scroll,
        [string[]]$Packages
    )
    $norm = @($Labels | ForEach-Object { ($_ -replace '\s+', ' ').Trim().ToLowerInvariant() })
    $attempts = if ($Scroll) { 5 } else { 1 }
    for ($attempt = 0; $attempt -lt $attempts; $attempt++) {
        foreach ($n in $Xml.SelectNodes('//node')) {
            $text = (Get-NodeText $n).ToLowerInvariant()
            if ($text -and ($norm -contains $text)) { return $n }
        }
        if (-not $Scroll -or $attempt -ge ($attempts - 1)) { break }
        $root = $Xml.SelectSingleNode('//node')
        if (-not $root) { break }
        $b = [string]$root.GetAttribute('bounds')
        if ($b -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
            $x1 = [int]$Matches[1]; $y1 = [int]$Matches[2]
            $x2 = [int]$Matches[3]; $y2 = [int]$Matches[4]
            $cx = [int](($x1 + $x2) / 2)
            $sy = [int]($y1 + ($y2 - $y1) * 0.84)
            $ey = [int]($y1 + ($y2 - $y1) * 0.32)
            Invoke-Sh ("input swipe $cx $sy $cx $ey 380") | Out-Null
            Start-Sleep -Milliseconds 350
            $Xml = Get-UiXml -Packages $Packages
        }
    }
    return $null
}

function Tap-UiNode {
    param($Node)
    if ($null -eq $Node) { throw 'Элемент не найден в интерфейсе этой прошивки.' }
    $b = [string]$Node.GetAttribute('bounds')
    if ($b -notmatch '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') { throw 'Не удалось определить координаты элемента.' }
    $x1 = [int]$Matches[1]; $y1 = [int]$Matches[2]
    $x2 = [int]$Matches[3]; $y2 = [int]$Matches[4]
    $x = [int](($x1 + $x2) / 2)
    $y = [int](($y1 + $y2) / 2)
    Invoke-Sh ("input tap $x $y") | Out-Null
    Start-Sleep -Milliseconds 300
}

function Get-NodeSwitch {
    param($Node)
    $p = $Node
    for ($i = 0; $i -lt 6 -and $p; $i++) {
        $sw = $p.SelectNodes(".//node[@resource-id='android:id/switch_widget']")
        if ($sw.Count -eq 1) { return $sw[0] }
        if ($sw.Count -gt 1) { return $null }
        $p = $p.ParentNode
    }
    return $null
}

function Get-ScreenState {
    param($Xml)
    $state = @{}

    $lock = $Xml.SelectSingleNode("//node[contains(@resource-id,'cb_lock_screen_notification')]")
    if ($lock) { $state['lock'] = @{ Value = ([string]$lock.GetAttribute('checked') -eq 'true'); Node = $lock } }
    $banner = $Xml.SelectSingleNode("//node[contains(@resource-id,'cb_banner')]")
    if ($banner) { $state['banner'] = @{ Value = ([string]$banner.GetAttribute('checked') -eq 'true'); Node = $banner } }

    $labels = @{
        'allow'   = (Get-UiLexicon 'allow' @('Разрешить уведомления', 'Allow notifications', '允许通知'))
        'silent'  = (Get-UiLexicon 'silent' @('Установить беззвучный режим', 'Silent', '设为无声'))
        'sound'   = (Get-UiLexicon 'sound' @('Звонить', 'Sound', '响铃'))
        'vibrate' = (Get-UiLexicon 'vibrate' @('Вибрировать', 'Vibrate', '振动'))
    }
    foreach ($key in $labels.Keys) {
        $node = Find-UiNode -Xml $Xml -Labels $labels[$key]
        if (-not $node) { continue }
        $sw = Get-NodeSwitch -Node $node
        if ($sw) {
            $state[$key] = @{ Value = ([string]$sw.GetAttribute('checked') -eq 'true'); Node = $sw }
            continue
        }
        if ($key -eq 'sound') {
            $p = $node
            for ($i = 0; $i -lt 4 -and $p; $i++) {
                $assign = $p.SelectSingleNode(".//node[contains(@resource-id,'/assignment')]")
                if ($assign) {
                    $txt = (Get-NodeText $assign)
                    $isOn = ($txt -and $txt -notmatch '^(нет|без звука|беззвучный|none|silent|无)$')
                    $state['sound'] = @{ Value = $isOn; Node = $node }
                    break
                }
                $p = $p.ParentNode
            }
        }
    }
    return $state
}

function Open-NotificationScreen {
    param(
        [string]$Package,
        [string]$Channel
    )
    Invoke-Sh 'input keyevent 3' | Out-Null
    $action = if ($Channel) { 'android.settings.CHANNEL_NOTIFICATION_SETTINGS' } else { 'android.settings.APP_NOTIFICATION_SETTINGS' }
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', $action,
        '--es', 'android.provider.extra.APP_PACKAGE', $Package)
    if ($Channel) { $cmdArgs += @('--es', 'android.provider.extra.CHANNEL_ID', $Channel) }
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'ColorOS не открыла экран уведомлений.' }
    Start-Sleep -Milliseconds 500
}

function Set-NotificationScreen {
    param(
        [string]$Package,
        [string]$Channel,
        [switch]$Mute
    )
    try {
        Open-NotificationScreen -Package $Package -Channel $Channel
        for ($attempt = 0; $attempt -lt 10; $attempt++) {
            $xml = Get-UiXml -Packages @('com.oplus.notificationmanager', 'com.coloros.notificationmanager', 'com.miui.securitycenter', 'com.android.settings')
            $state = Get-ScreenState -Xml $xml
            $desired = if ($Mute) {
                [ordered]@{ allow = $false }
            } else {
                [ordered]@{ allow = $true; silent = $false; sound = $true; vibrate = $true; banner = $true; lock = $true }
            }
            $changed = $false
            foreach ($key in $desired.Keys) {
                if (-not $state.ContainsKey($key)) {
                    if ($key -eq 'allow') { throw 'На экране нет переключателя «Разрешить уведомления».' }
                    continue
                }
                if ($state[$key].Value -eq $desired[$key]) { continue }
                $node = $state[$key].Node
                if ($key -eq 'sound' -and ([string]$node.GetAttribute('resource-id')) -eq 'android:id/title') {
                    Tap-UiNode -Node $node
                    $sys = Find-UiNode -Xml (Get-UiXml -Packages @('com.android.settings')) -Labels (Get-UiLexicon 'system_default' @('Как в системе', 'System default', '跟随系统'))
                    if ($sys) {
                        Tap-UiNode -Node $sys
                        $changed = $true
                        break
                    }
                    Invoke-Sh 'input keyevent 4' -AllowFail | Out-Null
                    Start-Sleep -Milliseconds 250
                    continue
                }
                Tap-UiNode -Node $node
                $changed = $true
                break
            }
            if (-not $changed) { return }
            Start-Sleep -Milliseconds 250
        }
        throw 'Телефон не сохранил настройку уведомлений.'
    } finally {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
    }
}

function Enable-AppNotifications {
    param(
        [string]$Package,
        $Channels = $null
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Уведомления: ' + $Package) 'info'
    $before = $(if ((Get-NotificationPermissions)[$Package] -eq $true) { 'true' } else { 'false' })
    $uiOk = $true
    $uiErr = ''
    try { Set-NotificationScreen -Package $Package } catch { $uiOk = $false; $uiErr = $_.Exception.Message }
    $perm = Get-NotificationPermissions
    if ($perm[$Package] -ne $true) {
        Grant-NotificationPermission -Package $Package
        $perm = Get-NotificationPermissions
        if ($perm[$Package] -ne $true) { throw 'Android не подтвердил разрешение уведомлений.' }
    }

    if (-not $uiOk) {
        Warn ('  экран уведомлений не читается: ' + $uiErr)
        Warn '  разрешение выдано, но каналы настройте вручную: Настройки -> Приложения -> приложение -> Уведомления.'
    } else {
        if ($null -eq $Channels) { $Channels = Get-NotificationChannels }
        if ($null -eq $Channels) { throw 'Не удалось прочитать каналы уведомлений (dumpsys notification).' }
        $channels = $Channels[$Package]
        if ($channels -and $channels.Count -gt 0) {
            $i = 0
            foreach ($id in @($channels.Keys)) {
                $i++
                Write-Ui ("  канал $i из $($channels.Count): $id") 'info'
                Set-NotificationScreen -Package $Package -Channel $id
            }
            $after = Get-NotificationChannels
            if ($null -eq $after) { throw 'Не удалось перечитать каналы уведомлений.' }
            $bad = @()
            foreach ($id in @($channels.Keys)) {
                if (-not $after[$Package] -or -not $after[$Package][$id]) { $bad += $id }
            }
            if ($bad.Count -gt 0) {
                Warn ('  каналы не подтверждены (приложение само ограничивает их важность): ' + ($bad -join ', '))
            }
        } else {
            Write-Ui '  каналов пока нет — запустите приложение и повторите.' 'warn'
        }
    }
    Write-Journal 'notify' $Package 'Notify' 'ok' '' 'allow' $before 'true'
    Ok ('Уведомления включены: ' + $Package)
}

function Mute-AppNotifications {
    param([string]$Package)
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Выключаю уведомления: ' + $Package) 'info'
    $before = $(if ((Get-NotificationPermissions)[$Package] -eq $true) { 'true' } else { 'false' })
    $uiOk = $true
    $uiErr = ''
    try { Set-NotificationScreen -Package $Package -Mute } catch { $uiOk = $false; $uiErr = $_.Exception.Message }
    $perm = Get-NotificationPermissions
    if ($perm[$Package] -ne $false) {
        Revoke-NotificationPermission -Package $Package
        $perm = Get-NotificationPermissions
        if ($perm[$Package] -ne $false) { throw 'Android не подтвердил запрет уведомлений.' }
    }
    if (-not $uiOk) {
        Warn ('  экран уведомлений не читается: ' + $uiErr)
        Warn '  разрешение отозвано, каналы при необходимости выключите вручную.'
    }
    Write-Journal 'notify' $Package 'Notify' 'ok' '' 'allow' $before 'false'
    Ok ('Уведомления выключены: ' + $Package)
}

function Get-NotificationCandidates {
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $list = @($rows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) })
    $order = @{}
    for ($i = 0; $i -lt $script:ImportantPackages.Count; $i++) { $order[$script:ImportantPackages[$i]] = $i }
    return @($list | Sort-Object @{ Expression = { if ($order.ContainsKey($_.Package)) { $order[$_.Package] } else { 999 } } }, Name)
}
