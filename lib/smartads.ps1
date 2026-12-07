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
    } elseif ($Profile.IsVivo -or $Profile.Family -eq 'vivo / iQOO') {
        $flagList.Add(@{ Ns = 'system'; Key = 'vivo_ad_switch'; Val = '0' })
        $flagList.Add(@{ Ns = 'secure'; Key = 'vivo_personalized_recommend_status'; Val = '0' })
        $flagList.Add(@{ Ns = 'secure'; Key = 'vivo_recommended_status'; Val = '0' })
        $flagList.Add(@{ Ns = 'secure'; Key = 'vivo_smart_recommend_service_status'; Val = '0' })
        $flagList.Add(@{ Ns = 'secure'; Key = 'vivo_favorite_personalizedSwitch_State'; Val = '0' })
        $flagList.Add(@{ Ns = 'system'; Key = 'settings_side_dock_ai_recommend'; Val = 'close' })
        $flagList.Add(@{ Ns = 'system'; Key = 'game_standard_promotion_mode'; Val = '0' })
        $flagList.Add(@{ Ns = 'global'; Key = 'network_recommendations_enabled'; Val = '0' })
        foreach ($p in @('com.vivo.ad', 'com.vivo.easyshare.ad', 'com.vivo.apprecommend')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.bbk.appstore', 'com.vivo.browser', 'com.vivo.hiboard', 'com.bbk.theme', 'com.vivo.game', 'com.android.VideoPlayer', 'com.vivo.weather', 'com.vivo.magazine', 'com.vivo.globalsearch', 'com.vivo.Tips')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'V-Appstore (Настройки)'; Cmd = 'am start -f 0x10008000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.bbk.appstore' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'Браузер vivo (Настройки)'; Cmd = 'am start -f 0x10008000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.vivo.browser' })
    } elseif ($Profile.Family -eq 'Honor') {
        $flagList.Add(@{ Ns = 'secure'; Key = 'hw_ad_switch'; Val = '0' })
        $flagList.Add(@{ Ns = 'global'; Key = 'limit_ad_tracking'; Val = '1' })
        foreach ($p in @('com.hihonor.ads', 'com.huawei.hianalytics', 'com.hihonor.awareness')) { [void]$pureAdPkgs.Add($p) }
        foreach ($s in @('com.hihonor.appmarket', 'com.hihonor.baidu.browser', 'com.hihonor.browser', 'com.hihonor.themestore', 'com.hihonor.gamebox')) { [void]$storePkgs.Add($s) }
        $uiRecipes.Add([pscustomobject]@{ Title = 'Honor App Market'; Cmd = 'am start -f 0x10008000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.hihonor.appmarket' })
        $uiRecipes.Add([pscustomobject]@{ Title = 'Honor Browser'; Cmd = 'am start -f 0x10008000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.hihonor.baidu.browser' })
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
    $curMuted = $false
    foreach ($line in @($dumpAll -split "`r?`n")) {
        if ($line -match '^\s*AppSettings:\s+([A-Za-z0-9_.]+)\s*(?:\((\d+))?') {
            $curPkg = $matches[1]
            $curUid = if ($matches[2]) { $matches[2] } elseif ($uidMap.ContainsKey($curPkg)) { $uidMap[$curPkg] } else { '' }
            $curMuted = ($line -match '\bimportance=NONE\b')
            continue
        }
        if ($curMuted -or -not $curPkg -or -not $targetSet.ContainsKey($curPkg) -or -not $pkgSet.ContainsKey($curPkg)) { continue }
        if ($line -match '\bmDeleted=true\b' -or $line -match '\bmImportance=0\b') { continue }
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
        $helpOut = Invoke-Sh 'cmd notification help' -AllowFail
        if ($helpOut -notmatch 'set_channel_importance') {
            if ($candidates.Count -gt 0) {
                $prof = $null
                try { $prof = Get-DeviceProfile } catch { }
                if ($prof -and $prof.IsVivo) {
                    Warn '  OriginOS не открывает отдельные каналы через shell/ADB — отключите промо-пуши в настройках самого приложения или выключите его уведомления целиком.'
                } else {
                    foreach ($c in $candidates) {
                        try {
                            Set-NotificationScreen -Package $c.Package -Channel $c.ChannelId -Mute
                            $muted++
                            Ok ('  [Канал рекламы заглушён через UI] ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $c.ChannelName + ')')
                        } catch {
                            Warn ('  [Канал не заглушён] ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $_.Exception.Message + ')')
                        }
                    }
                }
            }
        } else {
            foreach ($c in $candidates) {
                if (-not $c.Uid) { continue }
                try {
                    $out = Invoke-Sh ('cmd notification set_channel_importance ' + $c.Uid + ' ' + $c.Package + ' ' + $c.ChannelId + ' 0') -AllowFail
                    if ($out -match '(?i)unknown command|exception|error|usage:') {
                        $out = Invoke-Sh ('cmd notification set_channel_importance ' + $c.Package + ' ' + $c.ChannelId + ' 0') -AllowFail
                    }
                    if ($out -and ($out -match '(?i)unknown command|exception|error|usage:')) {
                        Warn ('  [Канал не заглушён] ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $out.Trim() + ')')
                    } else {
                        $muted++
                        Ok ('  [Канал рекламы заглушён] ' + $c.Package + ' :: ' + $c.ChannelId + ' (' + $c.ChannelName + ')')
                    }
                } catch { }
            }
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

function Invoke-BreenoCardClean {
    <#
    .SYNOPSIS
      Убирает карточку «Рекомендации Breeno» и китайский виджет погоды с рабочего стола ColorOS.
    .DESCRIPTION
      Breeno-карточка рисуется не из launcher.db, а из shared_prefs GroupCardSharedPreferences.xml
      (BREENO_ADVICE_SWITCH_STATUS / METIS_ENHANCE_STATUS) и кэша app_card/com.nearme.quickapp.weather.
      Требует root (su), так как это данные другого приложения.
    #>
    param([switch]$Apply)
    $hasRoot = $false
    try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }
    if (-not $hasRoot) {
        Warn 'Breeno-карточка: нужен root (su) — без него рабочий стол не почистить.'
        return $false
    }
    $sp = '/data/user_de/0/com.android.launcher/shared_prefs'
    $db = '/data/user_de/0/com.android.launcher/databases/launcher.db'
    $card = '/data/user_de/0/com.android.launcher/app_card'
    if (-not $Apply) {
        Say '  Breeno-карточка и CN-виджет погоды: будут вычищены из рабочего стола (shared_prefs + кэш карточек).'
        return $true
    }
    $script = @'
SP=/data/user_de/0/com.android.launcher/shared_prefs
DB=/data/user_de/0/com.android.launcher/databases/launcher.db
CARD=/data/user_de/0/com.android.launcher/app_card
BK=/data/local/tmp/launcher-clean-$(date +%Y%m%d-%H%M%S)
mkdir -p "$BK"
cp -a "$SP" "$BK/" 2>/dev/null
cp -a "$DB" "$BK/" 2>/dev/null
cp -a "$CARD" "$BK/" 2>/dev/null
am force-stop com.android.launcher
sleep 2
cat > "$SP/GroupCardSharedPreferences.xml" <<'EOF'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <boolean name="BREENO_ADVICE_PRIVACY_STATUS" value="false" />
    <boolean name="METIS_ENHANCE_STATUS" value="false" />
    <boolean name="DEEP_THINKER_ENHANCE_STATUS" value="false" />
    <boolean name="BREENO_ADVICE_SWITCH_STATUS" value="false" />
    <boolean name="BREENO_ADVICE_PERMISSION_GUIDE_STATUS" value="false" />
</map>
EOF
cat > "$SP/LocalCardUIData.xml" <<'EOF'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
</map>
EOF
chown u0_a257:u0_a257 "$SP/GroupCardSharedPreferences.xml" "$SP/LocalCardUIData.xml"
chmod 660 "$SP/GroupCardSharedPreferences.xml" "$SP/LocalCardUIData.xml"
restorecon "$SP/GroupCardSharedPreferences.xml" "$SP/LocalCardUIData.xml" 2>/dev/null
U="$SP/com.android.launcher_unique_shared_prefs.xml"
if [ -f "$U" ]; then
  sed -i 's|<boolean name="card_added" value="true" />|<boolean name="card_added" value="false" />|g' "$U"
  sed -i 's|<boolean name="breeno_us_card_added" value="true" />|<boolean name="breeno_us_card_added" value="false" />|g' "$U"
  chown u0_a257:u0_a257 "$U"
  chmod 660 "$U"
  restorecon "$U" 2>/dev/null
fi
rm -rf "$CARD/com.nearme.quickapp.weather" "$CARD/com.oplus.tipscard.osrecommendcard" "$CARD/com.oppoopen.apptipcard"
settings put global breenoSwitch 0
settings put global assistant_space_enable 0
settings put secure setting_enhance_switch_key_breeno 0
settings put secure settings_personalize_recommendations 0
settings put secure app_recommend_channel 0
settings put secure key_recommend_service 0
settings put system oplus_intelligent_recommend_show 0
settings put global network_recommendations_enabled 0
settings put secure qs_scene_recommendation_enable 0
am start -a android.intent.action.MAIN -c android.intent.category.HOME >/dev/null 2>&1
echo "BACKUP=$BK"
'@
    $remote = '/data/local/tmp/breeno_clean.sh'
    $tmp = Join-Path $env:TEMP ('breeno_clean_' + [Guid]::NewGuid().ToString('N').Substring(0, 6) + '.sh')
    [IO.File]::WriteAllText($tmp, ($script -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
    try {
        Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $tmp, $remote) -Timeout 60 | Out-Null
        $out = Invoke-SuShell ('sh ' + $remote)
        Invoke-Sh ('rm -f ' + $remote) -AllowFail | Out-Null
        $bk = ($out | Select-String -Pattern 'BACKUP=' | ForEach-Object { $_.Line }) -join ''
        Ok ('Рабочий стол: Breeno-карточка и CN-виджет погоды вычищены.' + $(if ($bk) { ' Резервная копия: ' + ($bk -replace 'BACKUP=', '') } else { '' }))
        return $true
    } catch {
        Warn ('Не удалось вычистить Breeno-карточку: ' + $_.Exception.Message)
        return $false
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-SmartAdCleaner {
    param(
        [switch]$Apply,
        [switch]$MuteChannels,
        [switch]$UiAuto,
        [switch]$Remove,
        [switch]$NoSnapshot
    )
    Ensure-Device
    $prof = Get-DeviceProfile
    $adProf = Get-SmartAdProfile -Profile $prof

    Head ((T 'Умная очистка рекламы: ') + $adProf.Family)
    Say ('  Системных флагов рекламы:   ' + $adProf.Flags.Count)
    Say ('  Чистых рекламных демонов:   ' + $adProf.PureAdPkgs.Count)
    Say ('  Целевых программ для пушей: ' + $adProf.StorePkgs.Count)
    Say ('  UI-экранов настроек:        ' + $adProf.UiRecipes.Count)
    $breenoCleaned = $false
    $launcherPresent = $false
    try { $launcherPresent = @(Get-PackageSet).ContainsKey('com.android.launcher') } catch { $launcherPresent = $false }
    if ($launcherPresent -and $prof.IsColorOs) {
        $breenoCleaned = Invoke-BreenoCardClean -Apply:$Apply
    }

    $snap = $null
    if ($Apply) {
        $pkgSet = Get-PackageSet
        $toDisable = @($adProf.PureAdPkgs | Where-Object { $pkgSet.ContainsKey($_) })
        if (-not $NoSnapshot) {
            try { $snap = New-RestorePoint -Reason 'smart-ads' -Packages $toDisable } catch { }
        }
        Set-SettingsSafe $adProf.Flags
        if ($toDisable.Count -gt 0) {
            $pkgAct = if ($Remove) { 'Remove' } else { 'Disable' }
            [void](Invoke-PackageToggleBatch -Packages $toDisable -Action $pkgAct -Reason 'smart-ads' -Note 'отключение рекламных SDK (магазины и браузер сохранены)' -NoSnapshot)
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
        $breenoNote = if ($breenoCleaned) { ', Breeno-карточка убрана' } else { '' }
        Ok ('Готово: системные флаги и рекламные SDK отключены, каналов рекламы заглушено: ' + $chRes.Muted + ', тумблеров на экране выключено: ' + $tapped + $breenoNote)
        if ($snap) { Say ('  Точка восстановления: ' + $snap.Id) }
    }

    return [pscustomobject]@{
        Family       = $adProf.Family
        FlagsCount   = $adProf.Flags.Count
        ChannelHits  = $chRes.Candidates.Count
        ChannelsMuted = $chRes.Muted
        UiTapped     = $tapped
        BreenoCleaned = $breenoCleaned
    }
}
