# presets.ps1 - единая база тематических шаблонов приложений (РФ + мир).

$script:AppPresetsCache = $null
$script:AppPresetsResolvedCache = @{}

function Reset-AppPresetsCache {
    $script:AppPresetsCache = $null
    $script:AppPresetsResolvedCache = @{}
}

function Get-AppPresetsConfig {
    if ($null -ne $script:AppPresetsCache) { return $script:AppPresetsCache }
    $path = Get-ConfigFile 'app-presets.json'
    if (-not (Test-Path -LiteralPath $path)) {
        $script:AppPresetsCache = [pscustomobject]@{
            version                   = 1
            protected_from_restrict   = @('com.google.android.gms', 'com.google.android.gsf', 'com.android.vending')
            important_priority_groups = @()
            groups                    = @()
        }
        return $script:AppPresetsCache
    }
    $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    $script:AppPresetsCache = $raw | ConvertFrom-Json
    return $script:AppPresetsCache
}

function Get-AppPresetGroups {
    $cfg = Get-AppPresetsConfig
    $isEn = $false
    if (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) {
        $isEn = ((Get-Lang) -eq 'en')
    }
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($g in @($cfg.groups)) {
        if (-not $g -or -not $g.id) { continue }
        $title = if ($isEn -and $g.title_en) { [string]$g.title_en } else { [string]$g.title_ru }
        $desc = if ($isEn -and $g.description_en) { [string]$g.description_en } else { [string]$g.description_ru }
        $list.Add([pscustomobject]@{
            Id                 = [string]$g.id
            Kind               = $(if ($g.kind) { [string]$g.kind } else { 'category' })
            Title              = $title
            TitleRu            = [string]$g.title_ru
            TitleEn            = [string]$g.title_en
            Description        = $desc
            DescriptionRu      = [string]$g.description_ru
            DescriptionEn      = [string]$g.description_en
            IncludeGroups      = @($g.include_groups)
            NotifyRecommended  = [string]$g.notify_recommended
            BatteryRecommended = [string]$g.battery_recommended
            Priority           = $(if ($null -ne $g.priority) { [int]$g.priority } else { 999 })
            Packages           = @($g.packages)
            Patterns           = @($g.patterns)
        })
    }
    return @($list | Sort-Object Priority, Title)
}

function Get-AppPresetGroupById {
    param([string]$GroupId)
    if (-not $GroupId) { return $null }
    foreach ($g in (Get-AppPresetGroups)) {
        if ($g.Id -eq $GroupId) { return $g }
    }
    return $null
}

function New-CompiledPresetPattern {
    param($PatternObj)
    if (-not $PatternObj -or -not $PatternObj.value) { return $null }
    $type = if ($PatternObj.type) { ([string]$PatternObj.type).Trim().ToLowerInvariant() } else { 'prefix' }
    $val = [string]$PatternObj.value
    $excl = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($ex in @($PatternObj.exclude)) {
        if ($ex) { [void]$excl.Add([string]$ex) }
    }
    $rx = $null
    if ($type -eq 'regex') {
        $rx = [regex]::new($val, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    return [pscustomobject]@{
        Key        = ($type + '|' + $val)
        Type       = $type
        Value      = $val
        EndsWithSep = ($val.EndsWith('.') -or $val.EndsWith('_'))
        Regex      = $rx
        ExcludeSet = $excl
    }
}

function Resolve-AppPresetGroup {
    param(
        [string]$GroupId,
        [hashtable]$Visited = $null
    )
    if (-not $GroupId) { return $null }
    if ($null -eq $Visited -and $script:AppPresetsResolvedCache.ContainsKey($GroupId)) {
        return $script:AppPresetsResolvedCache[$GroupId]
    }
    $cfg = Get-AppPresetsConfig
    $rawMap = @{}
    foreach ($g in @($cfg.groups)) {
        if ($g -and $g.id) { $rawMap[[string]$g.id] = $g }
    }
    if (-not $rawMap.ContainsKey($GroupId)) { return $null }
    if ($null -eq $Visited) { $Visited = @{} }
    if ($Visited.ContainsKey($GroupId)) {
        return [pscustomobject]@{
            Id       = $GroupId
            ExactSet = (New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase))
            Patterns = @()
        }
    }
    $Visited[$GroupId] = $true
    $raw = $rawMap[$GroupId]

    $exact = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $patterns = New-Object System.Collections.Generic.List[object]
    $patKeys = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)

    foreach ($p in @($raw.packages)) {
        $ps = [string]$p
        if ($ps) { [void]$exact.Add($ps) }
    }
    foreach ($pat in @($raw.patterns)) {
        $compiled = New-CompiledPresetPattern -PatternObj $pat
        if ($compiled -and -not $patKeys.Contains($compiled.Key)) {
            [void]$patKeys.Add($compiled.Key)
            $patterns.Add($compiled)
        }
    }

    if (([string]$raw.kind) -eq 'aggregate' -and $raw.include_groups) {
        foreach ($subId in @($raw.include_groups)) {
            $sub = Resolve-AppPresetGroup -GroupId ([string]$subId) -Visited $Visited
            if (-not $sub) { continue }
            foreach ($ep in $sub.ExactSet) { [void]$exact.Add($ep) }
            foreach ($sp in @($sub.Patterns)) {
                if ($sp -and -not $patKeys.Contains($sp.Key)) {
                    [void]$patKeys.Add($sp.Key)
                    $patterns.Add($sp)
                }
            }
        }
    }

    $resolved = [pscustomobject]@{
        Id       = $GroupId
        ExactSet = $exact
        Patterns = $patterns.ToArray()
    }
    $script:AppPresetsResolvedCache[$GroupId] = $resolved
    return $resolved
}

