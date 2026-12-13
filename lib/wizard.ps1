# wizard.ps1 - Мастер первого запуска, пресеты (profiles/*.json), живые фоновые процессы, ввод с ПК и автообновление тулкита.

function Get-ProfilesDir {
    $dir = Join-Path $script:Root 'profiles'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-UserPresets {
    $dir = Get-ProfilesDir
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter '*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)) {
        try {
            $j = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            $list.Add([pscustomobject]@{
                Name         = $(if ($j.name) { [string]$j.name } else { [IO.Path]::GetFileNameWithoutExtension($f.Name) })
                Path         = $f.FullName
                FileName     = $f.Name
                DeviceModel  = [string]$j.deviceModel
                DeviceFamily = [string]$j.deviceFamily
                CreatedAt    = [string]$j.createdAt
                Packages     = @($j.packages)
                Unrestricted = @($j.batteryUnrestricted)
                Restricted   = @($j.batteryRestricted)
                Notes        = [string]$j.notes
            })
        } catch { }
    }
    return $list.ToArray()
}

function Export-UserPreset {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [string[]]$Packages = @(),
        [string[]]$BatteryUnrestricted = @(),
        [string[]]$BatteryRestricted = @(),
        [string]$Notes = '',
        [string]$OutputPath = ''
    )
    $cleanName = $Name.Trim()
    if (-not $cleanName) { throw 'Укажите название профиля.' }
    $slug = ($cleanName -replace '[^A-Za-z0-9_.-]+', '-').Trim('-')
    if (-not $slug) { $slug = 'preset-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
    $dest = if ($OutputPath) { $OutputPath } else { Join-Path (Get-ProfilesDir) ($slug + '.json') }

    $model = ''; $family = ''
    try {
        if ($script:Serial -or @(Get-Devices).Count -gt 0) {
            Ensure-Device
            $prof = Get-DeviceProfile
            $model = [string]$prof.Model
            $family = [string]$prof.Family
        }
    } catch { }

    $obj = [ordered]@{
        schemaVersion       = 1
        name                = $cleanName
        createdAt           = (Get-Date).ToString('o')
        toolkitVersion      = [string]$script:Version
        deviceModel         = $model
        deviceFamily        = $family
        packages            = @($Packages | Where-Object { $_ } | Sort-Object -Unique)
        batteryUnrestricted = @($BatteryUnrestricted | Where-Object { $_ } | Sort-Object -Unique)
        batteryRestricted   = @($BatteryRestricted | Where-Object { $_ } | Sort-Object -Unique)
        notes               = $Notes
    }
    $dir = Split-Path -Parent $dest
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $json = $obj | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($dest, $json, [Text.UTF8Encoding]::new($false))
    Ok ('Профиль сохранён: ' + $dest + ' (пакетов: ' + $obj.packages.Count + ')')
    return $dest
}

