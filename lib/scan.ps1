# scan.ps1 - чтение состояния телефона и построение таблицы пакетов.

function Invoke-Scan {
    param(
        [switch]$Quiet,
        [switch]$Save
    )
    if (-not $script:Serial) { Select-Device | Out-Null }
    Assert-OwnerProfile

    if (-not $Quiet) { Write-Ui 'Читаю свойства телефона…' 'info' }
    $props = Get-PropMap
    $profile = Get-DeviceProfile -Props $props
    $script:DeviceProfile = $profile

    if (-not $Quiet) { Write-Ui 'Читаю списки пакетов…' 'info' }
    $installed = Get-PackageSet
    $system    = Get-PackageSet @('-s', '-u')
    $disabled  = Get-PackageSet @('-d')
    $paths     = Get-PackagePaths
    $launch    = Get-Launchable

    if (-not $Quiet) { Write-Ui 'Читаю разрешения уведомлений…' 'info' }
    $perm = Get-NotificationPermissions
    if (-not $Quiet) { Write-Ui 'Читаю каналы уведомлений…' 'info' }
    $channels = Get-NotificationChannels

    if (-not $Quiet) { Write-Ui 'Проверяю роли и клавиатуру…' 'info' }
    $keep = Get-KeepMap -Props $props -Launch $launch
    $power = Get-PowerBinding

    $csv = @(Get-CsvRows)
    $csvMap = @{}
    foreach ($r in $csv) { if ($r.package) { $csvMap[$r.package] = $r } }

    $all = @{}
    foreach ($p in $installed.Keys) { $all[$p] = $true }
    foreach ($p in $system.Keys)    { $all[$p] = $true }
    foreach ($p in $csvMap.Keys)    { $all[$p] = $true }
    foreach ($p in $launch.Keys)    { $all[$p] = $true }
    foreach ($p in $paths.Keys)     { $all[$p] = $true }

    if (-not $Quiet) { Write-Ui ('Пакетов в анализе: ' + $all.Count + '. Читаю названия…') 'info' }
    $names = Get-AppNames -Packages @($all.Keys) -Props $props

    $rows = [ordered]@{}
    foreach ($p in ($all.Keys | Sort-Object)) {
        $csvRow = $csvMap[$p]
        $factoryPath = $paths[$p]
        $optional = $false
        if ($csvRow) { $optional = $true }
        if ($script:CleanPackages.ContainsKey($p)) { $optional = $true }
        if ($factoryPath -and $factoryPath -match '^/my_preload/del-app/' -and -not $system.ContainsKey($p)) { $optional = $true }

        $name = $p
        if ($names.ContainsKey($p) -and $names[$p]) { $name = $names[$p] }
        elseif ($csvRow -and $csvRow.note) { $name = $csvRow.note }
        elseif ($script:CleanPackages.ContainsKey($p)) { $name = $script:CleanPackages[$p] }

        $tier = ''
        $recommend = '0'
        $note = ''
        if ($csvRow) {
            $tier = [string]$csvRow.tier
            if ($csvRow.PSObject.Properties['recommend']) { $recommend = [string]$csvRow.recommend }
            $note = [string]$csvRow.note
        } elseif ($script:CleanPackages.ContainsKey($p)) {
            $tier = '2'
            $recommend = '1'
            $note = $script:CleanPackages[$p]
        }

        $rows[$p] = [pscustomobject]@{
            Package    = $p
            Name       = $name
            System     = $system.ContainsKey($p)
            Installed  = $installed.ContainsKey($p)
            Disabled   = $disabled.ContainsKey($p)
            Factory    = $factoryPath
            Launchable = $launch.ContainsKey($p)
            Keep       = $keep[$p]
            Optional   = $optional
            Tier       = $tier
            Recommend  = $recommend
            Note       = $note
            Grant      = $perm[$p]
            Cats       = $(if ($channels.ContainsKey($p)) { $channels[$p] } else { @{} })
            Power      = $(if ($p -eq 'com.heytap.speechassist') { $power } else { $null })
        }
    }

    $script:ScanRows = $rows
    $script:ScanProps = $props

    if ($Save) {
        $file = Join-Path $script:ReportsDir ('scan-' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.json')
        $export = @($rows.Values | Select-Object Package, Name, System, Installed, Disabled, Factory, Launchable, Keep, Optional, Tier, Recommend, Grant, Note)
        ($export | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $file -Encoding UTF8
        Ok ('Снимок сохранён: ' + $file)
    }

    if (-not $Quiet) {
        $total = $rows.Count
        $inst = @($rows.Values | Where-Object Installed).Count
        $opt = @($rows.Values | Where-Object Optional).Count
        $fac = @($rows.Values | Where-Object { $_.Factory }).Count
        Say ''
        Say ('  Модель: ' + $props['ro.product.model'] + '   Сборка: ' + $props['ro.build.display.id'])
        Say ('  Android: ' + $props['ro.build.version.release'] + '   Ядро: ' + (Invoke-Sh 'uname -r').Trim())
        Write-DeviceProfile $profile
        Say ('  Пакетов: ' + $total + '   В профиле: ' + $inst + '   Заводских: ' + $fac + '   Кандидатов: ' + $opt)
    }
    return $rows
}
