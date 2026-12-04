# pack.ps1 - сборка архива для публикации.
# .\pack.ps1            собрать dist\OnePlus16-Toolkit-<версия>.zip
# .\pack.ps1 -NoZip     только папка dist\OnePlus16-Toolkit-<версия>

param([switch]$NoZip)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$Root = $PSScriptRoot
$Version = (Get-Content -LiteralPath (Join-Path $Root 'VERSION') -Raw).Trim()
if (-not $Version) { throw 'VERSION пуст.' }

$Name = 'OnePlus16-Toolkit-' + $Version
$Dist = Join-Path $Root 'dist'
$Stage = Join-Path $Dist $Name
$Zip = Join-Path $Dist ($Name + '.zip')

function Say($m) { Write-Host $m }
function Ok($m)  { Write-Host ('  [ok]   ' + $m) -ForegroundColor Green }
function Warn($m){ Write-Host ('  [!]    ' + $m) -ForegroundColor Yellow }

Say ('Сборка ' + $Name)

if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
if (Test-Path -LiteralPath $Zip)   { Remove-Item -LiteralPath $Zip -Force }
New-Item -ItemType Directory -Path $Stage -Force | Out-Null

$items = @(
    'AndroidToolkit.exe', 'Start.cmd', 'op16.cmd', 'op16.ps1', 'romwatch.ps1', 'pack.ps1',
    'packages.csv', 'packages-xiaomi.csv', 'names.json', 'catalog.json', 'ui-lexicon.json',
    'README.md', 'README.en.md', 'LICENSE', 'VERSION', 'llms.txt'
)
$dirs = @('lib', 'docs', 'tools', 'apks', 'profiles', 'fonts', 'assets')

foreach ($f in $items) {
    $src = Join-Path $Root $f
    if (-not (Test-Path -LiteralPath $src)) { throw ('Нет файла ' + $f) }
    Copy-Item -LiteralPath $src -Destination $Stage -Force
    Ok $f
}

foreach ($d in $dirs) {
    $src = Join-Path $Root $d
    if (-not (Test-Path -LiteralPath $src)) { throw ('Нет папки ' + $d) }
    $dst = Join-Path $Stage $d
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    Get-ChildItem -LiteralPath $src -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($src.Length).TrimStart('\')
        $target = Join-Path $dst $rel
        $targetDir = Split-Path $target -Parent
        if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
        Copy-Item -LiteralPath $_.FullName -Destination $target -Force
    }
    Ok ($d + '\')
}

# Все модули, которые подключает точка входа, должны быть в сборке.
$entry = Get-Content -LiteralPath (Join-Path $Stage 'op16.ps1') -Raw -Encoding UTF8
foreach ($m in [regex]::Matches($entry, "lib\\([A-Za-z0-9_\-]+\.ps1)")) {
    $p = Join-Path $Stage ('lib\' + $m.Groups[1].Value)
    if (-not (Test-Path -LiteralPath $p)) { throw ('В сборке нет модуля ' + $m.Groups[1].Value) }
}
Ok 'модули на месте'

# Тесты перед упаковкой.
$tests = Join-Path $Root 'tests\run-tests.ps1'
if (Test-Path -LiteralPath $tests) {
    Say 'Прогоняю тесты…'
    & powershell -NoProfile -ExecutionPolicy Bypass -File $tests | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Тесты не прошли, упаковка отменена.' }
    Ok 'тесты пройдены'
}

# Проверка: в архив не должны попасть журналы и снимки.
foreach ($bad in @('logs', 'data', 'reports', 'dist', 'tests', '.git')) {
    if (Test-Path -LiteralPath (Join-Path $Stage $bad)) { throw ('В сборку попала папка ' + $bad) }
}

# Синтаксис всех скриптов.
$errors = 0
Get-ChildItem -LiteralPath $Stage -Recurse -Filter *.ps1 | ForEach-Object {
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        $errors++
        Warn ($_.Name + ': ' + $parseErrors[0].Message)
    }
}
if ($errors -gt 0) { throw ('Ошибок разбора: ' + $errors) }
Ok 'синтаксис проверен'

# Кодировка: скрипты и данные должны быть UTF-8 с BOM для PowerShell 5.1.
$utf8Bom = New-Object Text.UTF8Encoding($true)
Get-ChildItem -LiteralPath $Stage -Recurse -File | Where-Object { $_.Extension -in @('.ps1', '.csv', '.json', '.md') } | ForEach-Object {
    $bytes = [IO.File]::ReadAllBytes($_.FullName)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    if (-not $hasBom) {
        $text = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
        [IO.File]::WriteAllText($_.FullName, $text, $utf8Bom)
    }
}
Ok 'кодировка UTF-8 с BOM'

if ($NoZip) {
    Say ''
    Ok ('Папка: ' + $Stage)
    return
}

Say 'Упаковываю…'
Compress-Archive -LiteralPath $Stage -DestinationPath $Zip -CompressionLevel Optimal
$hash = (Get-FileHash -LiteralPath $Zip -Algorithm SHA256).Hash
$size = [Math]::Round((Get-Item -LiteralPath $Zip).Length / 1KB, 1)

$sumFile = Join-Path $Dist 'SHA256SUMS.txt'
$line = ($hash.ToLowerInvariant() + '  ' + $Name + '.zip')
[IO.File]::WriteAllText($sumFile, $line + "`r`n", $utf8Bom)

Say ''
Ok ('Архив: ' + $Zip)
Say ('  Размер: ' + $size + ' КБ')
Say ('  SHA256: ' + $hash)
Say ('  Сумма:  ' + $sumFile)
Say ''
Say 'Проверка:'
Say ('  Get-FileHash .\' + $Name + '.zip -Algorithm SHA256')
