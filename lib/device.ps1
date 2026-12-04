# device.ps1 - определение модели, прошивки и уровня поддержки.
# Работает на любом Android: уровень зависит от семейства и прошивки.

$script:TestedModels = @{
    'PYB110' = 'OnePlus 16'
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

    $rom = [string]$Props['ro.build.version.oplusrom']
    if (-not $rom) { $rom = [string]$Props['ro.build.version.opporom'] }
    if (-not $rom) { $rom = [string]$Props['ro.build.version.realmeui'] }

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

    $romName = ''
    $romVersion = ''
    if ($rom) {
        $rom = $rom.Trim()
        if ($rom -match '^(.*?)\s+([\d.].*)$') {
            $romName = $Matches[1].Trim()
            $romVersion = $Matches[2].Trim()
        } else {
            $romName = $rom
        }
    }

    $isColorOs = ($romName -match '(?i)coloros|oxygenos|realme\s*ui') -or
                 ($rom -match '(?i)coloros|oxygenos|realme\s*ui')

    $customHint = ($build + ' ' + $fingerprint + ' ' + $incremental) -match
                  '(?i)lineage|crdroid|pixelos|evolution|aosp|arrow|rising|havoc|paranoid|derp'

    if ($customHint) {
        $level = 'custom'
        $levelLabel = 'Кастомная прошивка'
        $detail = 'Работают анализ, APK, отчёт и запасные команды. Экраны ColorOS могут отсутствовать.'
    } elseif ($script:TestedModels.ContainsKey($model)) {
        $level = 'tested'
        $levelLabel = 'Проверено'
        $detail = 'Полная поддержка: списки и экраны проверены на этой модели.'
    } elseif ($isColorOs -or ($family -ne 'Другое' -and $rom)) {
        $level = 'compatible'
        $levelLabel = 'Совместимо'
        $detail = 'Списки ColorOS применимы. Экраны уведомлений и батареи могут отличаться — проверяйте результат.'
    } else {
        $level = 'unknown'
        $levelLabel = 'Не проверено'
        $detail = 'Модель не проверена. Анализ и установка APK безопасны, очистку делайте вручную.'
    }

    return [pscustomobject]@{
        Model       = $model
        Device      = $device
        Family      = $family
        Build       = $build
        Android     = $android
        Sdk         = $sdk
        Rom         = $rom
        RomName     = $romName
        RomVersion  = $romVersion
        Fingerprint = $fingerprint
        IsColorOs   = $isColorOs
        IsTested    = ($level -eq 'tested')
        Level       = $level
        LevelLabel  = $levelLabel
        Detail      = $detail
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
        $parts.Add($rom)
    }
    if ($Profile.Android) { $parts.Add('Android ' + $Profile.Android) }
    return ($parts -join ' · ')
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
