# device.ps1 - определение модели, прошивки, региона и уровня поддержки.
# Работает на любом Android: уровень зависит от семейства и прошивки.

$script:TestedModels = @{
    'PYB110' = 'OnePlus 16'
    'V2405A' = 'vivo X200 Pro'
}

# Особенности конкретных сборок: пакет, который нельзя трогать, и причина.
$script:DeviceQuirks = @(
    [pscustomobject]@{
        Model   = '^PYB110$'
        Build   = '17\.0\.1\.201'
        Package = 'com.heytap.pictorial'
        Reason  = 'На этой сборке ColorOS отклоняет удаление журнала обоев'
    }
)

$script:OplusHardBlock = @{
    'com.android.launcher'   = 'Рабочий стол'
    'com.coloros.launcher'   = 'Рабочий стол ColorOS'
    'com.oplus.launcher'     = 'Рабочий стол OPlus'
    'com.heytap.launcher'    = 'Рабочий стол HeyTap'
    'com.coloros.safecenter' = 'Центр безопасности ColorOS'
}

# Пакеты Xiaomi, которые нельзя трогать ни при каких условиях.
$script:XiaomiHardBlock = @{
    'com.miui.securitycenter'         = 'Центр безопасности: без него нет управления приложениями и батареей'
    'com.miui.securitycore'            = 'Ядро безопасности: второе пространство и клоны приложений'
    'com.miui.securityadd'             = 'Дополнение безопасности: известны бутлупы'
    'com.lbe.security.miui'            = 'Менеджер разрешений: приложения падают при запросе прав'
    'com.miui.home'                    = 'Рабочий стол: жесты и недавние приложения ломаются'
    'com.miui.powerkeeper'             = 'Управление батареей: без него ломается фоновая работа'
    'com.xiaomi.powerchecker'          = 'Нужен для работы PowerKeeper'
    'com.xiaomi.xmsf'                  = 'Xiaomi Service Framework: ломается половина системных приложений'
    'com.xiaomi.xmsfkeeper'            = 'Хранитель сервисного фреймворка'
    'com.xiaomi.account'               = 'Аккаунт Xiaomi: риск потерять доступ к телефону'
    'com.xiaomi.finddevice'            = 'Поиск устройства: ломает сброс и вход в аккаунт'
    'com.miui.micloudsync'             = 'Ядро синхронизации облака Xiaomi'
    'com.miui.guardprovider'           = 'Проверка устанавливаемых приложений: установка APK ломается'
    'com.miui.global.packageinstaller' = 'Установщик пакетов: без него не ставятся приложения'
    'com.miui.core'                    = 'Общий код MIUI: ломает поиск в настройках'
    'com.miui.core.internal.services'  = 'Службы ядра MIUI'
    'com.miui.system'                  = 'Системный пакет MIUI'
    'com.miui.rom'                     = 'Пакет прошивки MIUI'
    'com.miui.notification'            = 'Системные уведомления MIUI'
    'com.miui.accessibility'           = 'Специальные возможности MIUI'
    'com.miui.autoui.ext'              = 'Расширение системного интерфейса'
    'com.miui.miwallpaper'             = 'Служба обоев: без неё чёрный экран и долгая загрузка'
    'com.android.updater'              = 'Обновление системы: известны бутлупы даже при заморозке'
    'com.xiaomi.discover'              = 'Обновление системных приложений'
    'com.android.thememanager'         = 'Темы: ломает выбор обоев и мелодий'
    'com.google.android.setupwizard'   = 'Мастер настройки: риск бутлупа после сброса'
    'com.android.provision'            = 'Мастер настройки'
    'com.google.android.partnersetup'  = 'Мастер настройки'
    'com.xiaomi.phone'                 = 'Телефония Xiaomi'
    'com.xiaomi.incallui'              = 'Экран вызова'
    'com.xiaomi.bluetooth'             = 'Bluetooth Xiaomi'
}

