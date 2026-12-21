# toolkit.ps1 - Android CN-to-Global Toolkit: точка входа.
# Запуск: AndroidToolkit.exe / Start.cmd (GUI) или toolkit.cmd <команда> (CLI).

$script:Root = $PSScriptRoot
$script:Version = '2.0.0'
$verFile = Join-Path $script:Root 'VERSION'
if (Test-Path -LiteralPath $verFile) {
    $verText = (Get-Content -LiteralPath $verFile -Raw -Encoding UTF8).Trim()
    if ($verText) { $script:Version = $verText }
}
$script:GuiActive = $false
$script:AdbPath = $null
$script:Serial = $null
$script:OptSerial = $null

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

. (Join-Path $script:Root 'lib\core.ps1')
Initialize-Paths
. (Join-Path $script:Root 'lib\device.ps1')
. (Join-Path $script:Root 'lib\journal.ps1')
. (Join-Path $script:Root 'lib\debloat.ps1')
. (Join-Path $script:Root 'lib\scan.ps1')
. (Join-Path $script:Root 'lib\presets.ps1')
. (Join-Path $script:Root 'lib\notify.ps1')
. (Join-Path $script:Root 'lib\battery.ps1')
. (Join-Path $script:Root 'lib\extras.ps1')
. (Join-Path $script:Root 'lib\globalize.ps1')
. (Join-Path $script:Root 'lib\apps.ps1')
. (Join-Path $script:Root 'lib\rootmod.ps1')
. (Join-Path $script:Root 'lib\support.ps1')
. (Join-Path $script:Root 'lib\wizard.ps1')
. (Join-Path $script:Root 'lib\transfer.ps1')
. (Join-Path $script:Root 'lib\analyzer.ps1')
. (Join-Path $script:Root 'lib\smartads.ps1')
. (Join-Path $script:Root 'lib\shelf.ps1')
. (Join-Path $script:Root 'lib\search.ps1')
. (Join-Path $script:Root 'lib\leftovers.ps1')
. (Join-Path $script:Root 'lib\pluskey.ps1')
. (Join-Path $script:Root 'lib\edgelight.ps1')
. (Join-Path $script:Root 'lib\wallpapers.ps1')
. (Join-Path $script:Root 'lib\theme.ps1')
. (Join-Path $script:Root 'lib\i18n.ps1')
foreach ($dict in @('lib\i18n-dict.ps1', 'lib\i18n-extra.ps1')) {
    $dictPath = Join-Path $script:Root $dict
    if (Test-Path -LiteralPath $dictPath) { . $dictPath }
}
$cmdPreview = if ($args.Count -gt 0) { ([string]$args[0]).ToLowerInvariant() } else { 'gui' }
if ($cmdPreview -eq 'gui') {
    . (Join-Path $script:Root 'lib\gui-tools.ps1')
    . (Join-Path $script:Root 'lib\gui.ps1')
}