function Import-UserPreset {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [switch]$Apply,
        [switch]$RemovePackages
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw ('Файл профиля не найден: ' + $Path) }
    $j = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    $presetPkgs = @($j.packages | Where-Object { $_ -and (Test-PackageName ([string]$_)) } | Sort-Object -Unique)
    $unres = @($j.batteryUnrestricted | Where-Object { $_ -and (Test-PackageName ([string]$_)) } | Sort-Object -Unique)
    $restr = @($j.batteryRestricted | Where-Object { $_ -and (Test-PackageName ([string]$_)) } | Sort-Object -Unique)

    Ensure-Device
    $installed = Get-PackageSet
    $matched = @($presetPkgs | Where-Object { $installed.ContainsKey([string]$_) })
    $missing = @($presetPkgs | Where-Object { -not $installed.ContainsKey([string]$_) })
    $matchedUnres = @($unres | Where-Object { $installed.ContainsKey([string]$_) })
    $matchedRestr = @($restr | Where-Object { $installed.ContainsKey([string]$_) })

    $summary = [pscustomobject]@{
        Name                = $(if ($j.name) { [string]$j.name } else { [IO.Path]::GetFileNameWithoutExtension($Path) })
        DeviceModel         = [string]$j.deviceModel
        TotalPackages       = $presetPkgs.Count
        MatchedPackages     = $matched
        MissingPackages     = $missing
        MatchedUnrestricted = $matchedUnres
        MatchedRestricted   = $matchedRestr
        Applied             = $false
        RestorePointId      = ''
    }

    if (-not $Apply) {
        Head ('Предпросмотр профиля: ' + $summary.Name)
        Say ('  Пакетов в пресете: ' + $presetPkgs.Count + ', найдено на устройстве: ' + $matched.Count)
        Say ('  Батарея (Без ограничений / Ограничить): ' + $matchedUnres.Count + ' / ' + $matchedRestr.Count)
        return $summary
    }

    $allTouch = @($matched + $matchedUnres + $matchedRestr | Sort-Object -Unique)
    $snap = $null
    try {
        if ($allTouch.Count -gt 0) {
            $snap = New-RestorePoint -Reason ('preset-' + ($summary.Name -replace '[^A-Za-z0-9_-]', '_')) -Packages $allTouch
            $summary.RestorePointId = [string]$snap.Id
        }
    } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }

    Head ('Применение профиля: ' + $summary.Name)
    if ($matched.Count -gt 0) {
        $act = if ($RemovePackages) { 'Remove' } else { 'Disable' }
        [void](Invoke-PackageToggleBatch -Packages @($matched) -Action $act -Reason 'preset' -Note $summary.Name)
    }
    foreach ($p in $matchedUnres) {
        try { Set-ToolDeviceIdle -Package $p; Set-ToolAppOps -Package $p -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow'; Ok ('  [Батарея +] ' + $p) } catch { }
    }
    foreach ($p in $matchedRestr) {
        try {
            Set-ToolAppOps -Package $p -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'ignore'
            Invoke-Sh ('am set-standby-bucket ' + $p + ' restricted') -AllowFail | Out-Null
            Invoke-Sh ('am force-stop ' + $p) -AllowFail | Out-Null
            Ok ('  [Батарея -] ' + $p)
        } catch { }
    }
    $summary.Applied = $true
    if ($snap) { Say ('Откатить изменения: .\toolkit.ps1 restore -Point ' + $snap.Id) }
    return $summary
}

function Compare-SemVer {
    param([string]$Current, [string]$Latest)
    $cClean = ($Current -replace '^v', '' -split '[^0-9.]')[0]
    $lClean = ($Latest -replace '^v', '' -split '[^0-9.]')[0]
    $cParts = @($cClean.Split('.') | ForEach-Object { if ($_ -match '^\d+$') { [int]$_ } else { 0 } })
    $lParts = @($lClean.Split('.') | ForEach-Object { if ($_ -match '^\d+$') { [int]$_ } else { 0 } })
    $max = [Math]::Max($cParts.Count, $lParts.Count)
    for ($i = 0; $i -lt $max; $i++) {
        $cv = if ($i -lt $cParts.Count) { $cParts[$i] } else { 0 }
        $lv = if ($i -lt $lParts.Count) { $lParts[$i] } else { 0 }
        if ($lv -gt $cv) { return 1 }
        if ($lv -lt $cv) { return -1 }
    }
    return 0
}

