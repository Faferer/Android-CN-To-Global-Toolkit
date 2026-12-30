# notify.ps1 - пошаговое включение уведомлений и каналов через штатные экраны прошивки (ColorOS, HyperOS, OriginOS, AOSP).

$script:NotificationUiPackages = @(
    'com.oplus.notificationmanager',
    'com.coloros.notificationmanager',
    'com.miui.securitycenter',
    'com.android.settings',
    'com.vivo.systemuiplugin',
    'com.vivo.permissionmanager',
    'com.iqoo.secure',
    'com.vivo.notification'
)
$script:LastNotifyUiPackage = ''

$script:ImportantPackagesFallback = @(
    'org.telegram.messenger', 'org.telegram.messenger.web', 'com.whatsapp', 'com.viber.voip',
    'com.google.android.gm', 'ru.mail.mailapp', 'ru.yandex.mail', 'com.microsoft.todos',
    'com.vk.im', 'com.yandex.yamb', 'com.google.android.apps.tachyon', 'ru.yandex.telemost',
    'com.google.android.keep', 'ru.rostel', 'ru.gosuslugi.goskey', 'ru.yandex.key',
    'com.idamob.tinkoff.android', 'ru.gazprombank.android.mobilebank.app', 'ru.ozon.fintech.finance',
    'com.google.android.apps.messaging', 'com.google.android.dialer'
)
$script:ImportantPackages = @()
if (Get-Command -Name 'Get-ImportantPackagesFromPresets' -ErrorAction SilentlyContinue) {
    try { $script:ImportantPackages = @(Get-ImportantPackagesFromPresets) } catch { $script:ImportantPackages = @() }
}
if (-not $script:ImportantPackages -or $script:ImportantPackages.Count -eq 0) {
    $script:ImportantPackages = $script:ImportantPackagesFallback
}

$script:UiLexiconCache = $null

