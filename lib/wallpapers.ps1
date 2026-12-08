function Get-WallpaperCatalogItems {
    $all = @(Get-AppCatalog)
    if (-not $all -or $all.Count -eq 0) { return @() }
    return @($all | Where-Object { [string]$_.group -eq 'wallpapers' -and [string]$_.source_type -ne 'web_guide' })
}

function Get-WallpaperCnPackages {
    return @('com.oplus.themestore', 'com.heytap.themestore', 'com.heytap.pictorial')
}

function Invoke-WallpaperPack {
    param([switch]$Apply, [switch]$Json)
    Ensure-Device
    $items = Get-WallpaperCatalogItems
    $cn = Get-WallpaperCnPackages
    if ($Json) {
        $plan = @()
        foreach ($it in $items) { $plan += [pscustomobject]@{ action = 'install'; package = [string]$it.package; title = [string]$it.title } }
        foreach ($p in $cn) { $plan += [pscustomobject]@{ action = 'disable'; package = [string]$p; title = '' } }
        ConvertTo-Json -InputObject $plan -Depth 4
        return
    }
    Head 'Обои: каталог приложений + замена китайского магазина'
    if (-not $items -or $items.Count -eq 0) { Warn 'В каталоге нет приложений обоев.'; return }
    foreach ($it in $items) { Say ('  Установить: ' + $it.title + ' (' + $it.package + ')') }
    foreach ($p in $cn) { Say ('  Отключить CN: ' + $p) }
    if (-not $Apply) { Say '  Это dry-run. Добавьте -Apply, чтобы установить и отключить CN-магазин.'; return }
    $okCount = 0
    foreach ($it in $items) {
        try {
            $f = Get-CatalogFile -Item $it
            if (-not $f) { Warn ('  ' + $it.title + ': не удалось скачать'); continue }
            $r = Install-LocalApkFile -ApkPath $f
            if ($r) { $okCount++; Ok ('  ' + $it.title + ': установлено') } else { Warn ('  ' + $it.title + ': установка не удалась') }
        } catch {
            Warn ('  ' + $it.title + ': ' + $_.Exception.Message)
        }
    }
    [void](Invoke-PackageToggleBatch -Packages $cn -Action 'Disable' -Reason 'wallpapers' -Note 'Заменено каталогом обоев (WallFlow/Muzei)')
    Ok ('Готово: установлено ' + $okCount + ' из ' + $items.Count + '; китайский магазин/лента отключены.')
}