$script:XiaomiHardBlockPatterns = @(
    '\.overlay$',
    '^com\.miui\.systemui',
    '^com\.miui\.settings\.rro',
    '^com\.miui\.permissioncontroller',
    '^com\.miui\.safetycenter',
    '^com\.miui\.phone\.carriers',
    '^com\.miui\.miwallpaper',
    '^com\.xiaomi\.phone',
    '^com\.xiaomi\.bluetooth'
)

# Пакеты vivo / iQOO (OriginOS / FuntouchOS), которые нельзя трогать ни при каких условиях.
$script:VivoHardBlock = @{
    'com.bbk.launcher2'          = 'Рабочий стол OriginOS / FuntouchOS'
    'com.iqoo.secure'            = 'iManager (центр безопасности и управления приложениями vivo)'
    'com.vivo.permissionmanager' = 'Менеджер разрешений и автозапуска vivo'
    'com.vivo.pem'               = 'Системный менеджер энергопотребления vivo: отключение ломает батарею и GMS'
    'com.vivo.abe'               = 'Системный движок фонового поведения vivo'
    'com.bbk.account'            = 'Аккаунт vivo'
    'com.vivo.findphone'         = 'Поиск устройства vivo'
    'com.bbk.updater'            = 'Системное обновление vivo'
    'com.vivo.safecenter'        = 'Центр безопасности vivo'
    'com.vivo.daemonService'     = 'Системный сервис vivo'
    'com.vivo.pushservice'       = 'Служба push-уведомлений vivo'
    'com.vivo.setupwizard'       = 'Мастер первоначальной настройки vivo'
    'com.vivo.systemuiplugin'    = 'Плагин системного интерфейса OriginOS (шторка и уведомления)'
    'com.vivo.faceunlock'        = 'Разблокировка по лицу vivo'
    'com.vivo.faceui'            = 'Интерфейс распознавания лица vivo'
    'com.bbk.facewake'           = 'Пробуждение по лицу vivo'
    'com.vivo.fingerprint'       = 'Сканер отпечатков пальцев vivo'
    'com.vivo.fingerprintui'     = 'Интерфейс сканера отпечатков vivo'
    'com.vivo.fingerprintvit'    = 'Сервис биометрии отпечатков vivo'
    'com.vivo.nfcbaseapp'        = 'Системная служба NFC vivo (отключение ломает бесконтактную оплату)'
    'com.vivo.seservice'         = 'Служба Secure Element (NFC / ключи) vivo'
    'com.vivo.doubleinstance'    = 'Клонирование приложений vivo'
    'com.vivo.xspace'            = 'Скрытое пространство XSpace vivo'
    'com.iqoo.powersaving'       = 'Системное энергосбережение vivo / iQOO'
    'com.bbk.SuperPowerSave'     = 'Режим суперэнергосбережения vivo'
    'com.vivo.devicepower'       = 'Служба питания устройства vivo'
    'com.vivo.telephonyapp'      = 'Телефония и звонки vivo'
    'com.vivo.recents'           = 'Экран недавних приложений OriginOS'
    'com.vivo.upslide'           = 'Центр управления (свайп) OriginOS'
    'com.vivo.frameworkui'       = 'Системные компоненты интерфейса vivo'
    'com.vivo.basemanager'       = 'Базовый менеджер системы vivo'
    'com.vivo.epm'               = 'Системный монитор исключений vivo'
    'com.vivo.sps'               = 'Системная служба питания vivo (SPS)'
    'com.vivo.secime.service'    = 'Защищённая клавиатура ввода паролей vivo'
    'com.vivo.alphacamera'       = 'Системная камера vivo'
    'com.vivo.nightpearl'        = 'Подсветка и индикация экрана/AOD vivo (NightPearl)'
}

$script:VivoHardBlockPatterns = @(
    '\.overlay$',
    '^android\.overlay\.vivoresrro',
    '^com\.vivo\.fingerprint',
    '^com\.vivo\.faceunlock',
    '^com\.vivo\.connbase\.sysui'
)

