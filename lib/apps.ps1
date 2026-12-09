# apps.ps1 - каталог приложений, динамическая загрузка без хардкода и замена CN -> Global.

function Get-ApkSources {
    $default = @(
        [pscustomobject]@{ id = 'user_folder'; kind = 'local'; priority = 0; enabled = $true; path = 'data/user-apks' }
        [pscustomobject]@{ id = 'cache'; kind = 'local'; priority = 1; enabled = $true; path = 'data/apk-cache' }
        [pscustomobject]@{ id = 'globalizer'; kind = 'global_pack'; priority = 2; enabled = $true; index_url = 'https://raw.githubusercontent.com/Tsifrokayf/ColorOS-Globalizer/main/docs/global_apks_index.json'; mirror = 'https://github.com/Tsifrokayf/ColorOS-Globalizer/releases/download/v17.0.1.203' }
        [pscustomobject]@{ id = 'fdroid'; kind = 'fdroid'; priority = 3; enabled = $true }
        [pscustomobject]@{ id = 'github'; kind = 'github'; priority = 3; enabled = $true }
        [pscustomobject]@{ id = 'direct'; kind = 'direct'; priority = 4; enabled = $true }
    )
    $file = Get-ConfigFile 'apk-sources.json'
    if (-not (Test-Path -LiteralPath $file)) { return $default }
    try {
        $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($s in @($j.sources)) {
            if (-not $s.id) { continue }
            $list.Add($s)
        }
        if ($list.Count -eq 0) { return $default }
        return @($list | Sort-Object priority)
    } catch {
        Warn ('Не удалось прочитать apk-sources.json: ' + $_.Exception.Message)
        return $default
    }
}

function Get-ApkSource([string]$Id) {
    foreach ($s in (Get-ApkSources)) { if ([string]$s.id -eq $Id) { return $s } }
    return $null
}

function Get-GlobalPackSource {
    $s = Get-ApkSource 'globalizer'
    if ($s) { return $s }
    foreach ($x in (Get-ApkSources)) { if ([string]$x.kind -eq 'global_pack') { return $x } }
    return $null
}

function Get-ApkCacheIndexPath {
    return (Join-Path $script:DataDir 'apk-cache.json')
}

function Get-ApkCacheIndex {
    $file = Get-ApkCacheIndexPath
    $map = @{}
    if (-not (Test-Path -LiteralPath $file)) { return $map }
    try {
        $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($p in $j.PSObject.Properties) { $map[$p.Name] = [string]$p.Value }
    } catch { }
    return $map
}

function Save-ApkCacheIndex([hashtable]$Map) {
    $file = Get-ApkCacheIndexPath
    try {
        $obj = [ordered]@{}
        foreach ($k in ($Map.Keys | Sort-Object)) { $obj[$k] = [string]$Map[$k] }
        ($obj | ConvertTo-Json -Depth 3) | Set-Content -LiteralPath $file -Encoding UTF8
    } catch { }
}

function Get-SourceLocalDir {
    param($Source)
    $rel = [string]$Source.path
    if (-not $rel) { return $null }
    $dir = if ([IO.Path]::IsPathRooted($rel)) { $rel } else { Join-Path $script:Root $rel }
    return $dir
}

function Find-ApkInFolder {
    param([string]$Dir, [string]$Package)
    if (-not $Dir -or -not (Test-Path -LiteralPath $Dir)) { return $null }
    if (-not $Package) { return $null }
    foreach ($f in @(Get-ChildItem -LiteralPath $Dir -Filter '*.apk' -File -Recurse -ErrorAction SilentlyContinue)) {
        if ($f.Name -like ('*' + $Package + '*')) { return $f.FullName }
    }
    return $null
}

function Import-UserApkFolder {
    param([string]$Path)
    if (-not $Path) { throw 'Укажите папку с APK.' }
    if (-not (Test-Path -LiteralPath $Path)) { throw ('Папка не найдена: ' + $Path) }
    $cacheDir = Join-Path $script:Root 'data\apk-cache'
    if (-not (Test-Path -LiteralPath $cacheDir)) { New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null }
    $map = Get-ApkCacheIndex
    $copied = 0
    foreach ($f in @(Get-ChildItem -LiteralPath $Path -Filter '*.apk' -File -Recurse -ErrorAction SilentlyContinue)) {
        $dst = Join-Path $cacheDir $f.Name
        if (-not (Test-Path -LiteralPath $dst)) {
            Copy-Item -LiteralPath $f.FullName -Destination $dst -Force
            $copied++
        }
        $key = $f.BaseName
        $map[$key] = $dst
    }
    Save-ApkCacheIndex $map
    Ok ('Импортировано APK: ' + $copied + '; всего в кэше: ' + $map.Count)
    return $map
}

function Get-LocalApkPath {
    param([string]$Package, [string]$FileName)
    foreach ($id in @('user_folder', 'cache')) {
        $src = Get-ApkSource $id
        if (-not $src -or -not [bool]$src.enabled) { continue }
        $dir = Get-SourceLocalDir $src
        if ($FileName) {
            $direct = Join-Path $dir $FileName
            if ((Test-Path -LiteralPath $direct) -and (Get-Item -LiteralPath $direct).Length -gt 1024) { return $direct }
        }
        $hit = Find-ApkInFolder -Dir $dir -Package $Package
        if ($hit) { return $hit }
    }
    return $null
}