function Split-List {
    param($Value)
    if (-not $Value) { return @() }
    return @(([string]$Value) -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Show-Help {
    $lines = @(
        ('Android CN-to-Global Toolkit ' + $script:Version + ' — ' + (T 'настройка ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, OriginOS, One UI и Android без root.'))
        ''
        '  toolkit.cmd gui                         открыть окно (то же, что Start.cmd)'
        '  toolkit.cmd check                       сведения о телефоне и прошивке'
        '  toolkit.cmd scan                        анализ и снимок в reports\'
        '  toolkit.cmd plan [-Tier 1,2]            показать план (безопасное)'
        '  toolkit.cmd debloat [-Tier 1,2] [-Apply] [-Yes]'
        '  toolkit.cmd debloat -All -Apply         включая ручные (Alipay, WeChat)'
        '  toolkit.cmd debloat -Remove -Apply      удалять системные, где это разрешено'
        '  toolkit.cmd debloat -NoFallback         не отключать пакет при отказе удаления'
        '  toolkit.cmd snapshot                    сделать точку восстановления вручную'
        '  toolkit.cmd restore -All                вернуть всё, что убирали'
        '  toolkit.cmd restore -Factory            вернуть заводские приложения'
        '  toolkit.cmd restore -List               показать точки восстановления'
        '  toolkit.cmd restore -Point latest       откатить к точке восстановления'
        '  toolkit.cmd restore -Settings           вернуть только настройки из журнала (базовая линия)'
        '  toolkit.cmd freeze com.example.app      отключить пакет'
        '  toolkit.cmd unfreeze com.example.app    включить пакет'
        '  toolkit.cmd notify [-Package a,b] [-Preset ru_all|ru_banks]  включить уведомления и каналы'
        '  toolkit.cmd notify -All3rd              все сторонние приложения'
        '  toolkit.cmd notify -Mute -Package a     выключить уведомления'
        '  toolkit.cmd battery                     расход с последней зарядки'
        '  toolkit.cmd battery -Apply [-Package a|-Preset id]     режим «Без ограничений»'
        '  toolkit.cmd battery -Restrict [-Package a|-Preset id]  ограничить фон (appops + restricted)'
        '  toolkit.cmd battery -Stop -Package a      принудительно остановить (force-stop)'
        '  toolkit.cmd battery -Optimize [-Apply] [-FreezeCached] [-Timeout60] [-AutoRefresh]  аудит жора, советы и системная экономия заряда'
        '  toolkit.cmd search                      поиск по точкам на рабочем столе'
        '  toolkit.cmd power                       отключить Breeno с кнопки питания'
        '  toolkit.cmd ads [-Apply] [-Remove]      реклама ColorOS / Xiaomi / vivo / Samsung'
        '  toolkit.cmd autostart                   открыть экран автозапуска Xiaomi / vivo'
        '  toolkit.cmd globalize [-Apply]          безопасная глобализация ColorOS / vivo OriginOS (без root)'
        '  toolkit.cmd globalstock [-Apply]        замена CN-стока на глобальные аналоги 1:1 (без CN)'
        '  toolkit.cmd wallpapers [-Apply]         Wallpaper Engine + отключение CN Theme Store'
        '  toolkit.cmd apksources [-Import <папка>] [-Refresh]  источники APK: своя папка, кэш, Global Pack, F-Droid'
        '  toolkit.cmd shelf [-Mode cn|global|off] [-Apply]      левый экран: китайский / Shelf / убрать'
        '  toolkit.cmd globalsearch [-Mode global|google|off] [-Apply]  поиск при свайпе вниз'
        '  toolkit.cmd leftovers [-Json]           что китайское ещё активно и чем заменить'
        '  toolkit.cmd apkcheck                    отключить китайскую проверку APK'
        '  toolkit.cmd nfc                         приоритет NFC-оплаты (Mir Pay / SberPay)'
        '  toolkit.cmd linkwin                     исправить работу Link to Windows'
        '  toolkit.cmd roles                       назначить Google Телефон/SMS/Chrome'
        '  toolkit.cmd deeptesting [-Apply]        проверить/вернуть службы Deep Testing'
        '  toolkit.cmd locale [-Package a -Lang ru-RU -Apply]  язык приложений (Android 13+)'
        '  toolkit.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS и фоновый поиск'
        '  toolkit.cmd pair [-Address ip:port -Code 123456]    беспроводной ADB'
        '  toolkit.cmd perms [-Package a] [-Revoke -Apply]     аудит и отзыв разрешений'
        '  toolkit.cmd post-ota [-Apply]                       проверка возврата пакетов после OTA'
        '  toolkit.cmd apps [-Install id1,id2] [-RefreshPack]  каталог и установка APK из GitHub'
        '  toolkit.cmd replace [-Id gboard,chrome] [-Apply]    замена CN на Global APK'
        '  toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]  сборка/прошивка Root-патча (нужен su)'
        '  toolkit.cmd reboot [-Soft | -Full]                  Soft Reboot (zygote) или полный ребут'
        '  toolkit.cmd circle                      Circle to Search: проверка и настройки'
        '  toolkit.cmd gms                         включить сервисы Google'
        '  toolkit.cmd colorgoogle [-Action status|start|stop|on|off]  CN ColorOS: Search -> Gemini / Google'
        '  toolkit.cmd pluskey [-Action status|start|stop|persist|guide] [-Mode getevent|macrodroid]  Plus Key: getevent (0% CPU, до ребута) или MacroDroid (переживает ребут)'
        '  toolkit.cmd edgelight [-Action status|enable|disable|backup|restore|restartui] [-Package a,b]  Световой сигнал на кромке / AOD: включить мессенджеры (ColorOS, эксперимент)'
        '  toolkit.cmd install [-Path a.apks,b.xapk]          установить .apk / .apks / .xapk из apks\ или по пути'
        '  toolkit.cmd transfer -Export|-Import dir [-Mode rootless|rooted] [-AcceptRisk]  перенос приложений (без дублей)'
        '  toolkit.cmd preset [-Import file.json [-Apply]]     профили очистки и батареи'
        '  toolkit.cmd bg                                      активные фоновые процессы и сервисы'
        '  toolkit.cmd type -Text "hello" [-Enter]             быстрый ввод текста на экран телефона с ПК'
        '  toolkit.cmd screenshot [-Out file.png]              скриншот экрана телефона на ПК'
        '  toolkit.cmd update [-Download]                      проверка обновлений тулкита (GitHub)'
        '  toolkit.cmd analyze -Path app.apk                   анализатор APK перед установкой (права и подпись)'
        '  toolkit.cmd mediabackup [-Out dir]                  инкрементальный бэкап DCIM/Pictures/Documents на ПК'
        '  toolkit.cmd display [-Action anim05|maxhz|feed_off|wifi_adb_on]  твики экрана и анимаций'
        '  toolkit.cmd unlockprep                              мультивендорная подготовка к разблокировке загрузчика'
        '  toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]  умная рекламорезка (сохранить Магазин/Браузер)'
        '  toolkit.cmd shizuku [-Install] [-Start]                 установка и запуск Shizuku через ADB'
        '  toolkit.cmd unused [-Days 30] [-All]                    когда последний раз запускались приложения'
        '  toolkit.cmd pushboost [-Apply] [-GmsOnly|-ThirdOnly] [-NoGms] [-NoFreezer] [-AodWhitelist] [-AodMode important|all] [-AodOnly]  CN Пуш-буст (фон GMS/сторонние + анти-заморозка + AOD vivo)'
        '  toolkit.cmd vivo [-Action autostart|battery|nfc|defaults|aod|setedit]  быстрые экраны OriginOS / SetEdit'
        '  toolkit.cmd wear                        часы Huawei / Wear OS / OHealth'
        '  toolkit.cmd root [-AiPrompt]            совместимость с временным root или промпт ИИ под ядро'
        '  toolkit.cmd unlock                      условия разблокировки загрузчика'
        '  toolkit.cmd romwatch -Register          ежедневная проверка новых ROM'
        '  toolkit.cmd report                      отчёт для 4PDA'
        '  toolkit.cmd support [-Package a]       диагностический бандл для issue на GitHub'
        '  toolkit.cmd share [-NoOpen]             одна кнопка: бандл + готовый issue (и отправка, если задан URL)'
        '  toolkit.cmd caps [-Json]               возможности: root, модули, Zygisk, SUSFS, ядро, ключи settings'
        '  toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]  сторож root-модулей'
        ''
        'Общие ключи: -Serial <id> (если подключено несколько телефонов).'
        'Перед удалением всегда смотрите plan. Для возврата: restore -All или restore -Point.'
    )
    foreach ($l in $lines) { Say $l }
}

$Command = 'gui'
if ($args.Count -gt 0) { $Command = ([string]$args[0]).ToLowerInvariant() }

$Opt = @{}
$Pos = @()
$valueOptions = @('tier', 'package', 'preset', 'serial', 'point', 'lang', 'dns', 'address', 'code', 'connect', 'install', 'id', 'apk', 'cnpkg', 'category', 'perm', 'path', 'import', 'mode', 'out', 'text', 'action', 'hz', 'days', 'aodmode', 'module')
for ($i = 1; $i -lt $args.Count; $i++) {
    $a = [string]$args[$i]
    if ($a -match '^-([A-Za-z]+)(?::(.+))?$') {
        $name = $Matches[1].ToLowerInvariant()
        if ($Matches[2]) {
            $Opt[$name] = $Matches[2]
        } elseif ($valueOptions -contains $name) {
            if ($i + 1 -lt $args.Count) { $Opt[$name] = [string]$args[++$i] }
        } else {
            $Opt[$name] = $true
        }
    } else {
        $Pos += $a
    }
}
$script:Opt = $Opt
$script:OptSerial = $Opt['serial']

function Has-Opt {
    param([string]$Name)
    return $script:Opt.ContainsKey($Name.ToLowerInvariant())
}

try {
    switch ($Command) {
        'gui' {
            Show-Gui
        }
        'check' {
            Invoke-Check
        }
        'scan' {
            Invoke-Scan -Save | Out-Null
        }
        'plan' {
            $tiers = Split-List $Opt['tier']
            $rec = (Has-Opt 'recommend') -or (-not $tiers -and -not (Has-Opt 'all') -and -not $Opt['package'])
            Invoke-PlanCli -Tiers $tiers -Recommend:$rec -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) -Force:(Has-Opt 'force') -Remove:(Has-Opt 'remove')
        }
        'debloat' {
            $tiers = Split-List $Opt['tier']
            $rec = (Has-Opt 'recommend') -or (-not $tiers -and -not (Has-Opt 'all') -and -not $Opt['package'])
            Invoke-DebloatCli -Tiers $tiers -Recommend:$rec -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) `
                -Freeze:(Has-Opt 'freeze') -Force:(Has-Opt 'force') -Remove:(Has-Opt 'remove') -Apply:(Has-Opt 'apply') -Yes:(Has-Opt 'yes') `
                -Fallback:(-not (Has-Opt 'nofallback'))
        }
        'restore' {
            if (Has-Opt 'point') {
                Restore-ToPoint -Id ([string]$Opt['point'])
            } elseif (Has-Opt 'settings') {
                Restore-SettingsFromJournal
            } elseif (Has-Opt 'list') {
                Show-RestorePoints
            } else {
                Invoke-Restore -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) -Factory:(Has-Opt 'factory')
            }
        }
        'snapshot' {
            Ensure-Device
            $snap = New-RestorePoint -Reason 'manual'
            Ok ('Точка восстановления: ' + $snap.Id)
        }
        'freeze' {
            Invoke-Freeze -Packages $Pos
        }
        'unfreeze' {
            Invoke-Freeze -Packages $Pos -Enable
        }
        'notify' {
            Invoke-NotifyCli -Packages (Split-List $Opt['package']) -Preset ([string]$Opt['preset']) -All3rd:(Has-Opt 'all3rd') -Mute:(Has-Opt 'mute') -GrantOnly:(Has-Opt 'grantonly')
        }
        'battery' {
            Invoke-BatteryCli -Packages (Split-List $Opt['package']) -Preset ([string]$Opt['preset']) -Apply:(Has-Opt 'apply') -Restrict:(Has-Opt 'restrict') -Stop:(Has-Opt 'stop') -Optimize:(Has-Opt 'optimize') -FreezeCached:(Has-Opt 'freezecached') -Timeout60:(Has-Opt 'timeout60') -AutoRefresh:(Has-Opt 'autorefresh')
        }
        'search' {
            Enable-Search
        }
        'power' {
            Disable-PowerAssistant
        }
        'ads' {
            Invoke-Ads -Apply:(Has-Opt 'apply') -Remove:(Has-Opt 'remove')
        }
        'autostart' {
            Invoke-Autostart
        }
        'apkcheck' {
            Invoke-ApkCheckTweak
        }
        'nfc' {
            Invoke-NfcTweak
        }
        'linkwin' {
            Invoke-LinkWindowsTweak
        }
        'roles' {
            Invoke-GoogleRoles
        }
        'deeptesting' {
            Invoke-DeepTestingPrep -Apply:(Has-Opt 'apply')
        }
        'globalize' {
            Invoke-GlobalizePreset -Apply:(Has-Opt 'apply')
        }
        'globalstock' {
            $gsIds = Split-List $Opt['id']
            Invoke-GlobalStockReplace -Apply:(Has-Opt 'apply') -Ids $gsIds
        }
        'wallpapers' {
            Invoke-WallpaperPack -Apply:(Has-Opt 'apply') -Json:(Has-Opt 'json')
        }
        'locale' {
            $langVal = if ($Opt['lang']) { [string]$Opt['lang'] } else { 'ru-RU' }
            Invoke-LocaleCli -Packages (Split-List $Opt['package']) -Lang $langVal -Apply:(Has-Opt 'apply')
        }
        'net' {
            $dnsVal = if ($Opt['dns']) { [string]$Opt['dns'] } else { '' }
            Invoke-NetCli -Dns $dnsVal -DnsOff:(Has-Opt 'dnsoff') -NoScan:(Has-Opt 'noscan') -Apply:(Has-Opt 'apply')
        }
        'pair' {
            Invoke-PairCli -Address ([string]$Opt['address']) -Code ([string]$Opt['code']) -Connect ([string]$Opt['connect'])
        }
        'perms' {
            Invoke-PermsCli -Packages (Split-List $Opt['package']) -Permissions (Split-List $Opt['perm']) -Revoke:(Has-Opt 'revoke') -Apply:(Has-Opt 'apply')
        }
        'post-ota' {
            Invoke-PostOtaCli -Apply:(Has-Opt 'apply')
        }
        'apps' {
            Invoke-AppsCli -Ids (Split-List $Opt['install']) -Category ([string]$Opt['category']) -RefreshPack:(Has-Opt 'refreshpack') -FlashModule:(Has-Opt 'flashmodule') -ForceDownload:(Has-Opt 'force')
        }
        'replace' {
            Invoke-ReplaceCli -Ids (Split-List $Opt['id']) -ApkPath ([string]$Opt['apk']) -CnPkg ([string]$Opt['cnpkg']) -DisableCn:(Has-Opt 'disablecn') -Apply:(Has-Opt 'apply')
        }
        'rootpatch' {
            $noGms = Has-Opt 'nogms'
            $noWear = Has-Opt 'nowearos'
            $noHans = Has-Opt 'noantihans'
            $noDisc = Has-Opt 'nodiscover'
            $noDoze = Has-Opt 'nodoze'
            Invoke-RootPatchCli -Gms:(-not $noGms) -WearOS:(-not $noWear) -AntiHans:(-not $noHans) -Discover:(-not $noDisc) -GlobalDoze:(-not $noDoze) `
                -ExpFeatures:(Has-Opt 'expfeatures') -Desktop:(Has-Opt 'desktop') -Carrier:(Has-Opt 'carrier') `
                -Apply:(Has-Opt 'apply') -Remove:(Has-Opt 'remove') -Status:(Has-Opt 'status')
        }
        'reboot' {
            $mode = if (Has-Opt 'full') { 'full' } else { 'soft' }
            Invoke-SoftReboot -Mode $mode
        }
        'circle' {
            Show-CircleInfo
        }
        'pluskey' {
            $pkAct = if ($Opt['action']) { [string]$Opt['action'] } elseif ($Pos.Count -gt 0) { [string]$Pos[0] } else { 'status' }
            $pkMode = if ($Opt['mode']) { [string]$Opt['mode'] } else { 'getevent' }
            Invoke-PlusKeyCli -Action $pkAct -Mode $pkMode
        }
        'edgelight' {
            $elAct = if ($Opt['action']) { [string]$Opt['action'] } elseif ($Pos.Count -gt 0) { [string]$Pos[0] } else { 'status' }
            Invoke-EdgeLightCli -Action $elAct -Packages (Split-List $Opt['package'])
        }
        'apksources' {
            if (Has-Opt 'import') { Import-UserApkFolder -Path ([string]$Opt['import']) | Out-Null }
            elseif (Has-Opt 'refresh') { [void](Update-GlobalPackIndex) }
            else { Show-ApkSources }
        }
        'shelf' {
            $mode = if ($Opt['mode']) { [string]$Opt['mode'] } else { 'status' }
            Invoke-ShelfCli -Mode $mode -Apply:(Has-Opt 'apply')
        }
        'globalsearch' {
            $mode = if ($Opt['mode']) { [string]$Opt['mode'] } else { 'status' }
            Invoke-GlobalSearchCli -Mode $mode -Apply:(Has-Opt 'apply')
        }
        'leftovers' {
            Invoke-LeftoversCli -AsJson:(Has-Opt 'json')
        }
        'pushboost' {
            $aodM = if ($Opt['aodmode'] -in @('important', 'all')) { [string]$Opt['aodmode'] } else { 'important' }
            Invoke-CnPushBoost -Apply:(Has-Opt 'apply') -GmsOnly:(Has-Opt 'gmsonly') -ThirdOnly:(Has-Opt 'thirdonly') -NoGms:(Has-Opt 'nogms') -NoFreezer:(Has-Opt 'nofreezer') -AodWhitelist:(Has-Opt 'aodwhitelist') -AodMode $aodM -AodOnly:(Has-Opt 'aodonly')
        }
        'vivo' {
            $vAct = if ($Opt['action']) { [string]$Opt['action'] } elseif ($Pos.Count -gt 0) { [string]$Pos[0] } else { 'autostart' }
            Invoke-VivoQuickScreen -Action $vAct
        }
        'gms' {
            Enable-Gms
        }
        'install' {
            $p = Split-List $Opt['path']
            if ($p.Count -gt 0) { Install-Apks -Paths $p } else { Install-Apks }
        }
        'transfer' {
            if ($Opt['import']) {
                $planOnly = Has-Opt 'plan'
                if ($planOnly) {
                    Ensure-Device
                    $pl = Get-TransferImportPlan -BundleDir ([string]$Opt['import']) -TargetSerial $script:Serial
                    foreach ($r in $pl.Plan) { Say ('  [' + $r.Action + '] ' + $r.Package + ' :: ' + $r.Reason) }
                } else {
                    Ensure-Device
                    [void](Import-TransferBundle -BundleDir ([string]$Opt['import']) -TargetSerial $script:Serial -RestoreRootData:(Has-Opt 'restoredata') -AcceptedRootRisk:(Has-Opt 'acceptrisk'))
                }
            } else {
                Ensure-Device
                $m = if ($Opt['mode']) { [string]$Opt['mode'] } else { 'rootless' }
                $cands = @(Get-TransferCandidateApps -Serial $script:Serial -IncludePlayStore:(Has-Opt 'includeplay'))
                if (Has-Opt 'export') {
                    $pkgs = @($cands | ForEach-Object { $_.Package })
                    [void](Export-TransferBundle -Serial $script:Serial -Packages $pkgs -Mode $m -AcceptedRootRisk:(Has-Opt 'acceptrisk') -IncludeObb:(-not (Has-Opt 'noobb')) -BundleDir ([string]$Opt['out']))
                } else {
                    Head ('Кандидаты для переноса (' + $cands.Count + ')')
                    foreach ($c in $cands) { Say ('  ' + $c.Package + '  [' + $c.SourceText + ']  ' + $c.Title) }
                }
            }
        }
        'preset' {
            if ($Opt['import']) {
                [void](Import-UserPreset -Path ([string]$Opt['import']) -Apply:(Has-Opt 'apply'))
            } else {
                Head 'Доступные профили (profiles/*.json)'
                $ps = @(Get-UserPresets)
                if ($ps.Count -eq 0) { Say '  Профилей пока нет.' }
                foreach ($pr in $ps) { Say ('  ' + $pr.Name + ' (' + $pr.Packages.Count + ' pkg) -> ' + $pr.FileName) }
            }
        }
        'bg' {
            Head 'Активные фоновые сервисы и процессы'
            foreach ($b in (Get-RunningBgServices)) {
                $pkgCol = if ($b.Package.Length -ge 38) { $b.Package + '  ' } else { $b.Package.PadRight(38) }
                Say ('  ' + $pkgCol + ('svc:' + $b.ServiceCount).PadRight(8) + ('ram:' + $b.MemoryMb + 'MB').PadRight(12) + $b.Sample)
            }
        }
        'type' {
            $t = [string]$Opt['text']
            if (-not $t -and $Pos.Count -gt 0) { $t = ($Pos -join ' ') }
            [void](Send-DeviceText -Text $t -PressEnter:(Has-Opt 'enter'))
            Ok 'Текст отправлен'
        }
        'screenshot' {
            [void](Save-DeviceScreenshot -OutputPath ([string]$Opt['out']))
        }
        'update' {
            [void](Invoke-UpdateCheckCli -Download:(Has-Opt 'download'))
        }
        'analyze' {
            $ap = [string]$Opt['path']
            if (-not $ap -and $Pos.Count -gt 0) { $ap = [string]$Pos[0] }
            $inf = Inspect-LocalApk -Path $ap
            Head ('Анализ APK: ' + $inf.FileName)
            Say ('  Пакет:     ' + $inf.PackageName + ' (v' + $inf.VersionName + ', code ' + $inf.VersionCode + ')')
            Say ('  SDK/Split: min=' + $inf.MinSdk + ' target=' + $inf.TargetSdk + ' splits=' + $inf.SplitCount)
            Say ('  Подпись:   ' + (T $inf.SignatureInfo))
            Say ('  SHA-256:   ' + $inf.FileSha256)
            Say ('  Статус:    ' + (T $inf.DeviceStatus))
            if ($inf.DangerousPerms.Count -gt 0) { Warn ('  Опасные права: ' + ($inf.DangerousPerms -join ', ')) }
            else { Ok '  Опасных разрешений не найдено.' }
        }
        'mediabackup' {
            [void](Invoke-MediaBackup -OutputDir ([string]$Opt['out']))
        }
        'display' {
            $act = if ($Opt['action']) { [string]$Opt['action'] } else { 'status' }
            $hzV = if ($Opt['hz']) { [string]$Opt['hz'] } else { 'auto' }
            Invoke-DisplayTweaks -Action $act -Hz $hzV
        }
        'unlockprep' {
            if (Has-Opt 'aiprompt') {
                $pr = Get-AiUnlockPrompt
                try { $pr | Set-Clipboard -ErrorAction SilentlyContinue } catch { }
                Say $pr
                break
            }
            $u = Get-MultiVendorUnlockStatus
            Head ('Подготовка к разблокировке: ' + $u.Profile.Family + ' ' + $u.Profile.Model)
            $oemTxt = if ($u.OemAllowed) { $u.OemAllowed } else { (T 'н/д') }
            Say ('  Загрузчик: ' + (T $u.BootState) + ' | OEM Unlock: ' + $oemTxt)
            if ($u.Verdict) { Say ('  Вердикт:   ' + (T $u.Verdict)) }
            Say ('  ' + (T $u.BrandRule))
            foreach ($s in $u.Services) { Say ('  ' + $s.Package.PadRight(32) + (T $s.Status)) }
            Say ('  Гайд: ' + $u.GuideUrl)
        }
        'smartads' {
            [void](Invoke-SmartAdCleaner -Apply:(Has-Opt 'apply') -MuteChannels:((Has-Opt 'mutechannels') -or (Has-Opt 'apply')) -UiAuto:(Has-Opt 'uiauto'))
        }
        'shizuku' {
            [void](Invoke-ShizukuManage -Install:(Has-Opt 'install') -Start:(Has-Opt 'start') -Open:(Has-Opt 'open') -Stellar:(Has-Opt 'stellar'))
        }
        'unused' {
            $daysLim = if ($Opt['days']) { [int]$Opt['days'] } else { 0 }
            $list = @(Get-AppUsageStats -MinDaysUnused $daysLim -IncludeSystem:(Has-Opt 'all'))
            Head ((T 'Последнее использование приложений: ') + $list.Count)
            foreach ($u in @($list | Select-Object -First 60)) {
                $pkgCol = if ($u.Package.Length -ge 38) { $u.Package + '  ' } else { $u.Package.PadRight(38) }
                Say ('  ' + $pkgCol + $u.LastUsedText.PadRight(28) + ('cnt:' + $u.LaunchCount).PadRight(9) + $u.Title)
            }
        }
        'wear' {
            Show-WearInfo
        }
        'colorgoogle' {
            $cgAct = if ($Opt['action']) { [string]$Opt['action'] } elseif ($Pos.Count -gt 0) { [string]$Pos[0] } else { 'status' }
            Invoke-ColorGoogleCli -Action $cgAct -Force:(Has-Opt 'force')
        }
        'root' {
            if (Has-Opt 'aiprompt') {
                $prR = Get-AiRootPrompt
                try { $prR | Set-Clipboard -ErrorAction SilentlyContinue } catch { }
                Say $prR
            } else {
                Show-RootInfo
            }
        }
        'unlock' {
            Show-UnlockInfo
        }
        'romwatch' {
            $raw = @()
            if ($args.Count -gt 1) { $raw = @($args[1..($args.Count - 1)]) }
            Invoke-RomWatch -Arguments $raw
        }
        'report' {
            [void](New-Report)
        }
        'support' {
            [void](New-SupportBundle -Package $Opt['package'])
        }
        'share' {
            Invoke-QuickShare -NoOpen:(Has-Opt 'noopen')
        }
        'caps' {
            [void](Invoke-CapabilityReport -Json:(Has-Opt 'json'))
        }
        'modguard' {
            $mgAction = if ($Opt['action']) { [string]$Opt['action'] } else { 'status' }
            Invoke-Modguard -Action $mgAction -Module ([string]$Opt['module'])
        }
        default {
            Show-Help
        }
    }
} catch {
    Write-Ui ('Ошибка: ' + $_.Exception.Message) 'bad'
    exit 1
}

if ($env:OP16_DUMP_MISSING -and (Get-Lang) -eq 'en') {
    $miss = @(Get-MissingMessages)
    if ($miss.Count -gt 0) {
        Write-Host ''
        Write-Host '--- not translated ---'
        foreach ($m in $miss) {
            Write-Host ('[src] ' + $m)
            Write-Host ('[out] ' + (T $m))
        }
    }
}