function Get-DeviceProfile {
    param($Props)
    if (-not $Props) { $Props = Get-PropMap }

    $model       = [string]$Props['ro.product.model']
    $device      = [string]$Props['ro.product.device']
    $build       = [string]$Props['ro.build.display.id']
    $android     = [string]$Props['ro.build.version.release']
    $sdk         = [string]$Props['ro.build.version.sdk']
    $fingerprint = [string]$Props['ro.build.fingerprint']
    $incremental = [string]$Props['ro.build.version.incremental']

    $oplusRom = [string]$Props['ro.build.version.oplusrom']
    if (-not $oplusRom) { $oplusRom = [string]$Props['ro.build.version.opporom'] }
    if (-not $oplusRom) { $oplusRom = [string]$Props['ro.build.version.realmeui'] }
    $oneUiRaw = [string]$Props['ro.build.version.oneui']

    $miOsName = [string]$Props['ro.mi.os.version.name']
    $miOsCode = [string]$Props['ro.mi.os.version.code']
    $miuiName = [string]$Props['ro.miui.ui.version.name']
    $miRegion = [string]$Props['ro.miui.build.region']

    $vivoDisplay  = [string]$Props['ro.vivo.os.build.display.id']
    $vivoOsVer    = [string]$Props['ro.vivo.os.version']
    $vivoRomVer   = [string]$Props['ro.vivo.rom.version']
    $vivoOverseas = ([string]$Props['ro.vivo.product.overseas']).Trim().ToLowerInvariant()

    $brandText = (@(
        [string]$Props['ro.product.brand'],
        [string]$Props['ro.product.manufacturer'],
        $fingerprint,
        $build
    ) | Where-Object { $_ }) -join ' '

    $family = 'Другое'
    if ($brandText -match '(?i)oneplus') { $family = 'OnePlus' }
    elseif ($brandText -match '(?i)realme') { $family = 'realme' }
    elseif ($brandText -match '(?i)oppo|heytap') { $family = 'OPPO' }
    elseif ($brandText -match '(?i)xiaomi|redmi|poco') { $family = 'Xiaomi' }
    elseif ($brandText -match '(?i)google|pixel') { $family = 'Google Pixel' }
    elseif ($brandText -match '(?i)samsung') { $family = 'Samsung' }
    elseif ($brandText -match '(?i)vivo|iqoo') { $family = 'vivo / iQOO' }
    elseif ($brandText -match '(?i)nothing') { $family = 'Nothing' }
    elseif ($brandText -match '(?i)honor') { $family = 'Honor' }
    elseif ($brandText -match '(?i)motorola') { $family = 'Motorola' }

    $romFamily = 'aosp'
    $romName = ''
    $romVersion = ''
    if ($oplusRom) {
        $romFamily = 'coloros'
        $r = $oplusRom.Trim()
        if ($r -match '^(.*?)\s+([\d.].*)$') {
            $romName = $Matches[1].Trim()
            $romVersion = $Matches[2].Trim()
        } else {
            $romName = $r
        }
    } elseif ($miOsName) {
        $romFamily = 'hyperos'
        $romName = 'HyperOS'
        $romVersion = ($miOsName -replace '^OS', '')
        if (-not $romVersion) { $romVersion = $miOsCode }
    } elseif ($miuiName) {
        $romFamily = 'miui'
        $romName = 'MIUI'
        $romVersion = $miuiName
    } elseif ($oneUiRaw -match '^\d+$' -and [int]$oneUiRaw -gt 0) {
        $romFamily = 'oneui'
        $romName = 'One UI'
        $vNum = [int]$oneUiRaw
        $romVersion = ([string][int][Math]::Floor($vNum / 10000)) + '.' + ([string][int][Math]::Floor(($vNum % 10000) / 100))
    } elseif ($vivoDisplay -or $vivoOsVer -or $vivoRomVer -or $family -eq 'vivo / iQOO') {
        if ($vivoDisplay -match '(?i)originos' -or ($vivoOverseas -eq 'no' -and $family -eq 'vivo / iQOO')) {
            $romFamily = 'originos'
            $romName = 'OriginOS'
            if ($vivoDisplay -match '(?i)originos\s+(.+)$') {
                $romVersion = $Matches[1].Trim()
            } elseif ($vivoOsVer) {
                $romVersion = $vivoOsVer
            }
        } else {
            $romFamily = 'funtouchos'
            $romName = 'Funtouch OS'
            if ($vivoDisplay -match '([\d.]+)') {
                $romVersion = $Matches[1]
            } elseif ($vivoOsVer) {
                $romVersion = $vivoOsVer
            } elseif ($vivoRomVer) {
                $romVersion = $vivoRomVer
            }
        }
    }

    $customHint = ($build + ' ' + $fingerprint + ' ' + $incremental) -match
                  '(?i)lineage|crdroid|pixelos|evolution|aosp|arrow|rising|havoc|paranoid|derp'
    if ($customHint) { $romFamily = 'custom' }

    # Регион прошивки: у Xiaomi, ColorOS/OxygenOS, vivo/OriginOS и Samsung CSC определяем автоматически.
    $region = ''
    if ($miRegion) { $region = $miRegion.ToLowerInvariant() }
    elseif ($build -match '\(CN\d+\)' -or $fingerprint -match '(?i)/CN') { $region = 'cn' }
    elseif ($incremental -match '(?i)CN[A-Z]{2}$') { $region = 'cn' }
    elseif ($vivoOverseas -eq 'no') { $region = 'cn' }
    elseif ($vivoOverseas -eq 'yes') { $region = 'global' }
    elseif ($family -eq 'vivo / iQOO' -and $build -match '^PD\d+_A_') { $region = 'cn' }
    elseif ($Props['ro.csc.sales_code']) { $region = ([string]$Props['ro.csc.sales_code']).Trim().ToLowerInvariant() }
    elseif ($Props['ro.vendor.oplus.regionmark']) { $region = ([string]$Props['ro.vendor.oplus.regionmark']).Trim().ToLowerInvariant() }
    elseif ($Props['ro.oplus.pipeline_key']) { $region = ([string]$Props['ro.oplus.pipeline_key']).Trim().ToLowerInvariant() }
    $isCn = ($region -eq 'cn')

    if ($customHint) {
        $level = 'custom'
        $levelLabel = 'Кастомная прошивка'
        $detail = 'Работают анализ, APK, отчёт и запасные команды. Экраны ColorOS могут отсутствовать.'
    } elseif ($script:TestedModels.ContainsKey($model)) {
        $level = 'tested'
        $levelLabel = 'Проверено'
        $detail = 'Полная поддержка: списки и экраны проверены на этой модели.'
    } elseif ($romFamily -eq 'coloros') {
        $level = 'compatible'
        $levelLabel = 'Совместимо'
        $detail = 'Списки ColorOS применимы. Экраны уведомлений и батареи могут отличаться — проверяйте результат.'
    } elseif ($romFamily -in @('hyperos', 'miui')) {
        $level = 'compatible'
        $levelLabel = 'Совместимо'
        $detail = 'Списки HyperOS/MIUI применимы. Экраны и автозапуск могут отличаться — проверяйте результат. Функции ColorOS недоступны.'
    } elseif ($romFamily -eq 'oneui') {
        $level = 'compatible'
        $levelLabel = 'Совместимо'
        $detail = 'One UI распознана: работают умная рекламорезка (AppCloud/Knox), уведомления, неиспользуемые приложения, перенос и APK.'
    } elseif ($romFamily -in @('originos', 'funtouchos')) {
        $level = 'compatible'
        $levelLabel = 'Совместимо'
        $detail = 'OriginOS / FuntouchOS распознана: работают уведомления, батарея, автозапуск, Пуш-буст (вкл. AOD), умная рекламорезка и APK.'
    } else {
        $level = 'unknown'
        $levelLabel = 'Не проверено'
        $detail = 'Прошивка не распознана. Анализ и установка APK безопасны, очистку делайте вручную.'
    }

    return [pscustomobject]@{
        Model       = $model
        Device      = $device
        Family      = $family
        Build       = $build
        Android     = $android
        Sdk         = $sdk
        Rom         = $oplusRom
        RomFamily   = $romFamily
        RomName     = $romName
        RomVersion  = $romVersion
        Region      = $region
        IsCn        = $isCn
        IsXiaomi    = ($romFamily -in @('hyperos', 'miui'))
        IsVivo      = ($romFamily -in @('originos', 'funtouchos'))
        Fingerprint = $fingerprint
        IsColorOs   = ($romFamily -eq 'coloros')
        IsTested    = ($level -eq 'tested')
        Level       = $level
        LevelLabel  = $levelLabel
        Detail      = $detail
        CsvFamily   = $(if ($romFamily -eq 'coloros') { 'oplus' } elseif ($romFamily -in @('hyperos', 'miui')) { 'xiaomi' } elseif ($romFamily -in @('originos', 'funtouchos')) { 'vivo' } else { '' })
    }
}