function Get-DownloadsDir {
    $dir = Join-Path $script:DataDir 'downloads'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-ApkCacheDir {
    $dir = Join-Path $script:Root 'data\apk-cache'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-IconsDir {
    $dir = Join-Path $script:DataDir 'icons'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-CatalogText {
    param($Item, [string]$Field = 'title')
    if (-not $Item) { return '' }
    $lang = if (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) { Get-Lang } else { 'ru' }
    if ($lang -eq 'en') {
        $enProp = $Field + '_en'
        if ($Item.PSObject.Properties[$enProp] -and [string]$Item.$enProp) {
            return [string]$Item.$enProp
        }
        $val = [string]$Item.$Field
        if ($val -and (Get-Command -Name 'T' -ErrorAction SilentlyContinue)) { return (T $val) }
        return $val
    }
    return [string]$Item.$Field
}

function Get-CatalogGroups {
    $list = New-Object System.Collections.Generic.List[object]
    $file = Get-ConfigFile 'catalog.json'
    if (Test-Path -LiteralPath $file) {
        try {
            $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($g in @($j.groups)) { $list.Add($g) }
        } catch { }
    }
    $extraIdx = Join-Path $script:DataDir 'global-pack-index.json'
    if (Test-Path -LiteralPath $extraIdx) {
        $list.Add([pscustomobject]@{ id = 'global_pack'; title = 'Global Pack ColorOS (288 APK)'; title_en = 'Global Pack ColorOS (288 APKs)' })
    }
    if ($list.Count -eq 0) {
        $list.Add([pscustomobject]@{ id = 'foss'; title = 'FOSS'; title_en = 'FOSS' })
        $list.Add([pscustomobject]@{ id = 'global'; title = 'Global'; title_en = 'Global' })
        $list.Add([pscustomobject]@{ id = 'root'; title = 'Root'; title_en = 'Root' })
    }
    return $list.ToArray()
}

function New-CatalogBadgeBitmap {
    param([string]$Title, [string]$Group = 'system', [int]$Size = 24)
    $bmp = New-Object System.Drawing.Bitmap($Size, $Size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $palette = @{
        'stores'      = '#10B981'
        'vpn'         = '#6366F1'
        'internet'    = '#0284C7'
        'media'       = '#E11D48'
        'files'       = '#D97706'
        'office'      = '#7C3AED'
        'system'      = '#0F766E'
        'global'      = '#2563EB'
        'global_pack' = '#475569'
        'root'        = '#DC2626'
        'F-Droid'     = '#1976D2'
        'IzzyOnDroid' = '#F59E0B'
        'GitHub'      = '#0F766E'
    }
    $hex = if ($palette.ContainsKey($Group)) { $palette[$Group] } else { '#10B981' }
    $c = [System.Drawing.ColorTranslator]::FromHtml($hex)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $r = [int]([Math]::Max(4, [Math]::Round($Size * 0.24)))
    $w = $Size - 1; $h = $Size - 1
    $path.AddArc(0, 0, $r * 2, $r * 2, 180, 90)
    $path.AddArc($w - $r * 2, 0, $r * 2, $r * 2, 270, 90)
    $path.AddArc($w - $r * 2, $h - $r * 2, $r * 2, $r * 2, 0, 90)
    $path.AddArc(0, $h - $r * 2, $r * 2, $r * 2, 90, 90)
    $path.CloseFigure()
    $br = New-Object System.Drawing.SolidBrush($c)
    $g.FillPath($br, $path)
    $br.Dispose(); $path.Dispose()
    $clean = ([string]$Title).Trim()
    $letter = if ($clean.Length -gt 0) { $clean.Substring(0, 1).ToUpperInvariant() } else { 'A' }
    $fontSz = [float][Math]::Max(8, [Math]::Round($Size * 0.45))
    $f = New-Object System.Drawing.Font('Segoe UI', $fontSz, [System.Drawing.FontStyle]::Bold)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $g.DrawString($letter, $f, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF(0, 0, $Size, $Size)), $sf)
    $f.Dispose(); $sf.Dispose(); $g.Dispose()
    return $bmp
}

function Get-CatalogAppIcon {
    param($Item, [switch]$AllowDownload, [int]$Size = 24)
    $id = ([string]$Item.id) -replace '[^A-Za-z0-9_-]', '_'
    if (-not $id) { $id = 'app' }
    $iconUrl = [string]$Item.icon_url
    $urlHash = if ($iconUrl) { Get-ShortHash $iconUrl } else { 'none' }
    $iconDir = Get-IconsDir
    $pngPath = Join-Path $iconDir ($id + '_' + $urlHash + '.png')
    if (-not (Test-Path -LiteralPath $pngPath) -and $AllowDownload -and $iconUrl) {
        try {
            try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
            $tmp = $pngPath + '.part'
            Invoke-WebRequest -Uri $iconUrl -OutFile $tmp -UseBasicParsing -TimeoutSec 3 -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
            if ((Test-Path -LiteralPath $tmp) -and (Get-Item -LiteralPath $tmp).Length -gt 100) {
                Move-Item -LiteralPath $tmp -Destination $pngPath -Force
            } else {
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            }
        } catch { }
    }
    if (Test-Path -LiteralPath $pngPath) {
        try {
            $bytes = [IO.File]::ReadAllBytes($pngPath)
            $ms = New-Object IO.MemoryStream(, $bytes)
            $src = [System.Drawing.Image]::FromStream($ms)
            $bmp = New-Object System.Drawing.Bitmap($Size, $Size)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $g.DrawImage($src, 0, 0, $Size, $Size)
            $g.Dispose(); $src.Dispose(); $ms.Dispose()
            return $bmp
        } catch { }
    }
    return (New-CatalogBadgeBitmap -Title ([string]$Item.title) -Group ([string]$Item.group) -Size $Size)
}

function Get-ApkPreviewIcon {
    <#
    .SYNOPSIS
      Возвращает мини-иконку приложения: PNG-иконку лаунчера из локального .apk (если доступен) или цветной бейдж.
    #>
    param(
        [string]$Title = '',
        [string]$Package = '',
        [string]$ApkPath = '',
        [string]$Group = 'system',
        [int]$Size = 22
    )
    if ($ApkPath -and (Test-Path -LiteralPath $ApkPath -PathType Leaf)) {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
            $zip = [System.IO.Compression.ZipFile]::OpenRead($ApkPath)
            try {
                $best = $zip.Entries |
                    Where-Object {
                        ($_.FullName -match '^res/(mipmap|drawable)[^/]*/(ic_launcher(_round|_foreground)?|app_icon|icon)\.png$') -and
                        ($_.FullName -notmatch 'background|placeholder')
                    } |
                    Sort-Object -Property @{ Expression = {
                        if ($_.FullName -match 'xxxhdpi') { 5 }
                        elseif ($_.FullName -match 'xxhdpi') { 4 }
                        elseif ($_.FullName -match 'xhdpi') { 3 }
                        elseif ($_.FullName -match 'hdpi') { 2 }
                        else { 1 }
                    }; Descending = $true }, @{ Expression = 'Length'; Descending = $true } |
                    Select-Object -First 1
                if ($best -and $best.Length -gt 64 -and $best.Length -lt 2097152) {
                    $zs = $best.Open()
                    $ms = New-Object IO.MemoryStream
                    $zs.CopyTo($ms)
                    $zs.Dispose()
                    $ms.Position = 0
                    $src = [System.Drawing.Image]::FromStream($ms)
                    $bmp = New-Object System.Drawing.Bitmap($Size, $Size)
                    $g = [System.Drawing.Graphics]::FromImage($bmp)
                    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
                    $g.DrawImage($src, 0, 0, $Size, $Size)
                    $g.Dispose(); $src.Dispose(); $ms.Dispose()
                    return $bmp
                }
            } finally {
                $zip.Dispose()
            }
        } catch { }
    }
    $badgeTitle = if ($Title) { $Title } elseif ($Package) { $Package } else { 'A' }
    $grpPalette = @('stores', 'vpn', 'internet', 'media', 'files', 'office', 'system', 'global')
    $idx = ([Math]::Abs(($Package + $badgeTitle).GetHashCode())) % $grpPalette.Count
    $pickGrp = if ($Group -and $Group -ne 'system') { $Group } else { $grpPalette[$idx] }
    return (New-CatalogBadgeBitmap -Title $badgeTitle -Group $pickGrp -Size $Size)
}

function Get-AppCatalog {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $file = Get-ConfigFile 'catalog.json'
    if (Test-Path -LiteralPath $file) {
        try {
            $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($it in @($j.items)) {
                if (-not $it.PSObject.Properties['group']) { Add-Member -InputObject $it -NotePropertyName 'group' -NotePropertyValue $(if ($it.category -eq 'global') { 'global' } elseif ($it.category -eq 'root_tool') { 'root' } else { 'system' }) }
                if (-not $it.PSObject.Properties['tags']) { Add-Member -InputObject $it -NotePropertyName 'tags' -NotePropertyValue @([string]$it.category) }
                $list.Add($it)
                if ($it.file) { $seen[[string]$it.file] = $true }
            }
        } catch {
            Warn ('Ошибка чтения catalog.json: ' + $_.Exception.Message)
        }
    }
    $extraIdx = Join-Path $script:DataDir 'global-pack-index.json'
    if (Test-Path -LiteralPath $extraIdx) {
        try {
            $arr = Get-Content -LiteralPath $extraIdx -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($g in @($arr)) {
                $fn = [string]$g.file
                if (-not $fn -or $seen.ContainsKey($fn)) { continue }
                $id = 'pack_' + ([IO.Path]::GetFileNameWithoutExtension($fn) -replace '[^A-Za-z0-9_]+', '_').ToLowerInvariant()
                $list.Add([pscustomobject]@{
                    id           = $id
                    title        = [string]$g.title
                    title_en     = [string]$g.title
                    category     = 'global_pack'
                    group        = 'global_pack'
                    tags         = @('global', 'google', 'pack')
                    package      = [string]$g.package
                    cn_pkg       = [string]$g.cn_pkg
                    safe_keep_cn = ($g.cn_pkg -in @('com.android.contacts', 'com.android.mms'))
                    source_type  = 'globalizer_pack'
                    file         = $fn
                    icon_url     = ''
                    note         = ('Global ColorOS 17 pack (' + $g.size_mb + ' MB, Tsifrokayf/ColorOS-Globalizer)')
                    note_en      = ('Global ColorOS 17 pack (' + $g.size_mb + ' MB, Tsifrokayf/ColorOS-Globalizer)')
                })
                $seen[$fn] = $true
            }
        } catch { }
    }
    return $list.ToArray()
}

function Update-IzzyIndex {
    param([switch]$Force)
    $cache = Join-Path $script:DataDir 'izzy-slim.json'
    if (-not $Force -and (Test-Path -LiteralPath $cache)) {
        $age = ((Get-Date) - (Get-Item -LiteralPath $cache).LastWriteTime).TotalHours
        if ($age -lt 24) {
            return (Get-Content -LiteralPath $cache -Raw -Encoding UTF8 | ConvertFrom-Json)
        }
    }
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem, System.Web.Extensions -ErrorAction SilentlyContinue
    $tmpJar = Join-Path ([IO.Path]::GetTempPath()) ('izzy-' + [Guid]::NewGuid().ToString('N').Substring(0, 6) + '.jar')
    try {
        Invoke-WebRequest -Uri 'https://apt.izzysoft.de/fdroid/repo/index-v1.jar' -OutFile $tmpJar -TimeoutSec 25 -UseBasicParsing -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
        $zip = [System.IO.Compression.ZipFile]::OpenRead($tmpJar)
        try {
            $ent = $zip.GetEntry('index-v1.json')
            if (-not $ent) { throw 'index-v1.json not found in IzzyOnDroid jar' }
            $sr = New-Object IO.StreamReader($ent.Open(), [Text.Encoding]::UTF8)
            $raw = $sr.ReadToEnd()
            $sr.Dispose()
        } finally {
            $zip.Dispose()
        }
        $ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $ser.MaxJsonLength = [int]::MaxValue
        $doc = $ser.DeserializeObject($raw)
        $pkgsMap = $doc['packages']
        $slim = New-Object System.Collections.Generic.List[object]
        foreach ($a in @($doc['apps'])) {
            $pkg = [string]$a['packageName']
            if (-not $pkg -or -not $pkgsMap.ContainsKey($pkg)) { continue }
            $verList = @($pkgsMap[$pkg])
            if ($verList.Count -eq 0) { continue }
            $apkName = [string]$verList[0]['apkName']
            if (-not $apkName) { continue }

            $name = [string]$a['name']
            $sum = [string]$a['summary']
            $iconFile = [string]$a['icon']
            if ($a.ContainsKey('localized') -and $a['localized'] -is [System.Collections.IDictionary]) {
                $loc = if ($a['localized'].ContainsKey('en-US')) { $a['localized']['en-US'] } elseif ($a['localized'].ContainsKey('en')) { $a['localized']['en'] } else { $null }
                if ($loc) {
                    if (-not $name -and $loc['name']) { $name = [string]$loc['name'] }
                    if (-not $sum -and $loc['summary']) { $sum = [string]$loc['summary'] }
                    if (-not $iconFile -and $loc['icon']) { $iconFile = [string]$loc['icon'] }
                }
            }
            if (-not $name) { $name = $pkg }
            $iconUrl = if ($iconFile) {
                if ($iconFile -match '^icon') { 'https://apt.izzysoft.de/fdroid/repo/' + $pkg + '/en-US/' + $iconFile }
                else { 'https://apt.izzysoft.de/fdroid/repo/icons-320/' + $iconFile }
            } else { '' }

            $slim.Add([pscustomobject]@{
                package  = $pkg
                title    = $name
                note     = $sum
                apk      = $apkName
                icon_url = $iconUrl
            })
        }
        $arr = $slim.ToArray()
        [IO.File]::WriteAllText($cache, ($arr | ConvertTo-Json -Depth 4 -Compress), [Text.UTF8Encoding]::new($false))
        return $arr
    } finally {
        if (Test-Path -LiteralPath $tmpJar) { Remove-Item -LiteralPath $tmpJar -Force -ErrorAction SilentlyContinue }
    }
}

function Get-SearchRelevanceScore {
    param([string]$Title, [string]$Pkg, [string]$Note, [string]$Query, [int]$Stars = 0)
    $ql = $Query.ToLowerInvariant()
    $tl = $Title.ToLowerInvariant()
    $pl = $Pkg.ToLowerInvariant()
    $nl = $Note.ToLowerInvariant()
    $sc = 0
    if ($tl -eq $ql -or $pl -eq $ql) { $sc += 200 }
    elseif ($tl.StartsWith($ql) -or $pl.EndsWith('.' + $ql)) { $sc += 110 }
    elseif ($tl -like ('*' + $ql + '*')) { $sc += 65 }
    elseif ($pl -like ('*' + $ql + '*')) { $sc += 45 }
    elseif ($nl -like ('*' + $ql + '*')) { $sc += 15 }
    if ($Stars -gt 0) { $sc += [int][Math]::Min(60, [Math]::Floor([Math]::Log10($Stars + 1) * 14)) }
    return $sc
}

function Invoke-CatalogIconsParallel {
    param(
        [Parameter(Mandatory = $true)][object[]]$Items,
        [int]$MaxWorkers = 6
    )
    $iconDir = Get-IconsDir
    $jobs = New-Object System.Collections.Generic.List[object]
    $seenUrl = @{}
    foreach ($it in $Items) {
        $u = [string]$it.icon_url
        if (-not $u) { continue }
        $id = ([string]$it.id) -replace '[^A-Za-z0-9_-]', '_'
        if (-not $id) { $id = 'app' }
        $pngPath = Join-Path $iconDir ($id + '_' + (Get-ShortHash $u) + '.png')
        if ((Test-Path -LiteralPath $pngPath) -or $seenUrl.ContainsKey($pngPath)) { continue }
        $seenUrl[$pngPath] = $true
        [void]$jobs.Add([pscustomobject]@{ Id = [string]$it.id; Url = $u; Path = $pngPath })
    }
    if ($jobs.Count -eq 0) { return 0 }

    $pool = [runspacefactory]::CreateRunspacePool(1, [Math]::Min($MaxWorkers, $jobs.Count))
    $pool.Open()
    $handles = New-Object System.Collections.Generic.List[object]
    $scriptBody = {
        param($Url, $Dest)
        try {
            try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
            $wc = New-Object System.Net.WebClient
            $wc.Headers.Add('User-Agent', 'Android-CN-To-Global-Toolkit')
            $tmp = $Dest + '.part'
            $wc.DownloadFile($Url, $tmp)
            $wc.Dispose()
            if ((Test-Path -LiteralPath $tmp) -and (Get-Item -LiteralPath $tmp).Length -gt 100) {
                Move-Item -LiteralPath $tmp -Destination $Dest -Force
                return $true
            }
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        } catch { }
        return $false
    }
    try {
        foreach ($j in $jobs) {
            $ps = [powershell]::Create()
            $ps.RunspacePool = $pool
            [void]$ps.AddScript($scriptBody).AddArgument($j.Url).AddArgument($j.Path)
            [void]$handles.Add([pscustomobject]@{ Ps = $ps; Handle = $ps.BeginInvoke() })
        }
        $okCnt = 0
        foreach ($h in $handles) {
            try {
                if ($h.Handle.AsyncWaitHandle.WaitOne(4500)) {
                    $r = $h.Ps.EndInvoke($h.Handle)
                    if ($r -and $r[0] -eq $true) { $okCnt++ }
                }
            } catch { }
            try { $h.Ps.Dispose() } catch { }
        }
        return $okCnt
    } finally {
        try { $pool.Close(); $pool.Dispose() } catch { }
    }
}

function Search-OnlineAppStores {
    param(
        [Parameter(Mandatory = $true)][string]$Query,
        [ValidateSet('all', 'fdroid', 'izzy', 'github', 'global_pack')][string]$Source = 'all'
    )
    $q = $Query.Trim()
    if (-not $q) { return @() }
    $results = New-Object System.Collections.Generic.List[object]

    if ($env:OP16_STORE_MOCK) {
        $mock = $env:OP16_STORE_MOCK | ConvertFrom-Json
        foreach ($m in @($mock)) { $results.Add($m) }
        return $results.ToArray()
    }

    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

    $izCachePath = Join-Path $script:DataDir 'izzy-slim.json'
    $useIzzy = ($Source -in @('all', 'izzy'))
    if ($useIzzy -and -not (Test-Path -LiteralPath $izCachePath)) {
        try { [void](Update-IzzyIndex) } catch { }
    }

    $pool = [runspacefactory]::CreateRunspacePool(1, 3)
    $pool.Open()
    $tasks = New-Object System.Collections.Generic.List[object]

    if ($Source -in @('all', 'fdroid')) {
        $psFd = [powershell]::Create(); $psFd.RunspacePool = $pool
        [void]$psFd.AddScript({
            param($qStr)
            try {
                try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
                $fd = Invoke-RestMethod -Uri ('https://search.f-droid.org/api/search_apps?q=' + [uri]::EscapeDataString($qStr)) -TimeoutSec 8 -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
                return @($fd.apps | Select-Object -First 15)
            } catch { return @() }
        }).AddArgument($q)
        [void]$tasks.Add([pscustomobject]@{ Kind = 'fdroid'; Ps = $psFd; Handle = $psFd.BeginInvoke() })
    }

    if ($useIzzy) {
        $psIz = [powershell]::Create(); $psIz.RunspacePool = $pool
        [void]$psIz.AddScript({
            param($qStr, $cacheFile)
            try {
                if (-not (Test-Path -LiteralPath $cacheFile)) { return @() }
                $raw = Get-Content -LiteralPath $cacheFile -Raw -Encoding UTF8
                $arr = $raw | ConvertFrom-Json
                $ql = $qStr.ToLowerInvariant()
                $hits = New-Object System.Collections.Generic.List[object]
                foreach ($iz in $arr) {
                    $t = [string]$iz.title; $p = [string]$iz.package; $n = [string]$iz.note
                    $hay = ($t + ' ' + $p + ' ' + $n).ToLowerInvariant()
                    if ($hay -like ('*' + $ql + '*')) {
                        $sc = 15
                        if ($t.ToLowerInvariant() -eq $ql -or $p.ToLowerInvariant() -eq $ql) { $sc = 200 }
                        elseif ($t.ToLowerInvariant().StartsWith($ql)) { $sc = 110 }
                        elseif ($t.ToLowerInvariant() -like ('*' + $ql + '*')) { $sc = 65 }
                        elseif ($p.ToLowerInvariant() -like ('*' + $ql + '*')) { $sc = 45 }
                        [void]$hits.Add([pscustomobject]@{ Score = $sc; Item = $iz })
                    }
                }
                return @($hits | Sort-Object Score -Descending | Select-Object -First 18)
            } catch { return @() }
        }).AddArgument($q).AddArgument($izCachePath)
        [void]$tasks.Add([pscustomobject]@{ Kind = 'izzy'; Ps = $psIz; Handle = $psIz.BeginInvoke() })
    }

    if ($Source -in @('all', 'github')) {
        $psGh = [powershell]::Create(); $psGh.RunspacePool = $pool
        [void]$psGh.AddScript({
            param($qStr)
            try {
                try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
                $ghUrl = 'https://api.github.com/search/repositories?q=' + [uri]::EscapeDataString($qStr + ' android apk') + '&sort=stars&order=desc&per_page=10'
                $gh = Invoke-RestMethod -Uri $ghUrl -TimeoutSec 8 -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit'; 'Accept' = 'application/vnd.github+json' }
                return @($gh.items | Where-Object { -not $_.archived })
            } catch { return @() }
        }).AddArgument($q)
        [void]$tasks.Add([pscustomobject]@{ Kind = 'github'; Ps = $psGh; Handle = $psGh.BeginInvoke() })
    }

    try {
        foreach ($tk in $tasks) {
            try {
                if (-not $tk.Handle.AsyncWaitHandle.WaitOne(10000)) { continue }
                $out = $tk.Ps.EndInvoke($tk.Handle)
                switch ($tk.Kind) {
                    'fdroid' {
                        foreach ($a in @($out)) {
                            $pkg = ''
                            if ([string]$a.url -match '/packages/([^/]+)$') { $pkg = $matches[1] }
                            if (-not $pkg) { continue }
                            $sc = Get-SearchRelevanceScore -Title ([string]$a.name) -Pkg $pkg -Note ([string]$a.summary) -Query $q
                            $results.Add([pscustomobject]@{
                                Score        = ($sc + 10)
                                id           = ('fd_' + ($pkg -replace '[^A-Za-z0-9_]', '_'))
                                title        = [string]$a.name
                                title_en     = [string]$a.name
                                category     = 'foss'
                                group        = 'F-Droid'
                                tags         = @('fdroid', 'online')
                                package      = $pkg
                                cn_pkg       = ''
                                safe_keep_cn = $true
                                source_type  = 'fdroid_api'
                                file         = ($pkg + '.apk')
                                icon_url     = [string]$a.icon
                                note         = [string]$a.summary
                                note_en      = [string]$a.summary
                            })
                        }
                    }
                    'izzy' {
                        foreach ($h in @($out)) {
                            $iz = $h.Item
                            $pkg = [string]$iz.package
                            $results.Add([pscustomobject]@{
                                Score        = [int]$h.Score
                                id           = ('iz_' + ($pkg -replace '[^A-Za-z0-9_]', '_'))
                                title        = [string]$iz.title
                                title_en     = [string]$iz.title
                                category     = 'foss'
                                group        = 'IzzyOnDroid'
                                tags         = @('izzyondroid', 'fdroid')
                                package      = $pkg
                                cn_pkg       = ''
                                safe_keep_cn = $true
                                source_type  = 'izzy_direct'
                                url          = ('https://apt.izzysoft.de/fdroid/repo/' + [string]$iz.apk)
                                file         = [string]$iz.apk
                                icon_url     = [string]$iz.icon_url
                                note         = [string]$iz.note
                                note_en      = [string]$iz.note
                            })
                        }
                    }
                    'github' {
                        foreach ($r in @($out)) {
                            $repo = [string]$r.full_name
                            $stars = [int]$r.stargazers_count
                            $desc = $(if ($r.description) { [string]$r.description } else { 'GitHub open-source release' })
                            $sc = Get-SearchRelevanceScore -Title ([string]$r.name) -Pkg $repo -Note $desc -Query $q -Stars $stars
                            $results.Add([pscustomobject]@{
                                Score        = $sc
                                id           = ('gh_' + ($repo -replace '[^A-Za-z0-9_]', '_'))
                                title        = ([string]$r.name + ' (' + $repo + ' ★' + $stars + ')')
                                title_en     = ([string]$r.name + ' (' + $repo + ' ★' + $stars + ')')
                                category     = 'foss'
                                group        = 'GitHub'
                                tags         = @('github', 'online')
                                package      = ''
                                cn_pkg       = ''
                                safe_keep_cn = $true
                                source_type  = 'github_release'
                                repo         = $repo
                                asset_regex  = 'arm64.*\.apk$|\.apk$'
                                file         = (([string]$r.name -replace '[^A-Za-z0-9_.-]', '_') + '.apk')
                                icon_url     = ''
                                note         = $desc
                                note_en      = $desc
                            })
                        }
                    }
                }
            } catch { }
            finally { try { $tk.Ps.Dispose() } catch { } }
        }
    } finally {
        try { $pool.Close(); $pool.Dispose() } catch { }
    }

    if ($Source -in @('all', 'global_pack')) {
        $ql = $q.ToLowerInvariant()
        foreach ($it in (Get-AppCatalog | Where-Object { $_.category -eq 'global_pack' })) {
            $hay = ([string]$it.title + ' ' + [string]$it.package + ' ' + [string]$it.file).ToLowerInvariant()
            if ($hay -like ('*' + $ql + '*')) {
                $it | Add-Member -NotePropertyName 'Score' -NotePropertyValue 30 -Force
                $results.Add($it)
            }
        }
    }

    return @($results | Sort-Object Score -Descending)
}

function Get-ApkIndexStatusPath {
    return (Join-Path $script:DataDir 'apk-index-status.json')
}

function Update-GlobalPackIndex {
    $src = Get-GlobalPackSource
    $dest = Join-Path $script:DataDir 'global-pack-index.json'
    $tmp = $dest + '.part'
    Head 'Обновление индекса Global APK'
    if (-not $src -or -not $src.index_url) {
        Warn 'Источник Global Pack не настроен — замена 1:1 недоступна, останутся FOSS/Google-аналоги и локальные APK.'
        return $false
    }
    $url = [string]$src.index_url
    Say ('  Источник: ' + $url)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec 30 -Headers @{ 'User-Agent' = 'OnePlus16-Toolkit' }
        $raw = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8
        $arr = $raw | ConvertFrom-Json
        if (-not $arr -or @($arr).Count -eq 0) { throw 'Индекс пуст.' }
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        try {
            [ordered]@{
                updated    = (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
                source     = [string]$src.id
                url        = $url
                count      = @($arr).Count
                available  = $true
            } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Get-ApkIndexStatusPath) -Encoding UTF8
        } catch { }
        Ok ('Индекс обновлён: ' + @($arr).Count + ' Global APK (источник: ' + [string]$src.id + ')')
        return $true
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        try {
            [ordered]@{
                updated   = (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
                source    = [string]$src.id
                url       = $url
                available = $false
                error     = $_.Exception.Message
            } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Get-ApkIndexStatusPath) -Encoding UTF8
        } catch { }
        Warn ('Индекс Global Pack недоступен: ' + $_.Exception.Message)
        Warn 'Замена 1:1 будет пропущена, но локальные и FOSS/Google-источники продолжат работать.'
        return $false
    }
}

function Show-ApkSources {
    Head 'Источники APK'
    $null = Get-ApkSources
    foreach ($s in (Get-ApkSources)) {
        $flag = if ([bool]$s.enabled) { '[✓]' } else { '[ ]' }
        $detail = ''
        switch ([string]$s.kind) {
            'local' {
                $dir = Get-SourceLocalDir $s
                $n = 0
                if ($dir -and (Test-Path -LiteralPath $dir)) { $n = @(Get-ChildItem -LiteralPath $dir -Filter '*.apk' -File -Recurse -ErrorAction SilentlyContinue).Count }
                $detail = ('папка: ' + $dir + '  (APK: ' + $n + ')')
            }
            'global_pack' {
                $idx = Join-Path $script:DataDir 'global-pack-index.json'
                $detail = if (Test-Path -LiteralPath $idx) { 'индекс в кэше' } else { 'индекс не скачан' }
            }
            default { $detail = 'онлайн' }
        }
        Say ('  ' + $flag + ' ' + ([string]$s.id).PadRight(12) + ' ' + [string]$s.kind + '  ' + $detail)
    }
    $st = Get-ApkIndexStatusPath
    if (Test-Path -LiteralPath $st) {
        try {
            $j = Get-Content -LiteralPath $st -Raw -Encoding UTF8 | ConvertFrom-Json
            Say ('  Последнее обновление индекса: ' + $j.updated + ' (' + $j.source + ', доступен: ' + $j.available + ')')
        } catch { }
    }
    Say ''
    Say '  Импорт своей папки с APK: .\toolkit.ps1 apksources -Import "D:\apk"'
}

function Resolve-CatalogDownloadUrl {
    param($Item)
    $st = [string]$Item.source_type
    switch ($st) {
        'direct_url' {
            return [string]$Item.url
        }
        'izzy_direct' {
            return [string]$Item.url
        }
        'globalizer_pack' {
            $safeName = [IO.Path]::GetFileName([string]$Item.file)
            $src = Get-GlobalPackSource
            $mirror = if ($src -and $src.mirror) { [string]$src.mirror } else { '' }
            if (-not $mirror) { throw 'Источник Global Pack не настроен (config/apk-sources.json).' }
            return ($mirror + '/' + [uri]::EscapeDataString($safeName))
        }
        'fdroid_api' {
            $pkg = [string]$Item.package
            if (-not $pkg) { throw 'Не указан package name для F-Droid.' }
            try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
            $api = 'https://f-droid.org/api/v1/packages/' + [uri]::EscapeDataString($pkg)
            $info = Invoke-RestMethod -Uri $api -TimeoutSec 20 -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
            $ver = [string]$info.suggestedVersionCode
            if (-not $ver) { $ver = [string](@($info.packages | Select-Object -First 1).versionCode) }
            if (-not $ver) { throw ('F-Droid не вернул versionCode для ' + $pkg) }
            return ('https://f-droid.org/repo/' + $pkg + '_' + $ver + '.apk')
        }
        'github_release' {
            $repo = [string]$Item.repo
            if ($repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { throw ('Некорректный репозиторий: ' + $repo) }
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $headers = @{ 'User-Agent' = 'OnePlus16-Toolkit'; 'Accept' = 'application/vnd.github+json' }
            if ([bool]$Item.include_prerelease) {
                $api = 'https://api.github.com/repos/' + $repo + '/releases?per_page=20'
                $rels = Invoke-RestMethod -Uri $api -TimeoutSec 30 -Headers $headers
                $rels = @($rels)
                $rel = $rels | Where-Object { -not [bool]$_.draft } | Select-Object -First 1
            } else {
                $api = 'https://api.github.com/repos/' + $repo + '/releases/latest'
                $rel = Invoke-RestMethod -Uri $api -TimeoutSec 30 -Headers $headers
            }
            if (-not $rel) { throw ('У ' + $repo + ' нет подходящего релиза.') }
            $rx = [string]$Item.asset_regex
            foreach ($a in @($rel.assets)) {
                if (-not $rx -or ([string]$a.name -match $rx)) {
                    return [string]$a.browser_download_url
                }
            }
            throw ('В последнем релизе ' + $repo + ' не найден подходящий файл.')
        }
        default {
            throw ('Неизвестный тип источника: ' + $st)
        }
    }
}

function Get-CatalogFile {
    param(
        $Item,
        [switch]$ForceDownload
    )
    $safeName = [IO.Path]::GetFileName([string]$Item.file)
    if (-not $safeName) { $safeName = [string]$Item.id + '.apk' }

    $dir = Get-DownloadsDir
    $local = Join-Path $dir $safeName
    $isGithub = ([string]$Item.source_type -eq 'github_release')
    $url = $null

    if ($isGithub) {
        try { $url = Resolve-CatalogDownloadUrl -Item $Item } catch { $url = $null }
        if ($url) {
            $meta = $local + '.source'
            $cachedUrl = if (Test-Path -LiteralPath $meta) { ([string](Get-Content -LiteralPath $meta -Raw)).Trim() } else { '' }
            if (-not $ForceDownload -and (Test-Path -LiteralPath $local) -and (Get-Item -LiteralPath $local).Length -gt 1024 -and $cachedUrl -eq $url) {
                return $local
            }
        }
    }

    if (-not $url) {
        if (-not $ForceDownload) {
            $hit = Get-LocalApkPath -Package ([string]$Item.package) -FileName $safeName
            if ($hit) { return $hit }
        }

        if (-not $ForceDownload -and (Test-Path -LiteralPath $local)) {
            if ((Get-Item -LiteralPath $local).Length -gt 1024) {
                return $local
            }
        }
        $apkDirLocal = Join-Path $script:ApkDir $safeName
        if (-not $ForceDownload -and (Test-Path -LiteralPath $apkDirLocal)) {
            if ((Get-Item -LiteralPath $apkDirLocal).Length -gt 1024) {
                return $apkDirLocal
            }
        }
        $url = Resolve-CatalogDownloadUrl -Item $Item
    }
    Say ('  Скачиваю ' + $Item.title + ': ' + $url)
    $tmp = $local + '.part'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        try {
            Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec 180 -Headers @{ 'User-Agent' = 'OnePlus16-Toolkit' }
        } catch {
            $firstError = $_.Exception.Message
            $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
            if (-not $curl) { throw }
            Say '  Прямая загрузка не удалась, пробую curl…'
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
            & $curl.Source --silent --show-error --location --fail --retry 2 --max-time 180 -A 'OnePlus16-Toolkit' -o $tmp $url
            if ($LASTEXITCODE -ne 0) { throw ('curl: ' + $firstError) }
        }
        if (-not (Test-Path -LiteralPath $tmp) -or (Get-Item -LiteralPath $tmp).Length -le 1024) {
            throw 'Скачанный файл пустой или повреждён.'
        }
        Move-Item -LiteralPath $tmp -Destination $local -Force
        if ($isGithub -and $url) {
            try { Set-Content -LiteralPath ($local + '.source') -Value $url -Encoding ASCII } catch { }
        }
        $cache = Get-ApkCacheDir
        try { Copy-Item -LiteralPath $local -Destination (Join-Path $cache $safeName) -Force } catch { }
        Ok ('  Сохранён: ' + $local)
        return $local
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('Ошибка скачивания ' + $Item.title + ': ' + $_.Exception.Message)
    }
}

function Install-LocalApkFile {
    param([string]$ApkPath, [string]$Serial = '', [switch]$AllowAlreadyNewer)
    $targetSerial = if ($Serial) { $Serial } else { $script:Serial }
    if (-not (Test-Path -LiteralPath $ApkPath)) { throw ('Файл не найден: ' + $ApkPath) }

    $hasRoot = $false
    try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }
    if ($hasRoot) {
        $tmpRoot = '/data/local/tmp/actg_' + ([Guid]::NewGuid().ToString('N').Substring(0, 6)) + '.apk'
        $rootOut = ''
        try {
            Invoke-Adb -Arguments @('-s', $targetSerial, 'push', $ApkPath, $tmpRoot) -Timeout 180 -AllowFail | Out-Null
            $rootOut = Invoke-Adb -Arguments @('-s', $targetSerial, 'shell', ('su -c "pm install -r -d -t ' + $tmpRoot + '"')) -Timeout 240 -AllowFail
            if ($rootOut -match 'Success') { return $true }
            if ($AllowAlreadyNewer -and $rootOut -match 'INSTALL_FAILED_VERSION_DOWNGRADE') { return 'AlreadyNewer' }
        } catch {
        } finally {
            try { Invoke-Adb -Arguments @('-s', $targetSerial, 'shell', ('su -c "rm -f ' + $tmpRoot + '"')) -AllowFail | Out-Null } catch { }
        }
    }

    $out = Invoke-Adb -Arguments @('-s', $targetSerial, 'install', '-r', '-d', $ApkPath) -Timeout 300 -AllowFail
    if ($out -match 'Success') { return $true }
    if ($AllowAlreadyNewer -and $out -match 'INSTALL_FAILED_VERSION_DOWNGRADE') { return 'AlreadyNewer' }
    if ($out -match 'INSTALL_FAILED_DEPRECATED_SDK_VERSION') {
        $out2 = Invoke-Adb -Arguments @('-s', $targetSerial, 'install', '-r', '-d', '--bypass-low-target-sdk-block', $ApkPath) -Timeout 300 -AllowFail
        if ($out2 -match 'Success') { return $true }
        $out = $out2
    }
    if ($out -notmatch 'INSTALL_FAILED_UPDATE_INCOMPATIBLE|INSTALL_FAILED_USER_RESTRICTED|INSTALL_FAILED_VERSION_DOWNGRADE') {
        # Fallback через push в /data/local/tmp/ + pm install — обходит сбои Streamed Install на ряде CN-прошивок
        $tmpRem = '/data/local/tmp/actg_' + ([Guid]::NewGuid().ToString('N').Substring(0, 6)) + '.apk'
        try {
            Invoke-Adb -Arguments @('-s', $targetSerial, 'push', $ApkPath, $tmpRem) -Timeout 180 -AllowFail | Out-Null
            $pmOut = Invoke-Adb -Arguments @('-s', $targetSerial, 'shell', ('pm install -r -d -t "' + $tmpRem + '"')) -Timeout 300 -AllowFail
            if ($pmOut -match 'Success') { return $true }
            if ($AllowAlreadyNewer -and $pmOut -match 'INSTALL_FAILED_VERSION_DOWNGRADE') { return 'AlreadyNewer' }
            if ($pmOut) { $out = $pmOut }
        } finally {
            try { Invoke-Adb -Arguments @('-s', $targetSerial, 'shell', ('rm -f "' + $tmpRem + '"')) -AllowFail | Out-Null } catch { }
        }
    }
    if ($out -match 'Timeout|INSTALL_FAILED_USER_RESTRICTED') {
        throw ((Format-AdbError $out) + ' — проверьте экран телефона: подтвердите «Установить» / «Install Google Services», если появилось окно подтверждения.')
    }
    throw (Format-AdbError $out)
}