function Get-ToolkitUpdateInfo {
    param(
        [string]$CurrentVersion = '',
        [int]$TimeoutSec = 20
    )
    $cur = if ($CurrentVersion) { $CurrentVersion } else { [string]$script:Version }
    $rel = $null
    if ($env:OP16_UPDATE_MOCK) {
        $rel = $env:OP16_UPDATE_MOCK | ConvertFrom-Json
    } else {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
        $api = 'https://api.github.com/repos/Faferer/Android-CN-To-Global-Toolkit/releases/latest'
        $rel = Invoke-RestMethod -Uri $api -TimeoutSec $TimeoutSec -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit'; 'Accept' = 'application/vnd.github+json' }
    }
    $tag = [string]$rel.tag_name
    $latestVer = ($tag -replace '^v', '').Trim()
    $cmp = Compare-SemVer -Current $cur -Latest $latestVer
    $zipAsset = $null
    foreach ($a in @($rel.assets)) {
        if ([string]$a.name -match '\.zip$') { $zipAsset = $a; break }
    }
    return [pscustomobject]@{
        HasUpdate      = ($cmp -gt 0)
        CurrentVersion = $cur
        LatestVersion  = $latestVer
        Tag            = $tag
        Url            = $(if ($rel.html_url) { [string]$rel.html_url } else { 'https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest' })
        ZipUrl         = $(if ($zipAsset) { [string]$zipAsset.browser_download_url } else { '' })
        ZipName        = $(if ($zipAsset) { [string]$zipAsset.name } else { '' })
        SizeBytes      = $(if ($zipAsset) { [long]$zipAsset.size } else { 0 })
        Notes          = [string]$rel.body
    }
}

function Save-ToolkitUpdateZip {
    param($UpdateInfo)
    if (-not $UpdateInfo -or -not $UpdateInfo.ZipUrl) { throw 'Ссылка на архив обновления не найдена.' }
    $dir = Join-Path $script:DataDir 'updates'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $fn = if ($UpdateInfo.ZipName) { [IO.Path]::GetFileName([string]$UpdateInfo.ZipName) } else { 'Android-CN-To-Global-Toolkit-' + $UpdateInfo.LatestVersion + '.zip' }
    $dest = Join-Path $dir $fn
    $tmp = $dest + '.part'
    try {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
        Invoke-WebRequest -Uri ([string]$UpdateInfo.ZipUrl) -OutFile $tmp -UseBasicParsing -TimeoutSec 180 -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        Ok ('Обновление скачано: ' + $dest)
        return $dest
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('Ошибка загрузки обновления: ' + $_.Exception.Message)
    }
}

function Get-UpdateNotice {
    # Дешёвая проверка «не устарел ли тулкит»: результат кэшируется на сутки,
    # сеть не трогается в тестах и при OP16_NO_UPDATE_CHECK=1.
    param([switch]$Refresh)
    if ($env:OP16_NO_UPDATE_CHECK -eq '1') { return $null }
    $cacheFile = Join-Path $script:DataDir 'update-check.json'
    if (-not $Refresh) {
        try {
            if (Test-Path -LiteralPath $cacheFile) {
                $c = Get-Content -LiteralPath $cacheFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $age = ((Get-Date) - [datetime]$c.checked).TotalHours
                if ($c.current -eq [string]$script:Version -and $age -ge 0 -and $age -lt 24) {
                    return [pscustomobject]@{
                        HasUpdate      = [bool]$c.hasUpdate
                        CurrentVersion = [string]$c.current
                        LatestVersion  = [string]$c.latest
                        Url            = [string]$c.url
                    }
                }
            }
        } catch { }
    }
    if (-not $env:OP16_UPDATE_MOCK -and $env:OP16_FAKE_ADB_INPROC -eq '1') { return $null }
    try { $info = Get-ToolkitUpdateInfo -TimeoutSec 4 } catch { return $null }
    if (-not $info -or -not $info.LatestVersion) { return $null }
    if (-not $env:OP16_UPDATE_MOCK) {
        try {
            $obj = [ordered]@{
                checked   = (Get-Date -Format 's')
                current   = [string]$info.CurrentVersion
                latest    = [string]$info.LatestVersion
                hasUpdate = [bool]$info.HasUpdate
                url       = [string]$info.Url
            }
            ($obj | ConvertTo-Json -Compress) | Set-Content -LiteralPath $cacheFile -Encoding UTF8
        } catch { }
    }
    return $info
}