function Format-DeviceProfile {
    param($Profile)
    if (-not $Profile) { return '' }
    $parts = New-Object System.Collections.Generic.List[string]
    if ($Profile.Family -and $Profile.Family -ne 'Другое') { $parts.Add($Profile.Family) }
    if ($Profile.Model) { $parts.Add($Profile.Model) }
    if ($Profile.RomName) {
        $rom = ($Profile.RomName + ' ' + $Profile.RomVersion).Trim()
        if ($Profile.Region) { $rom += ' (' + $Profile.Region.ToUpperInvariant() + ')' }
        $parts.Add($rom)
    }
    if ($Profile.Android) { $parts.Add('Android ' + $Profile.Android) }
    return ($parts -join ' · ')
}

function Get-FeatureSupport {
    param($Profile)
    $f = [ordered]@{
        Debloat       = $true
        Notifications = $false
        Battery       = $false
        PowerButton   = $false
        SearchDots    = $false
        Ads           = $false
        Autostart     = $false
        Gms           = $true
        Wear          = $true
    }
    if (-not $Profile) { return $f }
    switch ($Profile.RomFamily) {
        'coloros' {
            $f.Notifications = $true
            $f.Battery = $true
            $f.PowerButton = $true
            $f.SearchDots = $true
            $f.Ads = $true
        }
        'hyperos' {
            $f.Notifications = $true
            $f.Battery = $true
            $f.Ads = $true
            $f.Autostart = $true
        }
        'miui' {
            $f.Notifications = $true
            $f.Battery = $true
            $f.Ads = $true
            $f.Autostart = $true
        }
        'oneui' {
            $f.Notifications = $true
            $f.Ads = $true
        }
        'originos' {
            $f.Notifications = $true
            $f.Battery = $true
            $f.Ads = $true
            $f.Autostart = $true
        }
        'funtouchos' {
            $f.Notifications = $true
            $f.Battery = $true
            $f.Ads = $true
            $f.Autostart = $true
        }
    }
    return $f
}

