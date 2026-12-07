# i18n.ps1 - язык интерфейса и перевод строк.

$script:Lang = $null
$script:MsgEn = $null
$script:MsgCache = @{}
$script:MsgByFirst = $null
$script:MissingMsg = New-Object System.Collections.Generic.HashSet[string]

function Initialize-Lang {
    if ($script:Lang) { return $script:Lang }
    $lang = [string]$env:OP16_LANG
    if (-not $lang) {
        try { $lang = [string](Get-UiSetting -Name 'language' -Default 'auto') } catch { $lang = 'auto' }
    }
    $lang = $lang.Trim().ToLowerInvariant()
    if ($lang -notin @('ru', 'en')) {
        $sys = ''
        try { $sys = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName } catch { }
        $lang = if ($sys -eq 'ru') { 'ru' } else { 'en' }
    }
    $script:Lang = $lang
    return $script:Lang
}

function Get-Lang {
    return (Initialize-Lang)
}

function Set-Lang {
    param([string]$Lang)
    $value = ([string]$Lang).Trim().ToLowerInvariant()
    if ($value -notin @('ru', 'en')) { throw 'Доступные языки: ru, en' }
    $script:Lang = $value
    $script:MsgCache = @{}
    $script:Names = $null
    try { Set-UiSetting -Name 'language' -Value $value } catch { }
}

function Test-CyrillicChar {
    param([char]$Char)
    $code = [int]$Char
    return ($code -ge 0x0400 -and $code -le 0x04FF)
}

function Initialize-MsgIndex {
    if ($script:MsgByFirst) { return }
    $script:MsgByFirst = @{}
    if (-not $script:MsgEn) { return }
    $keys = @($script:MsgEn.Keys) | Where-Object { $_.Length -ge 2 }
    foreach ($k in ($keys | Sort-Object -Property Length -Descending)) {
        $first = [char]::ToLowerInvariant($k[0])
        if (-not $script:MsgByFirst.ContainsKey($first)) {
            $script:MsgByFirst[$first] = New-Object System.Collections.Generic.List[string]
        }
        $script:MsgByFirst[$first].Add($k)
    }
}

function Invoke-MsgScan {
    param([string]$Text)
    Initialize-MsgIndex
    if (-not $script:MsgByFirst -or $script:MsgByFirst.Count -eq 0) { return $Text }
    $sb = New-Object Text.StringBuilder
    $i = 0
    $n = $Text.Length
    while ($i -lt $n) {
        $hit = $null
        $candidates = $script:MsgByFirst[[char]::ToLowerInvariant($Text[$i])]
        if ($candidates) {
            foreach ($k in $candidates) {
                $len = $k.Length
                if ($len -gt ($n - $i)) { continue }
                if ([string]::Compare($Text, $i, $k, 0, $len, [StringComparison]::OrdinalIgnoreCase) -ne 0) { continue }
                if ($i -gt 0 -and (Test-CyrillicChar $k[0]) -and (Test-CyrillicChar $Text[$i - 1])) { continue }
                $afterIdx = $i + $len
                if ($afterIdx -lt $n -and (Test-CyrillicChar $k[$len - 1]) -and (Test-CyrillicChar $Text[$afterIdx])) { continue }
                $hit = $k
                break
            }
        }
        if ($hit) {
            [void]$sb.Append([string]$script:MsgEn[$hit])
            $i += $hit.Length
        } else {
            [void]$sb.Append($Text[$i])
            $i++
        }
    }
    return $sb.ToString()
}

function T {
    param(
        [Parameter(Mandatory = $true, Position = 0)][AllowEmptyString()][string]$Text,
        [Parameter(Position = 1, ValueFromRemainingArguments = $true)][object[]]$FormatArgs
    )
    if (-not $Text) { return $Text }
    if ((Initialize-Lang) -ne 'en') { return $Text }
    if ($script:MsgCache.ContainsKey($Text)) {
        $out = $script:MsgCache[$Text]
    } else {
        if ($script:MsgEn -and $script:MsgEn.ContainsKey($Text)) {
            $out = [string]$script:MsgEn[$Text]
        } elseif ($Text -match '[\u0400-\u04FF]') {
            $out = Invoke-MsgScan -Text $Text
        } else {
            $out = $Text
        }
        if ($out -match '[\u0400-\u04FF]') { [void]$script:MissingMsg.Add($Text) }
        $script:MsgCache[$Text] = $out
    }
    if ($FormatArgs -and $FormatArgs.Count -gt 0) {
        try { $out = [string]::Format($out, $FormatArgs) } catch { }
    }
    return $out
}

function Get-MissingMessages {
    return @($script:MissingMsg)
}