function Invoke-UpdateCheckCli {
    param([switch]$Download)
    Head 'Проверка обновлений Android CN-to-Global Toolkit'
    $info = Get-ToolkitUpdateInfo
    Say ('  Текущая версия:   ' + $info.CurrentVersion)
    Say ('  Актуальная на GitHub: ' + $info.LatestVersion + ' (' + $info.Tag + ')')
    if ($info.HasUpdate) {
        Ok ('Доступна новая версия: ' + $info.LatestVersion + ' -> ' + $info.Url)
        if ($Download -and $info.ZipUrl) {
            $zip = Save-ToolkitUpdateZip -UpdateInfo $info
            Say ('  Распакуйте архив поверх папки программы (папки data/ и profiles/ не затрагиваются): ' + $zip)
        }
    } else {
        Ok 'У вас уже установлена последняя версия.'
    }
    return $info
}

function Get-RunningBgServices {
    Ensure-Device
    $pkgSet = Get-PackageSet @('-3')
    $rows = @{}

    $svcRaw = Invoke-Sh 'dumpsys activity services' -AllowFail
    foreach ($line in @($svcRaw -split "`r?`n")) {
        if ($line -match 'ServiceRecord\{[^\}]+\s+u\d+\s+([A-Za-z0-9_.]+)/([^}\s]+)\}') {
            $p = $matches[1]
            $cls = $matches[2]
            if (-not $rows.ContainsKey($p)) {
                $rows[$p] = [ordered]@{
                    Package        = $p
                    Title          = $p
                    Is3rdParty     = $pkgSet.ContainsKey($p)
                    ServiceCount   = 0
                    ProcessCount   = 0
                    MemoryMb       = 0.0
                    ServicesSample = New-Object System.Collections.Generic.List[string]
                }
            }
            $rows[$p].ServiceCount++
            if ($rows[$p].ServicesSample.Count -lt 3) {
                $shortCls = ($cls -split '\.')[-1]
                if ($shortCls -and ($rows[$p].ServicesSample -notcontains $shortCls)) {
                    $rows[$p].ServicesSample.Add($shortCls)
                }
            }
        }
    }

    $psRaw = Invoke-Sh 'ps -A -o RSS,NAME' -AllowFail
    foreach ($line in @($psRaw -split "`r?`n")) {
        if ($line.Trim() -match '^(\d+)\s+([A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+)(:\S+)?$') {
            $kb = [double]$matches[1]
            $p = $matches[2]
            if (-not $rows.ContainsKey($p) -and -not $pkgSet.ContainsKey($p)) { continue }
            if (-not $rows.ContainsKey($p)) {
                $rows[$p] = [ordered]@{
                    Package        = $p
                    Title          = $p
                    Is3rdParty     = $pkgSet.ContainsKey($p)
                    ServiceCount   = 0
                    ProcessCount   = 0
                    MemoryMb       = 0.0
                    ServicesSample = New-Object System.Collections.Generic.List[string]
                }
            }
            $rows[$p].ProcessCount++
            $rows[$p].MemoryMb = [Math]::Round($rows[$p].MemoryMb + ($kb / 1024.0), 1)
        }
    }

    try { $names = Get-AppNames -Packages @($rows.Keys) } catch { $names = @{} }
    $out = foreach ($kv in $rows.Values) {
        $lbl = if ($names.ContainsKey($kv.Package) -and $names[$kv.Package]) { $names[$kv.Package] } else { $kv.Package }
        [pscustomobject]@{
            Package      = $kv.Package
            Title        = $lbl
            Is3rdParty   = $kv.Is3rdParty
            ServiceCount = $kv.ServiceCount
            ProcessCount = $kv.ProcessCount
            MemoryMb     = $kv.MemoryMb
            Sample       = ($kv.ServicesSample -join ', ')
        }
    }
    return @($out | Sort-Object @{ Expression = { -not $_.Is3rdParty } }, @{ Expression = 'ServiceCount'; Descending = $true }, @{ Expression = 'MemoryMb'; Descending = $true }, Package)
}