function Get-FamilyHardBlock {
    param($Profile)
    $map = @{}
    if (-not $Profile) { return $map }
    if ($Profile.RomFamily -eq 'coloros' -or $Profile.Family -in @('OnePlus', 'OPPO', 'realme')) {
        foreach ($kv in $script:OplusHardBlock.GetEnumerator()) { $map[$kv.Key] = $kv.Value }
    }
    if ($Profile.RomFamily -in @('hyperos', 'miui')) {
        foreach ($kv in $script:XiaomiHardBlock.GetEnumerator()) { $map[$kv.Key] = $kv.Value }
    }
    if ($Profile.RomFamily -eq 'oneui' -or $Profile.Family -eq 'Samsung') {
        foreach ($k in @('com.sec.android.app.launcher', 'com.samsung.android.incallui', 'com.samsung.android.dialer', 'com.samsung.android.messaging', 'com.samsung.android.honeyboard', 'com.sec.android.app.myfiles', 'com.samsung.knox.securefolder')) {
            $map[$k] = 'Системный компонент Samsung One UI: защита от случайного отключения'
        }
    }
    if ($Profile.IsVivo -or $Profile.Family -eq 'vivo / iQOO') {
        foreach ($kv in $script:VivoHardBlock.GetEnumerator()) { $map[$kv.Key] = $kv.Value }
    }
    return $map
}

