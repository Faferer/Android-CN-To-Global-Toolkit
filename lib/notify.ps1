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
        try {
            $dump = Invoke-Sh ("uiautomator dump " + $tmp) -AllowFail
            if ($dump -match 'null root node|ERROR') {
                $lastErr = 'телефон не отдал разметку экрана (uiautomator)'
                if ($try -lt ($attempts - 1)) { Start-Sleep -Milliseconds $RetryDelayMs; continue }
                throw $lastErr
            }
            $text = Invoke-Sh ("cat " + $tmp) -AllowFail
            if (-not $text -or $text -notmatch '<hierarchy') {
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
        } finally {
            Invoke-Sh ("rm -f " + $tmp) -AllowFail | Out-Null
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
    Start-Sleep -Milliseconds 300
}

function Get-NodeSwitch {
    param($Node)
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

    $lock = $Xml.SelectSingleNode("//node[contains(@resource-id,'cb_lock_screen_notification') or contains(@resource-id,'chk_keyguard_notification')]")
    if ($lock) { $state['lock'] = @{ Value = ([string]$lock.GetAttribute('checked') -eq 'true'); Node = $lock } }
    $banner = $Xml.SelectSingleNode("//node[contains(@resource-id,'cb_banner') or contains(@resource-id,'chk_top_preview')]")
    if ($banner) { $state['banner'] = @{ Value = ([string]$banner.GetAttribute('checked') -eq 'true'); Node = $banner } }
    $aod = $Xml.SelectSingleNode("//node[contains(@resource-id,'chk_nightPearl_notification')]")
    if ($aod) { $state['aod'] = @{ Value = ([string]$aod.GetAttribute('checked') -eq 'true'); Node = $aod } }

    $labels = @{
        'allow'        = (Get-UiLexicon 'allow' @('Разрешить уведомления', 'Allow notifications', '允许通知'))
        'silent'       = (Get-UiLexicon 'silent' @('Установить беззвучный режим', 'Беззвучное уведомление', 'Silent', 'Silent notifications', '设为无声', '静默通知'))
        'smart_silent' = (Get-UiLexicon 'smart_silent' @('Умная тишина', 'Smart mute', 'Smart silent', '智能静音'))
        'sound'        = (Get-UiLexicon 'sound' @('Звонить', 'Звук', 'Звук уведомлений', 'Sound', '响铃', '声音'))
        'vibrate'      = (Get-UiLexicon 'vibrate' @('Вибрировать', 'Вибрация', 'Vibrate', '振动', '震动'))
        'lock'         = (Get-UiLexicon 'lock' @('Уведомления на экране блокировки', 'Экран блокировки', 'Lock screen notifications', 'Lock screen', '锁屏通知'))
        'banner'       = (Get-UiLexicon 'banner' @('Всплывающие уведомления', 'Плавающие уведомления', 'Баннеры', 'Floating notifications', 'Banners', '悬浮通知', '横幅通知'))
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
    $action = if ($Channel) { 'android.settings.CHANNEL_NOTIFICATION_SETTINGS' } else { 'android.settings.APP_NOTIFICATION_SETTINGS' }
    $cmdArgs = @('-s', $script:Serial, 'shell', 'am', 'start', '-W', '-f', '0x10008000', '-a', $action,
        '--es', 'android.provider.extra.APP_PACKAGE', $Package)
    if ($Channel) { $cmdArgs += @('--es', 'android.provider.extra.CHANNEL_ID', $Channel) }
    $out = Invoke-Adb -Arguments $cmdArgs -AllowFail
    if ($out -notmatch 'Status: ok') { throw 'Телефон не открыл экран уведомлений.' }
    Start-Sleep -Milliseconds 600
}

function Set-NotificationScreen {
    param(
        [string]$Package,
        [string]$Channel,
        [switch]$Mute,
        [switch]$NoHome
    )
    $script:LastNotifyUiPackage = ''
    $script:LastNotifyLocked = $false
    $soundFallbackFailed = $false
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
            foreach ($key in $desired.Keys) {
                if (-not $state.ContainsKey($key)) {
                    if ($key -eq 'allow') { throw 'На экране нет переключателя «Разрешить уведомления».' }
                    continue
                }
                if ($state[$key].Value -eq $desired[$key]) { continue }
                if ($key -eq 'sound' -and $soundFallbackFailed) { continue }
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
                    Tap-UiNode -Node $node
                    $sys = Find-UiNode -Xml (Get-UiXml -Packages $script:NotificationUiPackages) -Labels (Get-UiLexicon 'system_default' @('Как в системе', 'System default', '跟随系统'))
                    if ($sys) {
                        Tap-UiNode -Node $sys
                        $changed = $true
                        break
                    }
                    Invoke-Sh 'input keyevent 4' -AllowFail | Out-Null
                    Start-Sleep -Milliseconds 250
                    $soundFallbackFailed = $true
                    $changed = $true
                    break
                }
                Tap-UiNode -Node $node
                $changed = $true
                if ($key -in @('allow', 'silent', 'smart_silent')) { break }
            }
            if (-not $changed) { return }
            Start-Sleep -Milliseconds 300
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

function Enable-AppNotifications {
    param(
        [string]$Package,
        $Channels = $null
    )
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Уведомления: ' + $Package) 'info'
    $permBefore = Get-NotificationPermissions
    $hasRuntimePerm = $permBefore.ContainsKey($Package)
    $before = if ($hasRuntimePerm) {
        $(if ($permBefore[$Package] -eq $true) { 'true' } else { 'false' })
    } else {
        $opBefore = Get-PostNotificationOpMode -Package $Package
        $(if ($opBefore -eq 'ignore' -or $opBefore -eq 'deny') { 'false' } else { 'true' })
    }
    $uiOk = $true
    $uiErr = ''
    try { Set-NotificationScreen -Package $Package -NoHome } catch { $uiOk = $false; $uiErr = $_.Exception.Message }

    if ($uiOk -and $script:LastNotifyLocked) {
        Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
        Start-Sleep -Milliseconds 350
        Write-Journal 'notify' $Package 'Notify' 'skipped' 'system-locked' 'allow' $before $before
        Warn ('Уведомления заблокированы системой: ' + $Package)
        return
    }

    if ($hasRuntimePerm) {
        $perm = Get-NotificationPermissions
        if ($perm[$Package] -ne $true) {
            Grant-NotificationPermission -Package $Package
            $perm = Get-NotificationPermissions
            if ($perm[$Package] -ne $true) { throw 'Android не подтвердил разрешение уведомлений.' }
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
        if ($null -eq $Channels) { $Channels = Get-NotificationChannels }
        if ($null -eq $Channels) { throw 'Не удалось прочитать каналы уведомлений (dumpsys notification).' }
        $channels = $Channels[$Package]
        if ($channels -and $channels.Count -gt 0) {
            if ($script:LastNotifyUiPackage -eq 'com.vivo.systemuiplugin') {
                Write-Ui ("  каналов: $($channels.Count) (OriginOS применяет параметры на общем экране уведомлений приложения)") 'info'
            } else {
                $i = 0
                foreach ($id in @($channels.Keys)) {
                    $i++
                    Write-Ui ("  канал $i из $($channels.Count): $id") 'info'
                    Set-NotificationScreen -Package $Package -Channel $id -NoHome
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
            }
        } else {
            Write-Ui '  каналов пока нет — запустите приложение и повторите.' 'warn'
        }
    }
    Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
    Start-Sleep -Milliseconds 350
    Write-Journal 'notify' $Package 'Notify' 'ok' '' 'allow' $before 'true'
    Ok ('Уведомления включены: ' + $Package)
}

function Mute-AppNotifications {
    param([string]$Package)
    if (-not (Test-PackageName $Package)) { throw 'Недопустимое имя пакета.' }
    Write-Ui ('Выключаю уведомления: ' + $Package) 'info'
    $permBefore = Get-NotificationPermissions
    $hasRuntimePerm = $permBefore.ContainsKey($Package)
    $before = if ($hasRuntimePerm) {
        $(if ($permBefore[$Package] -eq $true) { 'true' } else { 'false' })
    } else {
        $opBefore = Get-PostNotificationOpMode -Package $Package
        $(if ($opBefore -eq 'ignore' -or $opBefore -eq 'deny') { 'false' } else { 'true' })
    }
    $uiOk = $true
    $uiErr = ''
    try { Set-NotificationScreen -Package $Package -Mute } catch { $uiOk = $false; $uiErr = $_.Exception.Message }

    if ($hasRuntimePerm) {
        $perm = Get-NotificationPermissions
        if ($perm[$Package] -ne $false) {
            Revoke-NotificationPermission -Package $Package
            $perm = Get-NotificationPermissions
            if ($perm[$Package] -ne $false) { throw 'Android не подтвердил запрет уведомлений.' }
        }
    } else {
        $opNow = Get-PostNotificationOpMode -Package $Package
        if ($opNow -ne 'ignore') {
            Invoke-Sh ('cmd appops set ' + $Package + ' POST_NOTIFICATION ignore') -AllowFail | Out-Null
            $opNow = Get-PostNotificationOpMode -Package $Package
            if ($opNow -ne 'ignore') { throw 'Android не подтвердил запрет уведомлений (appops).' }
        }
    }
    if (-not $uiOk) {
        Warn ('  экран уведомлений не читается: ' + $uiErr)
        Warn '  разрешение отозвано, каналы при необходимости выключите вручную.'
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