function Send-DeviceText {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [switch]$PressEnter
    )
    Ensure-Device
    $raw = [string]$Text
    if (-not $raw) { throw 'Текст пуст.' }
    $hasNonAscii = ($raw -match '[^\x20-\x7E]')
    if ($hasNonAscii) {
        # Попытка через ADBKeyboard, если установлен, плюс предупреждение для Android input text
        $ime = Invoke-Sh 'settings get secure default_input_method' -AllowFail
        if ($ime -match 'adbkeyboard') {
            $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($raw))
            Invoke-Sh ('am broadcast -a ADB_INPUT_B64 --es msg ' + $b64) -AllowFail | Out-Null
            if ($PressEnter) { Invoke-Sh 'input keyevent 66' -AllowFail | Out-Null }
            return [pscustomobject]@{ Method = 'ADBKeyboard'; Sent = $true }
        }
        throw 'Штатная команда Android "input text" не передаёт кириллицу по кабелю без клавиатуры ADBKeyBoard. Вводите латиницей/цифрами/ссылками либо переключите клавиатуру на ADBKeyBoard.'
    }
    $esc = $raw.Replace('\', '\\').Replace('"', '\"').Replace("'", "\'").Replace(' ', '%s').Replace('&', '\&').Replace('<', '\<').Replace('>', '\>').Replace('|', '\|').Replace(';', '\;').Replace('(', '\(').Replace(')', '\)').Replace('$', '\$').Replace('`', '\`')
    Invoke-Sh ('input text "' + $esc + '"') | Out-Null
    if ($PressEnter) { Invoke-Sh 'input keyevent 66' -AllowFail | Out-Null }
    return [pscustomobject]@{ Method = 'input_text'; Sent = $true }
}

function Save-DeviceScreenshot {
    param([string]$OutputPath = '')
    Ensure-Device
    $dir = Join-Path $script:ReportsDir 'screens'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $dest = if ($OutputPath) { $OutputPath } else { Join-Path $dir ('screen_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.png') }
    $remote = '/sdcard/__toolkit_shot.png'
    Invoke-Sh ('screencap -p ' + $remote) | Out-Null
    Invoke-Adb -Arguments @('-s', $script:Serial, 'pull', $remote, $dest) -Timeout 60 | Out-Null
    Invoke-Sh ('rm -f ' + $remote) -AllowFail | Out-Null
    if (-not (Test-Path -LiteralPath $dest)) { throw 'Не удалось сохранить скриншот.' }
    Ok ('Скриншот сохранён: ' + $dest)
    return $dest
}

function Get-SetupWizardSummary {
    Ensure-Device
    $prof = Get-DeviceProfile
    $pkgs = Get-PackageSet
    $scanMap = if ($script:ScanRows) { $script:ScanRows } else { Invoke-Scan -Quiet }
    $allRows = @($scanMap.Values)
    $tier1 = @($allRows | Where-Object { $_.Tier -eq '1' -and $_.Installed -and -not $_.Disabled -and -not $_.HardBlock -and -not $_.Keep })
    $tier2 = @($allRows | Where-Object { $_.Tier -eq '2' -and $_.Installed -and -not $_.Disabled -and -not $_.HardBlock -and -not $_.Keep })
    $cands = @($pkgs.Keys)
    if (Get-Command -Name 'Get-PresetMatchedPackages' -ErrorAction SilentlyContinue) {
        $m1 = @(Get-PresetMatchedPackages -GroupId 'messengers' -CandidatePackages $cands)
        $m2 = @(Get-PresetMatchedPackages -GroupId 'vk_max_eco' -CandidatePackages $cands)
        $msgCandidates = @($m1 + $m2 | Sort-Object -Unique)
    } else {
        $msgCandidates = @($cands | Where-Object { $_ -match 'whatsapp|telegram|viber|vk|discord|signal|slack|teams|gmail|thunderbird|max\.ru|ru\.oneme' } | Sort-Object)
    }
    return [pscustomobject]@{
        Profile          = $prof
        Tier1Count       = $tier1.Count
        Tier2Count       = $tier2.Count
        Tier1Packages    = @($tier1 | ForEach-Object { $_.Package })
        Tier2Packages    = @($tier2 | ForEach-Object { $_.Package })
        MessengerPackages = $msgCandidates
        HasGms           = ($pkgs.ContainsKey('com.google.android.gms') -or $pkgs.ContainsKey('com.android.vending'))
    }
}