function Get-FamilyHardBlockPatterns {
    param($Profile)
    if (-not $Profile) { return @() }
    if ($Profile.RomFamily -in @('hyperos', 'miui')) { return $script:XiaomiHardBlockPatterns }
    if ($Profile.IsVivo -or $Profile.Family -eq 'vivo / iQOO') { return $script:VivoHardBlockPatterns }
    return @()
}

function Get-DeviceQuirks {
    param($Profile)
    $list = New-Object System.Collections.Generic.List[object]
    if (-not $Profile) { return $list.ToArray() }
    foreach ($q in $script:DeviceQuirks) {
        if ($Profile.Model -notmatch $q.Model) { continue }
        if ($q.Build -and $Profile.Build -notmatch $q.Build) { continue }
        $list.Add($q)
    }
    return $list.ToArray()
}

function Get-OplusFeatureXml {
    $paths = @(
        '/my_region/etc/extension/com.oplus.oplus-feature.xml',
        '/my_product/etc/extension/com.oplus.oplus-feature.xml',
        '/my_heytap/etc/extension/com.oplus.oplus-feature.xml',
        '/system/etc/extension/com.oplus.oplus-feature.xml',
        '/system_ext/etc/extension/com.oplus.oplus-feature.xml'
    )
    foreach ($path in $paths) {
        $xml = Invoke-Sh ('cat ' + $path + ' 2>/dev/null || true') -AllowFail
        if ($xml -and $xml -match 'oplus\.software\.') { return $xml }
    }
    return ''
}

function Get-GkiKernelInfo {
    param([string]$Kernel)
    $k = [string]$Kernel
    if ($k -match '^(\d+\.\d+)(?:\.\d+)?-android(\d+)') {
        return [pscustomobject]@{
            IsGki      = $true
            AndroidVer = $Matches[2]
            KernelVer  = $Matches[1]
            Label      = ('Android ' + $Matches[2] + ' / GKI ' + $Matches[1])
            ShortLabel = ('GKI Android ' + $Matches[2] + ' (' + $Matches[1] + ')')
        }
    }
    if ($k -match 'android(\d+)-(\d+\.\d+)') {
        return [pscustomobject]@{
            IsGki      = $true
            AndroidVer = $Matches[1]
            KernelVer  = $Matches[2]
            Label      = ('Android ' + $Matches[1] + ' / GKI ' + $Matches[2])
            ShortLabel = ('GKI Android ' + $Matches[1] + ' (' + $Matches[2] + ')')
        }
    }
    return [pscustomobject]@{ IsGki = $false; AndroidVer = ''; KernelVer = ''; Label = ''; ShortLabel = '' }
}

function Write-DeviceProfile {
    param($Profile)
    if (-not $Profile) { return }
    Say ('  Устройство: ' + (Format-DeviceProfile $Profile))
    switch ($Profile.Level) {
        'tested'     { Ok ('  Поддержка: ' + $Profile.LevelLabel + ' — ' + $Profile.Detail) }
        'compatible' { Say ('  Поддержка: ' + $Profile.LevelLabel + ' — ' + $Profile.Detail) }
        default      { Warn ('  Поддержка: ' + $Profile.LevelLabel + ' — ' + $Profile.Detail) }
    }
}
