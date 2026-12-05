# smartads.ps1 - Точечная очистка рекламы ColorOS, HyperOS, OriginOS (vivo), MagicOS (Honor) и Samsung без поломки Магазина / Браузера / Обновлений.

function Get-SmartAdProfile {
    param($Profile)
    if (-not $Profile) { $Profile = Get-DeviceProfile }

    $flagList = New-Object System.Collections.Generic.List[object]
    $pureAdPkgs = New-Object System.Collections.Generic.List[string]
    $storePkgs = New-Object System.Collections.Generic.List[string]
    $uiRecipes = New-Object System.Collections.Generic.List[object]

    $flagList.Add(@{ Ns = 'global'; Key = 'personalized_ad_enabled'; Val = '0' })

    if ($Profile.IsColorOs -or $Profile.Family -in @('OnePlus', 'OPPO', 'realme')) {
        $flagList.Add(@{ Ns = 'system'; Key = 'oplus_customize_ad_switch'; Val = '0' })
        $flagList.Add(@{ Ns = 'secure'; Key = 'oppo_device_ad_enable'; Val = '0' })
        foreach ($p in @('com.opos.ads', 'com.oplus.ads', 'com.heytap.ads', 'com.oplus.statistics.rom', 'com.coloros.ocrservice.ads')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.heytap.market', 'com.heytap.browser', 'com.nearme.themestore', 'com.heytap.themestore', 'com.oplus.games', 'com.heytap.music', 'com.coloros.assistantscreen')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'OPPO/OnePlus App Market (Настройки)'; Cmd = 'am start -f 0x10008000 -a oppo.intent.action.APP_SETTINGS -p com.heytap.market' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'OPPO/OnePlus Browser (Настройки)'; Cmd = 'am start -f 0x10008000 -a oppo.intent.action.APP_SETTINGS -p com.heytap.browser' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'Game Center (Настройки)'; Cmd = 'am start -f 0x10008000 -a oppo.intent.action.APP_SETTINGS -p com.oplus.games' })
    } elseif ($Profile.IsXiaomi -or $Profile.Family -eq 'Xiaomi') {
        $flagList.Add(@{ Ns = 'secure'; Key = 'upload_log_pref'; Val = '0' })
        foreach ($p in @('com.miui.msa.global', 'com.miui.systemAdSolution', 'com.miui.analytics', 'com.miui.hybrid')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.xiaomi.market', 'com.android.browser', 'com.android.thememanager', 'com.miui.securitycenter', 'com.miui.personalassistant', 'com.miui.videoplayer', 'com.miui.player')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'Xiaomi Security (Настройки)'; Cmd = 'am start -f 0x10008000 -n com.miui.securitycenter/com.miui.securityscan.ui.settings.SettingsActivity' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'Xiaomi Minus Screen (Настройки)'; Cmd = 'am start -f 0x10008000 -n com.miui.personalassistant/.settings.PASettingActivity' })
    } elseif ($Profile.Family -eq 'vivo / iQOO') {
        $flagList.Add(@{ Ns = 'system'; Key = 'vivo_ad_switch'; Val = '0' })
        foreach ($p in @('com.vivo.abe', 'com.vivo.ad', 'com.vivo.easyshare.ad', 'com.vivo.apprecommend')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.bbk.appstore', 'com.vivo.browser', 'com.vivo.hiboard', 'com.bbk.theme', 'com.vivo.game', 'com.android.VideoPlayer')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'vivo OriginOS Minus Screen'; Cmd = 'am start -f 0x10008000 -n com.vivo.hiboard/.settings.AppletSettingActivity' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'vivo App Store'; Cmd = 'am start -f 0x10008000 -p com.bbk.appstore' })
    } elseif ($Profile.Family -eq 'Honor') {
        $flagList.Add(@{ Ns = 'secure'; Key = 'hw_ad_switch'; Val = '0' })
        $flagList.Add(@{ Ns = 'global'; Key = 'limit_ad_tracking'; Val = '1' })
        foreach ($p in @('com.hihonor.ads', 'com.huawei.hianalytics', 'com.hihonor.awareness')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.hihonor.appmarket', 'com.hihonor.baidu.browser', 'com.hihonor.browser', 'com.hihonor.themestore', 'com.hihonor.gamebox')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'Honor App Market'; Cmd = 'am start -f 0x10008000 -p com.hihonor.appmarket' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'Honor Browser'; Cmd = 'am start -f 0x10008000 -p com.hihonor.baidu.browser' })
    } else {
        $flagList.Add(@{ Ns = 'global'; Key = 'limit_ad_tracking'; Val = '1' })
        if ($Profile.Family -eq 'Samsung' -or $Profile.RomFamily -eq 'oneui') {
            foreach ($p in @('com.aura.oobe.samsung.gl', 'com.aura.oobe.samsung', 'com.ironsource.appcloud.oobe', 'com.samsung.android.knox.analytics.uploader', 'com.samsung.android.mapsagent')) { [void]$pureAdPkgs.Add($p) }
            foreach ($s in @('com.sec.android.app.samsungapps', 'com.sec.android.app.sbrowser', 'com.samsung.android.themestore', 'com.samsung.android.app.spage', 'com.samsung.android.game.gamehome')) { [void]$storePkgs.Add($s) }
        } else {
            foreach ($s in @('com.sec.android.app.samsungapps', 'com.sec.android.app.sbrowser', 'com.android.vending')) { [void]$storePkgs.Add($s) }
        }
    }

    return [pscustomobject]@{
        Family      = $Profile.Family
        RomName     = $Profile.RomName
        Flags       = $flagList.ToArray()
        PureAdPkgs  = $pureAdPkgs.ToArray()
        StorePkgs   = $storePkgs.ToArray()
        UiRecipes   = $uiRecipes.ToArray()
    }
}

function Invoke-SmartAdChannels {
    param(
        [string[]]$Packages,
        [switch]$Apply
    )
    Ensure-Device
    $promoRx = '(?i)(promo|marketing|recommend|ad_?push|ads|hot_?content|hot_?search|campaign|commercial|offer|news_?push|реклам|промо|акци|рекоменд|горяч|рассылк|новости|скидк|подборк|推荐|热门|推广|广告|营销|活动|福利)'
    $safeRx  = '(?i)(download|install|update|order|security|pay|alert|backup|verify|sync|account|загруз|установ|обнов|заказ|безопасн|доставк|оплат|下载|更新|安装|安全|订单|支付)'

    $muted = 0
    $candidates = New-Object System.Collections.Generic.List[object]
    $targetSet = @{}
    foreach ($p in @($Packages)) { $targetSet[$p] = $true }
    $pkgSet = Get-PackageSet
    $uidMapRaw = Invoke-Sh 'cmd package list packages -U' -AllowFail
    $uidMap = @{}
    foreach ($ul in @($uidMapRaw -split "`r?`n")) {
        if ($ul -match 'package:(\S+)\s+uid:(\d+)') { $uidMap[$matches[1]] = $matches[2] }
    }

    $dumpAll = Invoke-Sh 'dumpsys notification --noredact' -AllowFail
    $curPkg = ''
    $curUid = ''
    foreach ($line in @($dumpAll -split "`r?`n")) {
        if ($line -match '^\s*AppSettings:\s+([A-Za-z0-9_.]+)\s*(?:\((\d+))?') {
            $curPkg = $matches[1]
            $curUid = if ($matches[2]) { $matches[2] } elseif ($uidMap.ContainsKey($curPkg)) { $uidMap[$curPkg] } else { '' }
            continue
        }
        if (-not $curPkg -or -not $targetSet.ContainsKey($curPkg) -or -not $pkgSet.ContainsKey($curPkg)) { continue }
        $m = [regex]::Match($line, "NotificationChannel\{mId='([^']+)',\s*mName=([^,\}]+)")
        if ($m.Success) {
            $chId = $m.Groups[1].Value
            $chName = $m.Groups[2].Value.Trim("'", '"', ' ')
            $comb = ($chId + ' ' + $chName)
            if (($comb -match $promoRx) -and ($comb -notmatch $safeRx)) {
                $candidates.Add([pscustomobject]@{ Package = $curPkg; Uid = $curUid; ChannelId = $chId; ChannelName = $chName })
            }
        }
    }

    if ($Apply) {
        foreach ($c in $candidates) {
            if (-not $c.Uid) { continue }
            try {
                Invoke-Sh ('cmd notification set_channel_importance ' + $c.Uid + ' ' + $c.Package + ' ' + $c.ChannelId + ' 0') -AllowFail | Out-Null
                $muted++
                Ok ('  [Канал рекламы заглушён] ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $c.ChannelName + ')')
            } catch { }
        }
    }
    return [pscustomobject]@{ Candidates = $candidates.ToArray(); Muted = $muted }
}

function Invoke-SmartAdUiSwitches {
    param(
        $AdProfile,
        [switch]$Apply
    )
    if (-not $AdProfile -or @($AdProfile.UiRecipes).Count -eq 0) { return 0 }
    if (-not $Apply) { return 0 }

    $targetSwitchRx = '(?i)(Персонализац|Персональн|Рекомендац|Реклам|Уведомлени.*акци|Новости|Personaliz|Recommend|Advert|Promot|Hot|个性化推荐|广告|热门内容|推荐服务|商业推广)'
    $keepSwitchRx   = '(?i)(Поиск|Search|Обновлени|Update|Загрузк|Download|Безопасн|Safety|Security|Парол|Password|поиск|安全|更新|下载)'
    $tappedTotal = 0
    $xmlPath = '/sdcard/actg_ui_ads.xml'

    foreach ($rec in $AdProfile.UiRecipes) {
        Say ('  Экран: ' + $rec.Title)
        Invoke-Sh $rec.Cmd -AllowFail | Out-Null
        Start-Sleep -Milliseconds 1400
        Invoke-Sh ('uiautomator dump ' + $xmlPath) -AllowFail | Out-Null
        $xmlText = Invoke-Sh ('cat ' + $xmlPath + ' && rm -f ' + $xmlPath) -AllowFail
        if (-not $xmlText -or $xmlText -notmatch '<hierarchy') { continue }
        try {
            $doc = [xml]$xmlText
            $switches = $doc.SelectNodes("//node[@checkable='true' and @checked='true']")
            foreach ($sw in $switches) {
                $rowNode = $sw.ParentNode
                $rowText = ''
                if ($rowNode) {
                    $labels = $rowNode.SelectNodes(".//node[@text!='']")
                    $rowText = (@($labels | ForEach-Object { $_.GetAttribute('text') }) -join ' ').Trim()
                }
                if (-not $rowText) { $rowText = [string]$sw.GetAttribute('text') + ' ' + [string]$sw.GetAttribute('content-desc') }
                if (($rowText -match $targetSwitchRx) -and ($rowText -notmatch $keepSwitchRx)) {
                    $bStr = [string]$sw.GetAttribute('bounds')
                    if ($bStr -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
                        $cx = [int](([int]$matches[1] + [int]$matches[3]) / 2)
                        $cy = [int](([int]$matches[2] + [int]$matches[4]) / 2)
                        Invoke-Sh ('input tap ' + $cx + ' ' + $cy) -AllowFail | Out-Null
                        $tappedTotal++
                        Ok ('    [Выкл. тумблер] ' + $rowText)
                        Start-Sleep -Milliseconds 350
                    }
                }
            }
        } catch { }
        Invoke-Sh 'input keyevent 4' -AllowFail | Out-Null
    }
    return $tappedTotal
}

function Invoke-SmartAdCleaner {
    param(
        [switch]$Apply,
        [switch]$MuteChannels,
        [switch]$UiAuto
    )
    Ensure-Device
    $prof = Get-DeviceProfile
    $adProf = Get-SmartAdProfile -Profile $prof

    Head ((T 'Умная очистка рекламы: ') + $adProf.Family)
    Say ('  Системных флагов рекламы:   ' + $adProf.Flags.Count)
    Say ('  Чистых рекламных демонов:   ' + $adProf.PureAdPkgs.Count)
    Say ('  Целевых программ для пушей: ' + $adProf.StorePkgs.Count)
    Say ('  UI-экранов настроек:        ' + $adProf.UiRecipes.Count)

    $snap = $null
    if ($Apply) {
        try { $snap = New-RestorePoint -Reason 'smart-ads' -Packages $adProf.PureAdPkgs } catch { }
        Set-SettingsSafe $adProf.Flags
        $pkgSet = Get-PackageSet
        $toDisable = @($adProf.PureAdPkgs | Where-Object { $pkgSet.ContainsKey($_) })
        if ($toDisable.Count -gt 0) {
            [void](Invoke-PackageToggleBatch -Packages $toDisable -Action 'Disable' -Reason 'smart-ads' -Note 'отключение рекламных SDK (магазины и браузер сохранены)')
        }
    }

    $chRes = Invoke-SmartAdChannels -Packages $adProf.StorePkgs -Apply:($Apply -and $MuteChannels)
    $tapped = 0
    if ($Apply -and $UiAuto) {
        $tapped = Invoke-SmartAdUiSwitches -AdProfile $adProf -Apply
    }

    if (-not $Apply) {
        Say ('  Найдено рекламных каналов уведомлений: ' + $chRes.Candidates.Count)
        foreach ($c in @($chRes.Candidates | Select-Object -First 12)) {
            Say ('    • ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $c.ChannelName + ')')
        }
        Say '  Запуск: .\toolkit.ps1 smartads -Apply [-MuteChannels] [-UiAuto]'
    } else {
        Ok ('Готово: системные флаги и рекламные SDK отключены, каналов рекламы заглушено: ' + $chRes.Muted + ', тумблеров на экране выключено: ' + $tapped)
        if ($snap) { Say ('  Точка восстановления: ' + $snap.Id) }
    }

    return [pscustomobject]@{
        Family       = $adProf.Family
        FlagsCount   = $adProf.Flags.Count
        ChannelHits  = $chRes.Candidates.Count
        ChannelsMuted = $chRes.Muted
        UiTapped     = $tapped
    }
}