function Get-UiLexicon {
    param([string]$Key, [string[]]$Fallback = @())
    if ($null -eq $script:UiLexiconCache) {
        $script:UiLexiconCache = @{}
        $lexFile = Get-ConfigFile 'ui-lexicon.json'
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
    param(
        [string[]]$Packages,
        [string]$DumpName = '',
        [int]$Retries = 3,
        [int]$RetryDelayMs = 400
    )
    $attempts = [Math]::Max(1, $Retries)
    $lastErr = ''
    for ($try = 0; $try -lt $attempts; $try++) {
        $tmp = '/data/local/tmp/op16-' + [guid]::NewGuid().ToString('N') + '.xml'
        $xml = $null
        $cmd = "out=`$(uiautomator dump $tmp 2>&1); if [ -s $tmp ]; then cat $tmp; else printf '%s\n' `"`$out`"; fi; rm -f $tmp"
        $text = Invoke-Sh $cmd -AllowFail
        if (-not $text -or $text -match 'null root node|ERROR') {
            $lastErr = 'телефон не отдал разметку экрана (uiautomator)'
            if ($try -lt ($attempts - 1)) { Start-Sleep -Milliseconds $RetryDelayMs; continue }
            throw $lastErr
        }
        if ($text -notmatch '<hierarchy') {
            $lastErr = 'не удалось прочитать интерфейс (uiautomator)'
            if ($try -lt ($attempts - 1)) { Start-Sleep -Milliseconds $RetryDelayMs; continue }
            throw $lastErr
        }
        if ($env:OP16_SAVE_DUMPS -eq '1' -and $script:ReportsDir) {
            try {
                $dumpDir = Join-Path $script:ReportsDir 'dumps'
                if (-not (Test-Path -LiteralPath $dumpDir)) { New-Item -ItemType Directory -Path $dumpDir -Force | Out-Null }
                $fname = $(if ($DumpName) { ($DumpName -replace '[^A-Za-z0-9_.-]+', '_') } else { (Get-Date -Format 'yyyyMMdd-HHmmss-fff') }) + '.xml'
                [IO.File]::WriteAllText((Join-Path $dumpDir $fname), $text, (New-Object Text.UTF8Encoding($false)))
            } catch { }
        }
        try { [xml]$xml = $text } catch {
            $lastErr = 'UI-дамп не является корректным XML'
            if ($try -lt ($attempts - 1)) { Start-Sleep -Milliseconds $RetryDelayMs; continue }
            throw $lastErr
        }

        if ($Packages -and $Packages.Count -gt 0) {
            $found = $false
            foreach ($p in $Packages) {
                if ($xml.SelectSingleNode("//node[@package='$p']")) { $found = $true; break }
            }
            if (-not $found) {
                $actual = @($xml.SelectNodes('//node[@package]') | ForEach-Object { [string]$_.GetAttribute('package') } | Where-Object { $_ } | Sort-Object -Unique)
                $actualNote = if ($actual.Count -gt 0) { ' (открыто: ' + ($actual -join ', ') + ')' } else { '' }
                $lastErr = 'Телефон сменил экран' + $actualNote + '. Разблокируйте его и повторите.'
                if ($try -lt ($attempts - 1)) { Start-Sleep -Milliseconds $RetryDelayMs; continue }
                throw $lastErr
            }
        }
        return $xml
    }
    throw $(if ($lastErr) { $lastErr } else { 'не удалось прочитать интерфейс (uiautomator)' })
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
        $allNodes = $Xml.SelectNodes('//node')
        # Сначала ищем по явному text (чтобы не цеплять внешний контейнер-обёртку с content-desc на OriginOS).
        foreach ($n in $allNodes) {
            $text = (([string]$n.GetAttribute('text')) -replace '\s+', ' ').Trim().ToLowerInvariant()
            if ($text -and ($norm -contains $text)) { return $n }
        }
        foreach ($n in $allNodes) {
            $desc = (([string]$n.GetAttribute('content-desc')) -replace '\s+', ' ').Trim().ToLowerInvariant()
            if ($desc -and ($norm -contains $desc)) { return $n }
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
    Start-Sleep -Milliseconds 160
}

function Tap-UiNodesBatch {
    param([object[]]$Nodes)
    $cmds = New-Object System.Collections.Generic.List[string]
    foreach ($Node in @($Nodes)) {
        if ($null -eq $Node) { continue }
        $b = [string]$Node.GetAttribute('bounds')
        if ($b -notmatch '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') { continue }
        $x = [int](([int]$Matches[1] + [int]$Matches[3]) / 2)
        $y = [int](([int]$Matches[2] + [int]$Matches[4]) / 2)
        $cmds.Add("input tap $x $y")
    }
    if ($cmds.Count -eq 0) { return }
    Invoke-Sh ($cmds -join '; sleep 0.12; ') | Out-Null
    Start-Sleep -Milliseconds 160
}

function Get-NodeSwitch {
    param($Node)
    if ($null -eq $Node) { return $null }
    if ([string]$Node.GetAttribute('checkable') -eq 'true') { return $Node }
    $p = $Node
    for ($i = 0; $i -lt 6 -and $p; $i++) {
        $sw = $p.SelectNodes(".//node[@resource-id='android:id/switch_widget']")
        if ($sw.Count -eq 1) { return $sw[0] }
        if ($sw.Count -gt 1) { return $null }
        $vivoSw = $p.SelectNodes(".//node[contains(@resource-id,'switch_btn')]//node[@checkable='true']")
        if ($vivoSw.Count -eq 1) { return $vivoSw[0] }
        if ($vivoSw.Count -gt 1) { return $null }
        $leafSw = $p.SelectNodes(".//node[@checkable='true' and not(.//node)]")
        if ($leafSw.Count -eq 1 -and -not [object]::ReferenceEquals($leafSw[0], $Node)) { return $leafSw[0] }
        if ($leafSw.Count -gt 1) { return $null }
        $p = $p.ParentNode
    }
    return $null
}

function Get-ScreenState {
    param($Xml)
    $state = @{}

    $lock = $Xml.SelectSingleNode("//node[not(@checkable='false') and (contains(@resource-id,':id/cb_lock_screen_notification') or contains(@resource-id,':id/chk_keyguard_notification'))]")
    if ($lock) { $state['lock'] = @{ Value = ([string]$lock.GetAttribute('checked') -eq 'true'); Node = $lock } }
    $banner = $Xml.SelectSingleNode("//node[not(@checkable='false') and (contains(@resource-id,':id/cb_banner') or contains(@resource-id,':id/chk_top_preview'))]")
    if ($banner) { $state['banner'] = @{ Value = ([string]$banner.GetAttribute('checked') -eq 'true'); Node = $banner } }
    $aod = $Xml.SelectSingleNode("//node[not(@checkable='false') and contains(@resource-id,':id/chk_nightPearl_notification')]")
    if ($aod) { $state['aod'] = @{ Value = ([string]$aod.GetAttribute('checked') -eq 'true'); Node = $aod } }

    $labels = @{
        'allow'        = (Get-UiLexicon 'allow' @('Разрешить уведомления', 'Allow notifications', '允许通知'))
        'silent'       = (Get-UiLexicon 'silent' @('Установить беззвучный режим', 'Беззвучное уведомление', 'Silent', 'Silent notifications', '设为无声', '静默通知'))
        'smart_silent' = (Get-UiLexicon 'smart_silent' @('Умная тишина', 'Smart mute', 'Smart silent', '智能静音'))
        'sound'        = (Get-UiLexicon 'sound' @('Звонить', 'Звук', 'Звук уведомлений', 'Sound', '响铃', '声音'))
        'vibrate'      = (Get-UiLexicon 'vibrate' @('Вибрировать', 'Вибрация', 'Vibrate', '振动', '震动'))
        'lock'         = (Get-UiLexicon 'lock' @('Уведомления на экране блокировки', 'Экран блокировки', 'Lock screen notifications', 'Lock screen', '锁屏通知'))
        'banner'       = (Get-UiLexicon 'banner' @('Всплывающие уведомления', 'Вспл. увед.', 'Плавающие уведомления', 'Баннеры', 'Floating notifications', 'Banners', '悬浮通知', '横幅通知'))
        'aod'          = (Get-UiLexicon 'aod' @('Уведомления AOD', 'AOD notifications', '息屏通知'))
    }
    foreach ($key in $labels.Keys) {
        if ($state.ContainsKey($key)) { continue }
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
                $titles = $p.SelectNodes(".//node[@resource-id='android:id/title']")
                if ($titles.Count -gt 1) { break }
                $assigns = $p.SelectNodes(".//node[contains(@resource-id,'/assignment')]")
                if ($assigns.Count -eq 1) {
                    $txt = (Get-NodeText $assigns[0])
                    $isOn = ($txt -and $txt -notmatch '^(нет|без звука|беззвучный|none|silent|无)$')
                    $state['sound'] = @{ Value = $isOn; Node = $node }
                    break
                }
                if ($assigns.Count -gt 1) { break }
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
    $action = if ($Channel) { 'android.settings.CHANNEL_NOTIFICATION_SETTINGS' } else { 'android.settings.APP_NOTIFICATION_SETTINGS' }
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', $action,
        '--es', 'android.provider.extra.APP_PACKAGE', $Package)
    if ($Channel) { $cmdArgs += @('--es', 'android.provider.extra.CHANNEL_ID', $Channel) }
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'Телефон не открыл экран уведомлений.' }
    Start-Sleep -Milliseconds 220
}

function Set-NotificationScreen {
    param(
        [string]$Package,
        [string]$Channel,
        [switch]$Mute,
        [switch]$NoHome,
        [switch]$FastLeaf
    )
    $script:LastNotifyUiPackage = ''
    $script:LastNotifyLocked = $false
    $soundFallbackFailed = $false
    $tapCounts = @{}
    $skippedKeys = @{}
    try {
        Open-NotificationScreen -Package $Package -Channel $Channel
        for ($attempt = 0; $attempt -lt 10; $attempt++) {
            try {
                $xml = Get-UiXml -Packages $script:NotificationUiPackages -Retries 3 -RetryDelayMs 400
            } catch {
                if ($attempt -eq 0) {
                    Open-NotificationScreen -Package $Package -Channel $Channel
                    $xml = Get-UiXml -Packages $script:NotificationUiPackages -Retries 3 -RetryDelayMs 450
                } else {
                    throw
                }
            }
            if (-not $script:LastNotifyUiPackage) {
                foreach ($pkgCand in $script:NotificationUiPackages) {
                    if ($xml.SelectSingleNode("//node[@package='$pkgCand']")) { $script:LastNotifyUiPackage = $pkgCand; break }
                }
            }
            $state = Get-ScreenState -Xml $xml
            $desired = if ($Mute) {
                [ordered]@{ allow = $false }
            } else {
                [ordered]@{ allow = $true; silent = $false; smart_silent = $false; aod = $true; sound = $true; vibrate = $true; banner = $true; lock = $true }
            }
            $changed = $false
            $layoutChanged = $false
            $leafBatch = New-Object System.Collections.Generic.List[object]
            foreach ($key in $desired.Keys) {
                if ($skippedKeys.ContainsKey($key)) { continue }
                if (-not $state.ContainsKey($key)) {
                    if ($key -eq 'allow') { throw 'На экране нет переключателя «Разрешить уведомления».' }
                    continue
                }
                if ($state[$key].Value -eq $desired[$key]) { continue }
                if ($key -eq 'sound' -and $soundFallbackFailed) { continue }
                $prevTaps = if ($tapCounts.ContainsKey($key)) { [int]$tapCounts[$key] } else { 0 }
                if ($prevTaps -ge 2) {
                    if ($key -eq 'allow') { throw 'Телефон не сохранил переключатель «Разрешить уведомления».' }
                    $skippedKeys[$key] = $true
                    Warn ("  не удалось переключить '$key' (заблокировано прошивкой или каналом)")
                    continue
                }
                $node = $state[$key].Node
                if ([string]$node.GetAttribute('enabled') -eq 'false') {
                    if ($key -eq 'allow') {
                        $script:LastNotifyLocked = $true
                        Write-Ui '  уведомления недоступны для этого приложения (переключатель заблокирован системой).' 'info'
                        return
                    }
                    continue
                }
                if ($key -eq 'sound' -and ([string]$node.GetAttribute('resource-id')) -eq 'android:id/title') {
                    $tapCounts[$key] = $prevTaps + 1
                    Tap-UiNode -Node $node
                    $sys = $null
                    try {
                        $pickerXml = Get-UiXml -Retries 2 -RetryDelayMs 300
                        $sys = Find-UiNode -Xml $pickerXml -Labels (Get-UiLexicon 'system_default' @('Как в системе', 'Приложение по умолчанию', 'По умолчанию', 'System default', 'App default', 'Default', '跟随系统'))
                    } catch {
                        $sys = $null
                    }
                    if ($sys) {
                        Tap-UiNode -Node $sys
                        Start-Sleep -Milliseconds 200
                        try {
                            $afterPick = Get-UiXml -Retries 1
                            $stillInNotify = $false
                            foreach ($pkgCand in $script:NotificationUiPackages) {
                                if ($afterPick.SelectSingleNode("//node[@package='$pkgCand']")) { $stillInNotify = $true; break }
                            }
                            if (-not $stillInNotify) {
                                Invoke-Sh 'input keyevent 4' -AllowFail | Out-Null
                                Start-Sleep -Milliseconds 200
                            }
                        } catch { }
                        $changed = $true
                        $layoutChanged = $true
                        break
                    }
                    Invoke-Sh 'input keyevent 4' -AllowFail | Out-Null
                    Start-Sleep -Milliseconds 200
                    $soundFallbackFailed = $true
                    $skippedKeys['sound'] = $true
                    $changed = $true
                    $layoutChanged = $true
                    break
                }
                if ($key -in @('allow', 'silent', 'smart_silent')) {
                    $tapCounts[$key] = $prevTaps + 1
                    Tap-UiNode -Node $node
                    $changed = $true
                    $layoutChanged = $true
                    break
                }
                $tapCounts[$key] = $prevTaps + 1
                $leafBatch.Add($node)
                $changed = $true
            }
            if (-not $layoutChanged -and $leafBatch.Count -gt 0) {
                if ($leafBatch.Count -eq 1) { Tap-UiNode -Node $leafBatch[0] }
                else { Tap-UiNodesBatch -Nodes $leafBatch.ToArray() }
                if ($FastLeaf) {
                    Start-Sleep -Milliseconds 150
                    return
                }
            }
            if (-not $changed) { return }
        }
        throw 'Телефон не сохранил настройку уведомлений.'
    } finally {
        if (-not $NoHome) {
            Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
            Start-Sleep -Milliseconds 350
        }
    }
}

function Get-PostNotificationOpMode {
    param([string]$Package)
    if (Get-Command -Name 'Get-AppOpsMode' -ErrorAction SilentlyContinue) {
        return (Get-AppOpsMode -Package $Package -Op 'POST_NOTIFICATION')
    }
    $out = (Invoke-Sh ('cmd appops get ' + $Package + ' POST_NOTIFICATION') -AllowFail).Trim()
    if ($out -match 'POST_NOTIFICATION:\s*([A-Za-z_]+)(?:;|\s|$)') { return $Matches[1].ToLowerInvariant() }
    if ($out -match 'Default mode:\s*([A-Za-z_]+)(?:;|\s|$)') { return $Matches[1].ToLowerInvariant() }
    return ''
}

function Get-SinglePackageNotificationPerm {
    param([string]$Package)
    $out = Invoke-Sh ("dumpsys package $Package") -AllowFail
    $owner = $false
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^\s*User (\d+):') {
            $owner = ($Matches[1] -eq '0')
            continue
        }
        if ($owner -and $line -match '^\s*android\.permission\.POST_NOTIFICATIONS: granted=(true|false)') {
            return ($Matches[1] -eq 'true')
        }
    }
    return $null
}