function Install-LocalPackageBundle {
    <#
    .SYNOPSIS
      Устанавливает одиночный .apk, папку split-APK или архивный бандл (.apks / .xapk / .zip с .apk и OBB).
    #>
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$Serial = '',
        [switch]$NoDowngrade
    )
    $targetSerial = if ($Serial) { $Serial } else { $script:Serial }
    if (-not (Test-Path -LiteralPath $Path)) { throw ('Путь не найден: ' + $Path) }

    $item = Get-Item -LiteralPath $Path
    if ($item.PSIsContainer) {
        $apks = @(Get-ChildItem -LiteralPath $item.FullName -Filter '*.apk' -File -Recurse | Sort-Object Name)
        if ($apks.Count -eq 0) { throw ('В папке не найдены APK: ' + $Path) }
        if ($apks.Count -eq 1) {
            [void](Install-LocalApkFile -ApkPath $apks[0].FullName -Serial $targetSerial)
            return [pscustomobject]@{ Kind = 'apk'; Parts = 1; Obb = 0 }
        }
        $cmdArgs = @('-s', $targetSerial, 'install-multiple', '-r')
        if (-not $NoDowngrade) { $cmdArgs += '-d' }
        foreach ($p in $apks) { $cmdArgs += $p.FullName }
        $out = Invoke-Adb -Arguments $cmdArgs -Timeout 360 -AllowFail
        if ($out -match 'Success') { return [pscustomobject]@{ Kind = 'split'; Parts = $apks.Count; Obb = 0 } }
        if ($out -match 'Timeout|INSTALL_FAILED_USER_RESTRICTED') {
            throw ((Format-AdbError $out) + ' — проверьте экран телефона: подтвердите «Установить» / «Install Google Services», если появилось окно подтверждения.')
        }
        throw (Format-AdbError $out)
    }

    $ext = $item.Extension.ToLowerInvariant()
    if ($ext -eq '.apk') {
        [void](Install-LocalApkFile -ApkPath $item.FullName -Serial $targetSerial)
        return [pscustomobject]@{ Kind = 'apk'; Parts = 1; Obb = 0 }
    }
    if ($ext -notin @('.apks', '.xapk', '.apkm', '.zip')) {
        throw ('Неподдерживаемый формат пакета: ' + $ext)
    }

    $stage = Join-Path ([IO.Path]::GetTempPath()) ('actg-bundle-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    try {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
            [System.IO.Compression.ZipFile]::ExtractToDirectory($item.FullName, $stage)
        } catch {
            Expand-Archive -LiteralPath $item.FullName -DestinationPath $stage -Force
        }

        $apks = @(Get-ChildItem -LiteralPath $stage -Filter '*.apk' -File -Recurse | Sort-Object Name)
        if ($apks.Count -eq 0) {
            throw ('Внутри архива ' + $item.Name + ' не найдено ни одного .apk файла')
        }
        $cmdArgs = @('-s', $targetSerial, 'install-multiple', '-r')
        if (-not $NoDowngrade) { $cmdArgs += '-d' }
        foreach ($p in $apks) { $cmdArgs += $p.FullName }
        $out = Invoke-Adb -Arguments $cmdArgs -Timeout 420 -AllowFail
        if ($out -notmatch 'Success') {
            throw (Format-AdbError $out)
        }

        $obbCount = 0
        $obbs = @(Get-ChildItem -LiteralPath $stage -Filter '*.obb' -File -Recurse)
        foreach ($obb in $obbs) {
            $pkgDir = $obb.Directory.Name
            if ($pkgDir -match '^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+$') {
                $remoteDir = '/sdcard/Android/obb/' + $pkgDir
                Invoke-Adb -Arguments @('-s', $targetSerial, 'shell', ('mkdir -p ' + $remoteDir)) -AllowFail | Out-Null
                Invoke-Adb -Arguments @('-s', $targetSerial, 'push', $obb.FullName, ($remoteDir + '/' + $obb.Name)) -Timeout 300 -AllowFail | Out-Null
                $obbCount++
            }
        }
        return [pscustomobject]@{ Kind = $ext.TrimStart('.'); Parts = $apks.Count; Obb = $obbCount }
    } finally {
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Resolve-JavaExeForJar {
    param([int]$MinMajor = 21)

    # 1. Подтягиваем актуальный PATH из реестра (важно сразу после MSI-установки Java без перезапуска тулкита)
    try {
        $sysPath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        $usrPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        $curParts = @($env:PATH -split ';' | Where-Object { $_ })
        foreach ($seg in (@($sysPath -split ';') + @($usrPath -split ';'))) {
            $s = ([string]$seg).Trim()
            if ($s -and ($curParts -notcontains $s)) {
                $env:PATH += ';' + $s
                $curParts += $s
            }
        }
    } catch { }

    $candidates = New-Object System.Collections.Generic.List[string]
    $seenDirs = @{}
    function Add-JavaBinDir {
        param([string]$DirPath)
        if (-not $DirPath) { return }
        $d = $DirPath.Trim().TrimEnd('\')
        if (-not $d -or $seenDirs.ContainsKey($d.ToLowerInvariant())) { return }
        if (-not (Test-Path -LiteralPath $d -PathType Container)) { return }
        $seenDirs[$d.ToLowerInvariant()] = $true
        foreach ($exe in @('javaw.exe', 'java.exe')) {
            $full = Join-Path $d $exe
            if (Test-Path -LiteralPath $full -PathType Leaf) { $candidates.Add($full) }
        }
    }

    # 2. Все java(w).exe из обновлённого PATH (не останавливаемся на первой Java 8!)
    foreach ($cmdName in @('javaw.exe', 'java.exe')) {
        try {
            foreach ($c in @(Get-Command $cmdName -All -ErrorAction SilentlyContinue)) {
                if ($c.Source) { Add-JavaBinDir (Split-Path -Parent $c.Source) }
            }
        } catch { }
    }

    # 3. JAVA_HOME и ветки реестра Adoptium / JavaSoft / Microsoft / Zulu
    foreach ($scope in @('Process', 'User', 'Machine')) {
        $jh = [Environment]::GetEnvironmentVariable('JAVA_HOME', $scope)
        if ($jh) { Add-JavaBinDir (Join-Path $jh 'bin') }
    }
    foreach ($regRoot in @(
        'HKLM:\SOFTWARE\Adoptium\JRE',
        'HKLM:\SOFTWARE\Adoptium\JDK',
        'HKLM:\SOFTWARE\Eclipse Foundation\JDK',
        'HKLM:\SOFTWARE\JavaSoft\JDK',
        'HKLM:\SOFTWARE\JavaSoft\Java Runtime Environment',
        'HKLM:\SOFTWARE\Microsoft\JDK',
        'HKLM:\SOFTWARE\Azul Systems\Zulu'
    )) {
        try {
            if (Test-Path -LiteralPath $regRoot) {
                Get-ChildItem -LiteralPath $regRoot -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
                    try {
                        $p = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
                        foreach ($propName in @('JavaHome', 'InstallationPath', 'Path')) {
                            $val = [string]$p.$propName
                            if ($val) { Add-JavaBinDir (Join-Path $val 'bin'); Add-JavaBinDir $val }
                        }
                    } catch { }
                }
            }
        } catch { }
    }

    # 4. Стандартные папки установки (новые версии сверху)
    foreach ($baseDir in @(
        (Join-Path $env:ProgramFiles 'Eclipse Adoptium'),
        (Join-Path $env:ProgramFiles 'Java'),
        (Join-Path $env:ProgramFiles 'Microsoft'),
        (Join-Path $env:ProgramFiles 'Zulu'),
        (Join-Path $env:ProgramFiles 'BellSoft'),
        (Join-Path $env:ProgramFiles 'Amazon Corretto')
    )) {
        if ($baseDir -and (Test-Path -LiteralPath $baseDir -PathType Container)) {
            Get-ChildItem -LiteralPath $baseDir -Directory -ErrorAction SilentlyContinue |
                Sort-Object Name -Descending | ForEach-Object { Add-JavaBinDir (Join-Path $_.FullName 'bin') }
        }
    }

    # 5. Проверяем версии без NativeCommandError (сначала файл release, затем ProcessStartInfo)
    $bestMatch = $null
    $highestOld = 0
    $checkedBins = @{}
    foreach ($exePath in $candidates) {
        $binDir = Split-Path -Parent $exePath
        $key = $binDir.ToLowerInvariant()
        if ($checkedBins.ContainsKey($key)) { continue }
        $checkedBins[$key] = $true

        $javaw = Join-Path $binDir 'javaw.exe'
        $javaCli = Join-Path $binDir 'java.exe'
        $probeExe = if (Test-Path -LiteralPath $javaCli) { $javaCli } else { $exePath }
        $launchExe = if (Test-Path -LiteralPath $javaw) { $javaw } else { $exePath }

        $ver = 0
        $homeDir = Split-Path -Parent $binDir
        $relFile = Join-Path $homeDir 'release'
        if (Test-Path -LiteralPath $relFile -PathType Leaf) {
            try {
                $relRaw = Get-Content -LiteralPath $relFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
                if ($relRaw -match 'JAVA_VERSION="(\d+)(?:\.(\d+))?') {
                    $maj = [int]$Matches[1]
                    if ($maj -eq 1 -and $Matches[2]) { $maj = [int]$Matches[2] }
                    $ver = $maj
                }
            } catch { }
        }
        if ($ver -eq 0) {
            try {
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $psi.FileName = $probeExe
                $psi.Arguments = '-version'
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow = $true
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError = $true
                $proc = [System.Diagnostics.Process]::Start($psi)
                $outTxt = $proc.StandardOutput.ReadToEnd() + "`n" + $proc.StandardError.ReadToEnd()
                [void]$proc.WaitForExit(3000)
                if ($outTxt -match 'version\s+"(\d+)(?:\.(\d+))?') {
                    $maj = [int]$Matches[1]
                    if ($maj -eq 1 -and $Matches[2]) { $maj = [int]$Matches[2] }
                    $ver = $maj
                }
            } catch { }
        }

        if ($ver -ge $MinMajor) {
            if (-not $bestMatch -or $ver -gt $bestMatch.Version) {
                $bestMatch = [pscustomobject]@{ Exe = $launchExe; Version = $ver }
            }
        } elseif ($ver -gt $highestOld) {
            $highestOld = $ver
        }
    }

    return [pscustomobject]@{
        Found      = ($null -ne $bestMatch)
        Exe        = $(if ($bestMatch) { $bestMatch.Exe } else { '' })
        Version    = $(if ($bestMatch) { $bestMatch.Version } else { $highestOld })
    }
}

function Invoke-AppsCli {
    param(
        [string[]]$Ids,
        [string]$Category = '',
        [switch]$RefreshPack,
        [switch]$FlashModule,
        [switch]$ForceDownload
    )
    if ($RefreshPack) {
        Update-GlobalPackIndex
        if (-not $Ids -or $Ids.Count -eq 0) { return }
    }
    $catalog = @(Get-AppCatalog)
    if (-not $Ids -or $Ids.Count -eq 0) {
        Head 'Каталог приложений (загрузка без хардкода)'
        $installed = @{}
        try {
            if ($script:Serial -or @(Get-Devices).Count -gt 0) {
                Ensure-Device
                $installed = Get-PackageSet
            }
        } catch { }
        foreach ($it in $catalog) {
            if ($Category -and $it.category -ne $Category) { continue }
            $mark = ' '
            if ($it.package -and $installed.ContainsKey([string]$it.package)) { $mark = '*' }
            $titleOut = Get-CatalogText -Item $it -Field 'title'
            $noteOut = Get-CatalogText -Item $it -Field 'note'
            Say ('  [' + $mark + '] ' + ([string]$it.id).PadRight(18) + ([string]$it.category).PadRight(12) + $titleOut.PadRight(36) + $noteOut)
        }
        Say ''
        Say '  Установить: .\toolkit.ps1 apps -Install shizuku,canta,gboard'
        Say '  Обновить полный список Global APK: .\toolkit.ps1 apps -RefreshPack'
        return
    }

    $map = @{}
    foreach ($it in $catalog) { $map[[string]$it.id] = $it }
    $needsDevice = $false
    foreach ($id in ($Ids | Sort-Object -Unique)) {
        $itChk = $map[$id]
        if ($itChk -and (-not $itChk.is_desktop) -and ($itChk.source_type -ne 'web_guide')) { $needsDevice = $true; break }
    }
    if ($needsDevice) {
        Ensure-Device
        Head 'Установка из каталога'
        Say '  Примечание: если на экране телефона появится окно «Установить», «Install Google Services» или Smart Shield — нажмите подтверждение вручную (тулкит не нажимает системные кнопки на экране сам).'
    } else {
        Head 'Установка из каталога'
    }
    $failed = 0
    foreach ($id in ($Ids | Sort-Object -Unique)) {
        $item = $map[$id]
        if (-not $item) {
            $failed++
            Warn ('Неизвестный id в каталоге: ' + $id)
            continue
        }
        $itemTitle = Get-CatalogText -Item $item -Field 'title'
        if ($item.source_type -eq 'web_guide') {
            Ok ($itemTitle + ' -> ' + [string]$item.url)
            continue
        }
        if ($item.category -eq 'root_tool') {
            Warn ($itemTitle + ' — инструмент только для root-устройств.')
        }
        try {
            $file = Get-CatalogFile -Item $item -ForceDownload:$ForceDownload
            if ($item.is_module) {
                if ($FlashModule) {
                    if (-not (Test-DeviceRoot)) { throw 'Для прошивки модуля нужен root (su).' }
                    Install-RootModuleZip -ZipPath $file
                } else {
                    Ok ('Модуль скачан: ' + $file + ' (прошейте через Magisk / KernelSU или добавьте -FlashModule)')
                }
            } elseif ($item.is_desktop -or $file -match '\.jar$') {
                Ok ('ПК-инструмент скачан: ' + $file)
                $adbDirEnv = ''
                if (Get-Command -Name 'Export-AdbToProcessEnv' -ErrorAction SilentlyContinue) {
                    $adbDirEnv = Export-AdbToProcessEnv
                }
                $jInfo = Resolve-JavaExeForJar -MinMajor 21
                if ($jInfo.Found -and $jInfo.Exe) {
                    try {
                        Start-Process -FilePath $jInfo.Exe -ArgumentList @('-jar', $file) | Out-Null
                        Ok ("Запущен через Java $($jInfo.Version)! ($($jInfo.Exe))")
                        if ($adbDirEnv) { Say ('  ADB передан программе в PATH: ' + $adbDirEnv) }
                    } catch {
                        Say ('  Запуск вручную: java -jar "' + $file + '"')
                    }
                } else {
                    $javaVer = [int]$jInfo.Version
                    $whyJava = if ($javaVer -gt 0 -and $javaVer -lt 21) { "Обнаружена устаревшая Java $javaVer (требуется Java 21+)" } else { 'Java 21+ (JRE) не найдена на ПК' }
                    Warn ($whyJava + ' — запускать .jar пока нечем.')
                    $adoptPage = 'https://adoptium.net/temurin/releases/?version=21&os=windows&arch=x64&package=jre'
                    $doJava = $true
                    if ($script:GuiActive) {
                        $ans = [Windows.Forms.MessageBox]::Show(
                            (T ($whyJava + ".`r`n`r`nСкачать и запустить установщик официальной Eclipse Temurin Java 21 (JRE) сейчас?")),
                            'Java 21+ (Eclipse Temurin)', 'YesNo', 'Question')
                        $doJava = ($ans -eq 'Yes')
                    }
                    if ($doJava -and -not $env:OP16_OFFLINE_TEST) {
                        try {
                            Say '  Ищу актуальный установщик Eclipse Temurin JRE 21 (Adoptium API)...'
                            $apiUrl = 'https://api.adoptium.net/v3/assets/latest/21/hotspot?architecture=x64&image_type=jre&os=windows&vendor=eclipse'
                            $assets = Invoke-RestMethod -Uri $apiUrl -Headers @{ 'User-Agent' = 'android-cn-to-global-toolkit' } -TimeoutSec 20
                            $msiUrl = ''
                            foreach ($a in @($assets)) {
                                $instLink = [string]$a.binary.installer.link
                                if ($instLink -match '\.msi$') { $msiUrl = $instLink; break }
                            }
                            if ($msiUrl) {
                                $msiPath = Join-Path (Get-DownloadsDir) 'EclipseTemurin-JRE21-x64.msi'
                                Say ('  Скачиваю Java 21 JRE: ' + $msiUrl)
                                Invoke-WebRequest -Uri $msiUrl -OutFile $msiPath -UseBasicParsing -TimeoutSec 180
                                Ok ('Установщик Java 21 сохранён: ' + $msiPath)
                                Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/i', ('"' + $msiPath + '"')) | Out-Null
                                Ok 'Мастер установки Java 21 открыт! После завершения просто нажмите кнопку Morphe Desktop снова.'
                            } else {
                                Start-Process -FilePath $adoptPage | Out-Null
                                Say ('  Открыта страница загрузки Java 21: ' + $adoptPage)
                            }
                        } catch {
                            Warn ('Авто-скачивание Java 21 не удалось (' + $_.Exception.Message + ') — открываю сайт Adoptium в браузере...')
                            try { Start-Process -FilePath $adoptPage | Out-Null } catch { }
                            Say ('  Скачайте JRE 21 вручную: ' + $adoptPage)
                        }
                    } else {
                        Say ('  Скачать Java 21 JRE (Windows x64 .msi): ' + $adoptPage)
                    }
                }
            } else {
                $instRes = Install-LocalApkFile -ApkPath $file -AllowAlreadyNewer
                if ($instRes -eq 'AlreadyNewer') {
                    Ok ($itemTitle + ': на телефоне уже установлена более новая версия (оставлена без изменений)')
                } else {
                    Ok ($itemTitle + ' установлен / обновлён')
                }
            }
        } catch {
            $failed++
            Bad ($id + ' — ' + $_.Exception.Message)
        }
    }
    if ($failed -gt 0) { Warn ('Не удалось: ' + $failed) }
}

function Invoke-ReplaceCli {
    param(
        [string[]]$Ids,
        [string]$ApkPath = '',
        [string]$CnPkg = '',
        [switch]$DisableCn,
        [switch]$Apply
    )
    Ensure-Device
    $catalog = @(Get-AppCatalog)
    $map = @{}
    foreach ($it in $catalog) { $map[[string]$it.id] = $it }

    if ($ApkPath) {
        Head 'Установка и замена своим APK'
        if (-not (Test-Path -LiteralPath $ApkPath)) { throw ('APK не найден: ' + $ApkPath) }
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'replace-apk' -Packages $(if ($CnPkg) { @($CnPkg) } else { @() }) } catch { }
        [void](Install-LocalApkFile -ApkPath $ApkPath)
        Ok ('Установлен: ' + [IO.Path]::GetFileName($ApkPath))
        if ($DisableCn -and $CnPkg -and (Test-PackageName $CnPkg)) {
            [void](Invoke-PackageToggleBatch -Packages @($CnPkg) -Action 'Disable' -Reason 'replace-apk' -Note 'заменён на глобальный')
        }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        return
    }

    $targets = @($catalog | Where-Object { $_.category -eq 'global' })
    if (-not $Ids -or $Ids.Count -eq 0) {
        Head 'Замена китайских приложений на глобальные'
        $installed = Get-PackageSet
        $disabled = Get-PackageSet @('-d')
        foreach ($it in $targets) {
            $gState = if ($it.package -and $installed.ContainsKey([string]$it.package)) { 'установлен' } else { 'нет' }
            $cState = if (-not $it.cn_pkg) { '-' } elseif ($disabled.ContainsKey([string]$it.cn_pkg)) { 'откл.' } elseif ($installed.ContainsKey([string]$it.cn_pkg)) { 'вкл.' } else { 'нет' }
            $titleOut = Get-CatalogText -Item $it -Field 'title'
            Say ('  ' + ([string]$it.id).PadRight(15) + $titleOut.PadRight(30) + 'Global: ' + $gState.PadRight(12) + 'CN: ' + $cState)
        }
        Say ''
        Say '  Установить и заменить: .\toolkit.ps1 replace -Id gboard,chrome,gcalendar -DisableCn -Apply'
        return
    }

    if (-not $Apply) {
        Head 'План замены CN -> Global'
        foreach ($id in $Ids) {
            $it = $map[$id]
            if (-not $it) { Warn ('Пропуск: неизвестный id ' + $id); continue }
            Say ('  Установить: ' + $it.title + $(if ($DisableCn -and $it.cn_pkg -and -not $it.safe_keep_cn) { ' + отключить ' + $it.cn_pkg } else { '' }))
        }
        Say ''
        Say 'Выполнить: добавьте -Apply'
        return
    }

    $cnList = @($Ids | ForEach-Object { if ($map[$_] -and $map[$_].cn_pkg) { [string]$map[$_].cn_pkg } })
    $snap = $null
    try { $snap = New-RestorePoint -Reason 'replace' -Packages $cnList } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }

    Head 'Выполнение замены CN -> Global'
    $failed = 0
    foreach ($id in ($Ids | Sort-Object -Unique)) {
        $it = $map[$id]
        if (-not $it) { $failed++; Warn ('Неизвестный id: ' + $id); continue }
        try {
            $file = Get-CatalogFile -Item $it
            $instRes = Install-LocalApkFile -ApkPath $file -AllowAlreadyNewer
            if ($instRes -eq 'AlreadyNewer') {
                Ok ($it.title + ': на телефоне уже установлена более новая версия (оставлена без изменений)')
            } else {
                Ok ($it.title + ' установлен / обновлён')
            }
            if ($DisableCn -and $it.cn_pkg) {
                if ($it.safe_keep_cn) {
                    Warn ('  ' + $it.cn_pkg + ' оставлен активным, чтобы не сломать системные вызовы/SMS')
                } else {
                    [void](Invoke-PackageToggleBatch -Packages @([string]$it.cn_pkg) -Action 'Disable' -Reason 'replace' -Note ('заменён на ' + $it.title))
                }
            }
            if ($it.role) {
                $roleFull = 'android.app.role.' + $it.role
                Invoke-Sh ('cmd role add-role-holder --user 0 ' + $roleFull + ' ' + $it.package) -AllowFail | Out-Null
            }
        } catch {
            $failed++
            Bad ($id + ' — ' + $_.Exception.Message)
        }
    }
    if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
    if ($failed -gt 0) { Warn ('Не удалось: ' + $failed) }
}

