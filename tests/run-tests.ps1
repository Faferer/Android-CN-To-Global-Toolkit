# run-tests.ps1 - проверка логики на имитации adb, без телефона.
# .\run-tests.ps1

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$Tests = $PSScriptRoot
$Root = Split-Path $Tests -Parent
$Op16 = Join-Path $Root 'op16.ps1'
$Fake = Join-Path $Tests 'fake-adb\adb.cmd'
$State = Join-Path $Tests 'fake-adb\state.json'

if (-not (Test-Path -LiteralPath $Fake)) { throw 'Нет fake-adb\adb.cmd' }
$env:OP16_ADB = $Fake
if (Test-Path -LiteralPath $State) { Remove-Item -LiteralPath $State -Force }

$script:Pass = 0
$script:Fail = 0

function Run($Command) {
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $Op16 @Command 2>&1 | Out-String
    return $out
}

function Test-Case {
    param([string]$Name, [scriptblock]$Body)
    try {
        $result = & $Body
        if ($result -eq $true) {
            $script:Pass++
            Write-Host ('  [ok]   ' + $Name) -ForegroundColor Green
        } else {
            $script:Fail++
            Write-Host ('  [x]    ' + $Name) -ForegroundColor Red
        }
    } catch {
        $script:Fail++
        Write-Host ('  [x]    ' + $Name + ' — ' + $_.Exception.Message) -ForegroundColor Red
    }
}

Write-Host 'Тесты OnePlus 16 Toolkit' -ForegroundColor Cyan

Test-Case 'check читает свойства' {
    $out = Run @('check')
    return ($out -match 'PYB110' -and $out -match 'SDK 37')
}

Test-Case 'plan исключает защищённое' {
    $out = Run @('plan')
    $hasBrowser = $out -match 'com\.heytap\.browser'
    $noPictorial = $out -notmatch 'com\.heytap\.pictorial'
    $noMarket = $out -notmatch 'com\.heytap\.market'
    $noIme = $out -notmatch 'com\.iflytek\.inputmethod'
    $noAlipay = $out -notmatch 'Alipay'
    return ($hasBrowser -and $noPictorial -and $noMarket -and $noIme -and $noAlipay)
}

Test-Case 'debloat применяет и проверяет' {
    $out = Run @('debloat', '-Apply', '-Yes')
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    return ([int]$Matches[1] -gt 0 -and $Matches[1] -eq $Matches[2])
}

Test-Case 'план после очистки пуст' {
    $out = Run @('plan')
    return ($out -match 'нечего делать' -or $out -notmatch 'com\.heytap\.browser')
}

Test-Case 'restore -All возвращает' {
    $out = Run @('restore', '-All')
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    return ([int]$Matches[1] -gt 0 -and $Matches[1] -eq $Matches[2])
}

Test-Case 'restore -Factory не падает' {
    $out = Run @('restore', '-Factory')
    return ($out -match 'Нечего восстанавливать|Выполнено')
}

Test-Case 'notify включает каналы' {
    $out = Run @('notify', '-Package', 'org.telegram.messenger')
    return ($out -match 'Уведомления включены' -and $out -match 'канал 2 из 2')
}

Test-Case 'notify -Mute выключает' {
    $out = Run @('notify', '-Mute', '-Package', 'org.telegram.messenger')
    return ($out -match 'Уведомления выключены')
}

Test-Case 'battery показывает расход' {
    $out = Run @('battery')
    return ($out -match '42,5 mAh')
}

Test-Case 'battery -Apply откатывается при отказе' {
    $out = Run @('battery', '-Apply', '-Package', 'com.example.game')
    return ($out -match 'запасной вариант|Без ограничений')
}

Test-Case 'power отключает Breeno' {
    $out = Run @('power')
    return ($out -match 'больше не вызывает Breeno')
}

Test-Case 'freeze и unfreeze' {
    $a = Run @('freeze', 'com.example.game')
    $b = Run @('unfreeze', 'com.example.game')
    return ($a -match 'Выполнено и проверено: 1 из 1' -and $b -match 'Выполнено и проверено: 1 из 1')
}

Test-Case 'report создаётся' {
    $out = Run @('report')
    return ($out -match 'Отчёт сохранён')
}

Test-Case 'неизвестная команда даёт справку' {
    $out = Run @('nonexistent')
    return ($out -match 'op16.cmd gui')
}

Test-Case 'check показывает профиль и поддержку' {
    $out = Run @('check')
    return ($out -match 'Поддержка:\s+Проверено')
}

Test-Case 'OPPO на ColorOS — совместимо' {
    $env:OP16_FAKE_DEVICE = 'oppo'
    try {
        $out = Run @('check')
        return ($out -match 'CPH2581' -and $out -match 'Поддержка:\s+Совместимо')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICE -ErrorAction SilentlyContinue
    }
}

Test-Case 'кастомная прошивка — отдельный статус' {
    $env:OP16_FAKE_DEVICE = 'lineage'
    try {
        $out = Run @('check')
        return ($out -match 'lineage' -and $out -match 'Поддержка:\s+Кастомная прошивка')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICE -ErrorAction SilentlyContinue
    }
}

Write-Host ''
Write-Host ('Пройдено: ' + $script:Pass + ', провалено: ' + $script:Fail)
if ($script:Fail -gt 0) { exit 1 }