function Enable-AppNotifications {
    param(
        [string]$Package,
        $Channels = $null,
        $Bundle = $null,
        $PermMap = $null,
        [switch]$NoHome
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Уведомления: ' + $Package) 'info'
    $permBefore = if ($null -ne $PermMap) { $PermMap } else { Get-NotificationPermissions }
    $hasRuntimePerm = $permBefore.ContainsKey($Package)
    $before = if ($hasRuntimePerm) {
        $(if ($permBefore[$Package] -eq $true) { 'true' } else { 'false' })
    } else {
        $opBefore = Get-PostNotificationOpMode -Package $Package
        $(if ($opBefore -eq 'ignore' -or $opBefore -eq 'deny') { 'false' } else { 'true' })
    }

    # Pre-grant BEFORE opening UI so 'Разрешить уведомления' starts ON (saves a full UI dump + tap).
    if ($before -eq 'false') {
        $preCmd = if ($hasRuntimePerm) {
            "pm grant $Package android.permission.POST_NOTIFICATIONS 2>/dev/null; cmd appops set $Package POST_NOTIFICATION allow 2>/dev/null"
        } else {
            "cmd appops set $Package POST_NOTIFICATION allow 2>/dev/null"
        }
        Invoke-Sh $preCmd -AllowFail | Out-Null
    }

    $uiOk = $true
    $uiErr = ''
    try { Set-NotificationScreen -Package $Package -NoHome -FastLeaf } catch { $uiOk = $false; $uiErr = $_.Exception.Message }

    if ($uiOk -and $script:LastNotifyLocked) {
        if (-not $NoHome) {
            Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
            Start-Sleep -Milliseconds 200
        }
        Write-Journal 'notify' $Package 'Notify' 'skipped' 'system-locked' 'allow' $before $before
        Warn ('Уведомления заблокированы системой: ' + $Package)
        return
    }

    if ($hasRuntimePerm) {
        $grantedNow = if ($before -eq 'true') { $true } else { Get-SinglePackageNotificationPerm -Package $Package }
        if ($grantedNow -ne $true) {
            Grant-NotificationPermission -Package $Package
            $grantedNow = Get-SinglePackageNotificationPerm -Package $Package
            if ($grantedNow -ne $true) { throw 'Android не подтвердил разрешение уведомлений.' }
        }
        if ((Get-PostNotificationOpMode -Package $Package) -eq 'ignore') {
            Invoke-Sh ('cmd appops set ' + $Package + ' POST_NOTIFICATION allow') -AllowFail | Out-Null
        }
    } else {
        $opNow = Get-PostNotificationOpMode -Package $Package
        if ($opNow -eq 'ignore' -or $opNow -eq 'deny') {
            Invoke-Sh ('cmd appops set ' + $Package + ' POST_NOTIFICATION allow') -AllowFail | Out-Null
            $opNow = Get-PostNotificationOpMode -Package $Package
            if ($opNow -eq 'ignore' -or $opNow -eq 'deny') { throw 'Android не подтвердил разрешение уведомлений (appops).' }
        }
    }

    if (-not $uiOk) {
        Warn ('  экран уведомлений не читается: ' + $uiErr)
        Warn '  разрешение выдано, но каналы настройте вручную: Настройки -> Приложения -> приложение -> Уведомления.'
    } else {
        if ($null -eq $Bundle -and $null -eq $Channels) {
            $Bundle = Get-NotificationStateBundle
        }
        if ($null -eq $Channels -and $null -ne $Bundle) { $Channels = $Bundle.Channels }
        $channelDetails = if ($null -ne $Bundle -and $Bundle.PSObject.Properties['ChannelDetails']) { $Bundle.ChannelDetails } else { $null }
        if ($null -eq $Channels) { throw 'Не удалось прочитать каналы уведомлений (dumpsys notification).' }
        $pkgChannels = $Channels[$Package]
        $pkgDetails = if ($channelDetails -and $channelDetails.ContainsKey($Package)) { $channelDetails[$Package] } else { $null }
        if ($pkgChannels -and $pkgChannels.Count -gt 0) {
            if ($script:LastNotifyUiPackage -eq 'com.vivo.systemuiplugin') {
                Write-Ui ("  каналов: $($pkgChannels.Count) (OriginOS применяет параметры на общем экране уведомлений приложения)") 'info'
            } else {
                $touched = New-Object System.Collections.Generic.List[string]
                $skippedLocked = 0
                $skippedReady = 0
                $i = 0
                foreach ($id in @($pkgChannels.Keys)) {
                    $i++
                    $det = if ($pkgDetails -and $pkgDetails.ContainsKey($id)) { $pkgDetails[$id] } else { $null }
                    if ($det -and $det.Locked) {
                        $skippedLocked++
                        continue
                    }
                    if ($det -and $det.Importance -ge 4 -and $det.ShowBanner -and $det.Sound -and $det.Vibration -and -not $det.LockHidden) {
                        $skippedReady++
                        continue
                    }
                    Write-Ui ("  канал $i из $($pkgChannels.Count): $id") 'info'
                    $touched.Add($id)
                    try {
                        Set-NotificationScreen -Package $Package -Channel $id -NoHome -FastLeaf
                    } catch {
                        if ($_.Exception.Message -match '(?i)device\s+.*not found|offline|closed|cannot connect|no devices') {
                            throw
                        }
                        Warn ("  канал $id не настроен: " + $_.Exception.Message)
                    }
                }
                if ($skippedLocked -gt 0 -or $skippedReady -gt 0) {
                    Write-Ui ("  пропущено каналов: заблокировано системой = $skippedLocked, уже настроено = $skippedReady") 'info'
                }
                if ($touched.Count -gt 0) {
                    $afterBundle = Get-NotificationStateBundle
                    if ($null -eq $afterBundle) { throw 'Не удалось перечитать каналы уведомлений.' }
                    $afterDetMap = if ($afterBundle.ChannelDetails -and $afterBundle.ChannelDetails.ContainsKey($Package)) { $afterBundle.ChannelDetails[$Package] } else { $null }
                    $retryIds = New-Object System.Collections.Generic.List[string]
                    foreach ($id in $touched) {
                        $ad = if ($afterDetMap -and $afterDetMap.ContainsKey($id)) { $afterDetMap[$id] } else { $null }
                        if (-not $ad -or $ad.Importance -lt 3 -or ($ad.HasShowBanner -and -not $ad.ShowBanner)) {
                            $retryIds.Add($id)
                        }
                    }
                    if ($retryIds.Count -gt 0) {
                        foreach ($id in $retryIds) {
                            Write-Ui ("  повтор канала: $id") 'info'
                            try {
                                Set-NotificationScreen -Package $Package -Channel $id -NoHome
                            } catch {
                                if ($_.Exception.Message -match '(?i)device\s+.*not found|offline|closed|cannot connect|no devices') {
                                    throw
                                }
                                Warn ("  канал $id не настроен: " + $_.Exception.Message)
                            }
                        }
                        $afterBundle = Get-NotificationStateBundle
                    }
                    $after = if ($afterBundle) { $afterBundle.Channels } else { $null }
                    $bad = @()
                    foreach ($id in @($pkgChannels.Keys)) {
                        $origDet = if ($pkgDetails -and $pkgDetails.ContainsKey($id)) { $pkgDetails[$id] } else { $null }
                        if ($origDet -and $origDet.Locked) { continue }
                        if (-not $after -or -not $after[$Package] -or -not $after[$Package][$id]) { $bad += $id }
                    }
                    if ($bad.Count -gt 0) {
                        Warn ('  каналы не подтверждены (приложение само ограничивает их важность): ' + ($bad -join ', '))
                    }
                }
            }
        } else {
            Write-Ui '  каналов пока нет — запустите приложение и повторите.' 'warn'
        }
    }
    if (-not $NoHome) {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
        Start-Sleep -Milliseconds 200
    }
    Write-Journal 'notify' $Package 'Notify' 'ok' '' 'allow' $before 'true'
    Ok ('Уведомления включены: ' + $Package)
}

function Mute-AppNotifications {
    param(
        [string]$Package,
        $PermMap = $null,
        [switch]$NoHome
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Выключаю уведомления: ' + $Package) 'info'
    $permBefore = if ($null -ne $PermMap) { $PermMap } else { Get-NotificationPermissions }
    $hasRuntimePerm = $permBefore.ContainsKey($Package)
    $before = if ($hasRuntimePerm) {
        $(if ($permBefore[$Package] -eq $true) { 'true' } else { 'false' })
    } else {
        $opBefore = Get-PostNotificationOpMode -Package $Package
        $(if ($opBefore -eq 'ignore' -or $opBefore -eq 'deny') { 'false' } else { 'true' })
    }

    # Fast CLI-first mute path (avoids opening UI unless the ROM ignores pm/appops).
    $cliCmd = if ($hasRuntimePerm) {
        "pm revoke $Package android.permission.POST_NOTIFICATIONS 2>/dev/null; cmd appops set $Package POST_NOTIFICATION ignore 2>/dev/null"
    } else {
        "cmd appops set $Package POST_NOTIFICATION ignore 2>/dev/null"
    }
    Invoke-Sh $cliCmd -AllowFail | Out-Null
    $opNow = Get-PostNotificationOpMode -Package $Package
    $mutedByCli = if ($hasRuntimePerm) {
        $permNow = Get-SinglePackageNotificationPerm -Package $Package
        ($permNow -eq $false)
    } else {
        ($opNow -eq 'ignore' -or $opNow -eq 'deny')
    }

    if (-not $mutedByCli) {
        $uiOk = $true
        $uiErr = ''
        try { Set-NotificationScreen -Package $Package -Mute -NoHome:$NoHome } catch { $uiOk = $false; $uiErr = $_.Exception.Message }
        if ($hasRuntimePerm) {
            $permNow = Get-SinglePackageNotificationPerm -Package $Package
            if ($permNow -ne $false) {
                Revoke-NotificationPermission -Package $Package
                $permNow = Get-SinglePackageNotificationPerm -Package $Package
                if ($permNow -ne $false) { throw 'Android не подтвердил запрет уведомлений.' }
            }
        } else {
            $opNow = Get-PostNotificationOpMode -Package $Package
            if ($opNow -ne 'ignore' -and $opNow -ne 'deny') {
                Invoke-Sh ('cmd appops set ' + $Package + ' POST_NOTIFICATION ignore') -AllowFail | Out-Null
                $opNow = Get-PostNotificationOpMode -Package $Package
                if ($opNow -ne 'ignore' -and $opNow -ne 'deny') { throw 'Android не подтвердил запрет уведомлений (appops).' }
            }
        }
        if (-not $uiOk) {
            Warn ('  экран уведомлений не читается: ' + $uiErr)
            Warn '  разрешение отозвано, каналы при необходимости выключите вручную.'
        }
    }
    Write-Journal 'notify' $Package 'Notify' 'ok' '' 'allow' $before 'false'
    Ok ('Уведомления выключены: ' + $Package)
}

function Get-AppNotificationStatus {
    param($Row)
    if (-not $Row) { return 'unknown' }
    if ($Row.PSObject.Properties['NotifyState'] -and $Row.NotifyState) {
        return [string]$Row.NotifyState
    }
    if ($Row.Grant -eq $true) { return 'allowed' }
    if ($Row.Grant -eq $false) { return 'denied' }
    return 'unknown'
}

function Get-NotificationCandidates {
    $rows = $script:ScanRows
    if (-not $rows) { $rows = Invoke-Scan -Quiet }
    $list = @($rows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) })
    $order = @{}
    for ($i = 0; $i -lt $script:ImportantPackages.Count; $i++) { $order[$script:ImportantPackages[$i]] = $i }
    return @($list | Sort-Object @{ Expression = { if ($order.ContainsKey($_.Package)) { $order[$_.Package] } else { 999 } } }, Name)
}