function Get-GlobalStockReplacements {
    <#
    .SYNOPSIS
      Возвращает список глобальных стоковых замен 1:1 (ColorOS Global Pack для OPPO/OnePlus/realme, Google/Global аналоги для HyperOS и OriginOS).
    #>
    param($Profile = $null)
    if (-not $Profile) { $Profile = Get-DeviceProfile }
    if ($Profile.IsColorOs) {
        return @(
            @{ Id = 'pack_calculator2';       Title = 'Калькулятор ColorOS Global (1:1)';        CnPkg = 'com.coloros.calculator';      SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_oppocompass2';      Title = 'Компас ColorOS Global (1:1)';             CnPkg = 'com.coloros.compass2';        SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_smartsidebar';      Title = 'Умная боковая панель Global (1:1)';       CnPkg = 'com.coloros.smartsidebar';    SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_clock';             Title = 'Часы ColorOS Global (1:1)';               CnPkg = 'com.coloros.alarmclock';      SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_oppoweather2';      Title = 'Погода ColorOS Global (1:1)';             CnPkg = 'com.coloros.weather2';        SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_filemanager';       Title = 'Файлы ColorOS Global (1:1)';              CnPkg = 'com.coloros.filemanager';     SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_newsoundrecorder';  Title = 'Диктофон ColorOS Global (1:1)';           CnPkg = 'com.coloros.soundrecorder';   SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_opponote2';         Title = 'Заметки ColorOS Global (1:1)';            CnPkg = 'com.coloros.note';            SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'pack_assistantscreen';   Title = 'Shelf / Экран -1 Global (если версия >= CN)'; CnPkg = 'com.coloros.assistantscreen'; SamePkg = $true; SafeKeepCn = $true; Role = '' }
            @{ Id = 'pack_calendar';          Title = 'Календарь ColorOS Global';                CnPkg = 'com.coloros.calendar';        SamePkg = $false; SafeKeepCn = $false; Role = '' }
            @{ Id = 'pack_trichromelibrary64'; Title = 'TrichromeLibrary64 (база для Chrome)';   CnPkg = '';                            SamePkg = $true;  SafeKeepCn = $true;  Role = '' }
            @{ Id = 'chrome';                 Title = 'Google Chrome (замена HeyTap Browser)';   CnPkg = 'com.heytap.browser';          SamePkg = $false; SafeKeepCn = $false; Role = 'BROWSER' }
        )
    }
    if ($Profile.IsXiaomi) {
        return @(
            @{ Id = 'chrome';           Title = 'Google Chrome (замена Mi Browser)';      CnPkg = 'com.android.browser';   SamePkg = $false; SafeKeepCn = $false; Role = 'BROWSER' }
            @{ Id = 'gcalendar';        Title = 'Google Календарь';                       CnPkg = 'com.android.calendar';  SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gcontacts';        Title = 'Google Контакты';                        CnPkg = 'com.android.contacts';  SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gfiles';           Title = 'Files by Google';                        CnPkg = 'com.android.fileexplorer'; SamePkg = $false; SafeKeepCn = $true; Role = '' }
            @{ Id = 'fossify_notes';    Title = 'Fossify Notes (замена Mi Notes)';        CnPkg = 'com.miui.notes';        SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gboard';           Title = 'Gboard (замена CN-клавиатуры)';          CnPkg = 'com.iflytek.inputmethod'; SamePkg = $false; SafeKeepCn = $false; Role = '' }
        )
    }
    if ($Profile.IsVivo) {
        return @(
            @{ Id = 'chrome';           Title = 'Google Chrome (замена vivo Browser)';    CnPkg = 'com.vivo.browser';      SamePkg = $false; SafeKeepCn = $false; Role = 'BROWSER' }
            @{ Id = 'gcalendar';        Title = 'Google Календарь';                       CnPkg = 'com.bbk.calendar';      SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gcontacts';        Title = 'Google Контакты';                        CnPkg = 'com.android.contacts';  SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gfiles';           Title = 'Files by Google';                        CnPkg = 'com.android.filemanager'; SamePkg = $false; SafeKeepCn = $true; Role = '' }
            @{ Id = 'fossify_notes';    Title = 'Fossify Notes';                          CnPkg = 'com.android.notes';     SamePkg = $false; SafeKeepCn = $true;  Role = '' }
            @{ Id = 'gboard';           Title = 'Gboard (замена CN-клавиатуры)';          CnPkg = 'com.baidu.input_vivo';  SamePkg = $false; SafeKeepCn = $false; Role = '' }
        )
    }
    return @(
        @{ Id = 'chrome';    Title = 'Google Chrome';   CnPkg = ''; SamePkg = $false; SafeKeepCn = $true; Role = 'BROWSER' }
        @{ Id = 'gboard';    Title = 'Gboard';          CnPkg = ''; SamePkg = $false; SafeKeepCn = $true; Role = '' }
        @{ Id = 'gcalendar'; Title = 'Google Календарь'; CnPkg = ''; SamePkg = $false; SafeKeepCn = $true; Role = '' }
        @{ Id = 'gfiles';    Title = 'Files by Google'; CnPkg = ''; SamePkg = $false; SafeKeepCn = $true; Role = '' }
    )
}

function Invoke-GlobalStockReplace {
    <#
    .SYNOPSIS
      Устанавливает глобальные стоковые аналоги (1:1 без китайского языка) и при необходимости отключает CN-дубли.
    #>
    param(
        [switch]$Apply,
        [string[]]$Ids = @(),
        [switch]$SkipAssistant
    )
    Ensure-Device
    $profile = Get-DeviceProfile
    if ($profile.IsColorOs -and -not (Test-Path -LiteralPath (Join-Path $script:DataDir 'global-pack-index.json'))) {
        try { [void](Update-GlobalPackIndex) } catch { Warn ('Не удалось загрузить индекс Global Pack: ' + $_.Exception.Message) }
    }
    $catalog = @(Get-AppCatalog)
    $catMap = @{}
    foreach ($ci in $catalog) { $catMap[[string]$ci.id] = $ci }
    $items = @(Get-GlobalStockReplacements -Profile $profile)
    if ($SkipAssistant) { $items = @($items | Where-Object { $_.Id -ne 'pack_assistantscreen' }) }
    if ($Ids -and $Ids.Count -gt 0) { $items = @($items | Where-Object { $_.Id -in $Ids }) }

    Head ('Глобальные стоковые аналоги 1:1 (' + $profile.Family + ')')
    if (-not $Apply) {
        foreach ($x in $items) {
            $modeTag = if ($x.SamePkg) { '[1:1 обновление]' } else { '[установка + замена CN]' }
            $avail = if ($catMap.ContainsKey($x.Id)) { 'доступен' } else { 'обновите Global Pack' }
            Say ('  ' + ([string]$x.Id).PadRight(22) + (T $modeTag).PadRight(24) + (T $x.Title) + ' (' + (T $avail) + ')')
        }
        Say ''
        Say '  Применить все доступные: .\toolkit.ps1 globalstock -Apply'
        return
    }

    $installed = 0; $alreadyNewer = 0; $failed = 0
    $hasRootGs = $false
    try { $hasRootGs = [bool](Test-DeviceRoot) } catch { $hasRootGs = $false }
    foreach ($x in $items) {
        $catIt = $catMap[$x.Id]
        if (-not $catIt) {
            Warn ('Пропуск ' + $x.Id + ' — позиция не найдена в индексе (выполните Update-GlobalPackIndex).')
            continue
        }
        try {
            $f = Get-CatalogFile -Item $catIt
            $res = $null
            if ($hasRootGs -and ($f -match '\.apk$')) {
                $tmpRem = '/data/local/tmp/actg_gs_' + ([Guid]::NewGuid().ToString('N').Substring(0, 6)) + '.apk'
                Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $f, $tmpRem) -Timeout 180 | Out-Null
                $suInst = if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) { Invoke-SuShell ('pm install -r -d -i com.android.vending "' + $tmpRem + '"') } else { Invoke-Sh ('su -c "pm install -r -d -i com.android.vending \"' + $tmpRem + '\""') -AllowFail }
                Invoke-Sh ('rm -f "' + $tmpRem + '"') -AllowFail | Out-Null
                if ($suInst -match 'Success') { $res = $true }
                elseif ($suInst -match 'INSTALL_FAILED_VERSION_DOWNGRADE') { $res = 'AlreadyNewer' }
                else { $res = Install-LocalApkFile -ApkPath $f -AllowAlreadyNewer }
            } else {
                $res = Install-LocalApkFile -ApkPath $f -AllowAlreadyNewer
            }
            if ($res -eq 'AlreadyNewer') {
                $alreadyNewer++
                Ok ((T $x.Title) + ': на телефоне уже установлена более новая версия (оставлена без изменений)')
            } else {
                $installed++
                Ok ((T $x.Title) + ' установлен / обновлён')
            }
            if ($x.Role) {
                Invoke-Sh ('cmd role add-role-holder --user 0 android.app.role.' + $x.Role + ' ' + [string]$catIt.package) -AllowFail | Out-Null
            }
            if (-not $x.SamePkg -and -not $x.SafeKeepCn -and $x.CnPkg) {
                [void](Invoke-PackageToggleBatch -Packages @([string]$x.CnPkg) -Action 'Disable' -Reason 'globalstock' -Note ('заменён на ' + [string]$catIt.title))
            }
        } catch {
            $failed++
            Bad ($x.Id + ' — ' + $_.Exception.Message)
        }
    }
    Say ''
    Ok ('Глобальные аналоги применены: обновлено/установлено = ' + $installed + ', уже актуальных = ' + $alreadyNewer + $(if ($failed -gt 0) { ', ошибок = ' + $failed } else { '' }))
}