function Test-PackageMatchesPreset {
    param(
        [string]$Package,
        $Group
    )
    if (-not $Package -or -not $Group) { return $false }
    if ($Group.ExactSet -and $Group.ExactSet.Contains($Package)) { return $true }
    foreach ($pat in @($Group.Patterns)) {
        if ($null -eq $pat) { continue }
        if ($pat.ExcludeSet -and $pat.ExcludeSet.Contains($Package)) { continue }
        if ($pat.Type -eq 'prefix') {
            if ($Package.StartsWith($pat.Value, [StringComparison]::OrdinalIgnoreCase)) {
                if ($pat.EndsWithSep -or $Package.Length -eq $pat.Value.Length) { return $true }
                $nextChar = $Package[$pat.Value.Length]
                if ($nextChar -eq '.' -or $nextChar -eq '_') { return $true }
            }
        } elseif ($pat.Type -eq 'regex' -and $pat.Regex) {
            if ($pat.Regex.IsMatch($Package)) { return $true }
        }
    }
    return $false
}

function Get-PresetMatchedPackages {
    param(
        [string]$GroupId,
        [string[]]$CandidatePackages
    )
    $unique = @($CandidatePackages | Where-Object { $_ } | Sort-Object -Unique)
    if (-not $GroupId -or $GroupId -eq 'all') { return $unique }
    $resolved = Resolve-AppPresetGroup -GroupId $GroupId
    if (-not $resolved) { return @() }
    $matched = New-Object System.Collections.Generic.List[string]
    foreach ($p in $unique) {
        if (Test-PackageMatchesPreset -Package $p -Group $resolved) {
            $matched.Add($p)
        }
    }
    return $matched.ToArray()
}

function Get-PresetGroupCounts {
    param([string[]]$CandidatePackages)
    $unique = @($CandidatePackages | Where-Object { $_ } | Sort-Object -Unique)
    $counts = @{ 'all' = $unique.Count }
    $groups = @(Get-AppPresetGroups)
    foreach ($g in $groups) {
        $resolved = Resolve-AppPresetGroup -GroupId $g.Id
        $c = 0
        if ($resolved) {
            foreach ($p in $unique) {
                if (Test-PackageMatchesPreset -Package $p -Group $resolved) { $c++ }
            }
        }
        $counts[$g.Id] = $c
    }
    return $counts
}

function Get-ImportantPackagesFromPresets {
    $cfg = Get-AppPresetsConfig
    $prioIds = @($cfg.important_priority_groups)
    if ($prioIds.Count -eq 0) {
        $prioIds = @('messengers', 'ru_banks', 'ru_gov', 'vpn_proxy', 'google_apps', 'fuel_auto')
    }
    $list = New-Object System.Collections.Generic.List[string]
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $rawMap = @{}
    foreach ($g in @($cfg.groups)) { if ($g -and $g.id) { $rawMap[[string]$g.id] = $g } }
    foreach ($gid in $prioIds) {
        $raw = $rawMap[[string]$gid]
        if (-not $raw) { continue }
        foreach ($p in @($raw.packages)) {
            $ps = [string]$p
            if ($ps -and -not $seen.Contains($ps)) {
                [void]$seen.Add($ps)
                $list.Add($ps)
            }
        }
    }
    return $list.ToArray()
}

function Test-IsBatteryProtectedPackage {
    param(
        [string]$Package,
        $Row = $null
    )
    if (-not $Package) { return $false }
    if ($Row -and $Row.PSObject.Properties['HardBlock'] -and $Row.HardBlock) { return $true }
    if ($script:StaticHardBlock -and $script:StaticHardBlock.ContainsKey($Package)) { return $true }
    $cfg = Get-AppPresetsConfig
    foreach ($prot in @($cfg.protected_from_restrict)) {
        if ([string]$prot -ieq $Package) { return $true }
    }
    return $false
}

function Format-PresetRecommendation {
    param(
        $Group,
        [ValidateSet('notify', 'battery')][string]$Scope = 'notify'
    )
    if (-not $Group) { return '' }
    if ($Scope -eq 'notify') {
        switch ($Group.NotifyRecommended) {
            'allow'    { return 'Рекомендация: включить уведомления' }
            'optional' { return 'Рекомендация: по желанию (часто шумят)' }
            default    { return 'Рекомендация: смешанная (зависит от приложения)' }
        }
    }
    switch ($Group.BatteryRecommended) {
        'unrestricted' { return 'Рекомендация: Без ограничений (критично для пушей/фона)' }
        'restricted'   { return 'Рекомендация: можно Ограничить фон' }
        'optimized'    { return 'Рекомендация: Оптимизировано (по умолчанию)' }
        default        { return 'Рекомендация: смешанный профиль' }
    }
}
