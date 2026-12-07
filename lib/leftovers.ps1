# leftovers.ps1 - честный отчёт: что китайское ещё активно, где пользователь это видит и чем заменить.

function Get-CnAlternatives {
    $file = Get-ConfigFile 'cn-alternatives.json'
    $list = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $file)) { return $list.ToArray() }
    try {
        $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($a in @($j.alternatives)) { $list.Add($a) }
    } catch {
        Warn ('Не удалось прочитать cn-alternatives.json: ' + $_.Exception.Message)
    }
    return $list.ToArray()
}

function Get-LeftoverReport {
    param($Rows = $null)
    if (-not $Rows) { $Rows = $script:ScanRows }
    if (-not $Rows) { $Rows = Invoke-Scan -Quiet }
    $alt = @{}
    foreach ($a in (Get-CnAlternatives)) { $alt[[string]$a.package] = $a }

    # Пакеты, которые тулкит уже заменил на глобальные 1:1 — это НЕ китайщина.
    $globalized = @{}
    if (Get-Command Get-GlobalStockReplacements -ErrorAction SilentlyContinue) {
        try {
            $profile = if ($script:DeviceProfile) { $script:DeviceProfile } else { Get-DeviceProfile }
            foreach ($x in (Get-GlobalStockReplacements -Profile $profile)) {
                if ($x.CnPkg) { $globalized[[string]$x.CnPkg] = $true }
            }
        } catch { }
    }

    $cnRx = '^(com\.heytap\.|com\.oplus\.|com\.coloros\.|com\.oppo\.|com\.nearme\.|com\.redteamobile\.|com\.tick\.)'
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($row in $Rows.Values) {
        if (-not $row.Installed) { continue }
        if ($row.Disabled) { continue }
        if ([string]$row.Package -notmatch $cnRx) { continue }
        if ($script:StaticKeep.ContainsKey($row.Package)) { continue }
        if ($globalized.ContainsKey([string]$row.Package)) { continue }
        $a = $alt[$row.Package]
        if (-not $a -and -not $row.Launchable) { continue }
        $verdict = if ($a) { [string]$a.verdict } else { 'unknown' }
        $items.Add([pscustomobject]@{
            Package      = [string]$row.Package
            Name         = [string]$row.Name
            Verdict      = $verdict
            Visible      = if ($a) { [string]$a.visible } else { 'Рабочий стол' }
            Alternative  = if ($a) { [string]$a.alternative } else { '' }
            System       = [bool]$row.System
            Preload      = [bool]$row.Preload
            Launchable   = [bool]$row.Launchable
        })
    }
    return @($items | Sort-Object @{ Expression = { switch ($_.Verdict) { 'replace' { 0 } 'disable' { 1 } 'keep' { 2 } default { 3 } } } }, Package)
}

function Invoke-LeftoversCli {
    param([switch]$AsJson)
    Ensure-Device
    $rows = Invoke-Scan -Quiet
    $items = @(Get-LeftoverReport -Rows $rows)

    if ($AsJson) {
        $json = if ($items.Count -eq 1) { ($items[0] | ConvertTo-Json -Depth 4) } else { ($items | ConvertTo-Json -Depth 4) }
        if (-not $json) { $json = '[]' }
        Write-Output ($json -replace '^\s+', '')
        return
    }

    Head 'Что китайское ещё активно'
    if ($items.Count -eq 0) {
        Ok 'Активных китайских пакетов из известных списков не осталось.'
        return
    }
    $replace = @($items | Where-Object { $_.Verdict -eq 'replace' })
    $disable = @($items | Where-Object { $_.Verdict -eq 'disable' })
    $keep = @($items | Where-Object { $_.Verdict -eq 'keep' })
    $unknown = @($items | Where-Object { $_.Verdict -eq 'unknown' })

    Say ('  Всего активных CN-пакетов: ' + $items.Count + '   Заменить: ' + $replace.Count + '   Отключить: ' + $disable.Count + '   Оставить (нужны): ' + $keep.Count + '   Неизвестно: ' + $unknown.Count)
    Say ''
    if ($replace.Count -gt 0) {
        Say '  === МОЖНО ЗАМЕНИТЬ ==='
        foreach ($x in $replace) {
            Say ('   • ' + $x.Package.PadRight(40) + $x.Name)
            Say ('       видно: ' + $x.Visible)
            Say ('       замена: ' + $x.Alternative)
        }
        Say ''
    }
    if ($disable.Count -gt 0) {
        Say '  === МОЖНО ВЫКЛЮЧИТЬ (фон/телеметрия) ==='
        foreach ($x in $disable) { Say ('   • ' + $x.Package.PadRight(40) + $x.Name) }
        Say '     Отключить: .\toolkit.ps1 debloat -Package <pkg> -Apply'
        Say ''
    }
    if ($keep.Count -gt 0) {
        Say '  === НУЖНЫ ДЛЯ РАБОТЫ (не трогаем) ==='
        foreach ($x in $keep) { Say ('   • ' + $x.Package.PadRight(40) + $x.Name) }
        Say ''
    }
    if ($unknown.Count -gt 0) {
        Say '  === НЕТ ДАННЫХ (проверьте вручную) ==='
        foreach ($x in $unknown) { Say ('   • ' + $x.Package.PadRight(40) + $x.Name + '  [' + $(if ($x.Launchable) { 'видно на рабочем столе' } else { 'фон' }) + ']') }
        Say '     Добавьте запись в config\cn-alternatives.json, чтобы здесь появилась подсказка.'
        Say ''
    }
    Say '  JSON-отчёт: .\toolkit.ps1 leftovers -Json'
}
