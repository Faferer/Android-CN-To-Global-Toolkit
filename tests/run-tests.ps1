# run-tests.ps1 - проверка логики на имитации adb, без телефона.
# .\run-tests.ps1
# Журнал и данные пишутся в tests\.tmp, данные реального телефона не затрагиваются.

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$Tests = $PSScriptRoot
$Root = Split-Path $Tests -Parent
$Op16 = Join-Path $Root 'op16.ps1'
$Fake = Join-Path $Tests 'fake-adb\adb.cmd'
$State = Join-Path $Tests 'fake-adb\state.json'
$Tmp = Join-Path $Tests '.tmp'

if (-not (Test-Path -LiteralPath $Fake)) { throw 'Нет fake-adb\adb.cmd' }

$env:OP16_ADB = $Fake
$env:OP16_LOGS_DIR = Join-Path $Tmp 'logs'
$env:OP16_DATA_DIR = Join-Path $Tmp 'data'
$env:OP16_REPORTS_DIR = Join-Path $Tmp 'reports'
if (Test-Path -LiteralPath $Tmp) { Remove-Item -LiteralPath $Tmp -Recurse -Force }
New-Item -ItemType Directory -Path $Tmp | Out-Null
if (Test-Path -LiteralPath $State) { Remove-Item -LiteralPath $State -Force }

$script:Pass = 0
$script:Fail = 0

function Run($Command) {
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $Op16 @Command 2>&1 | Out-String
    return $out
}

function Reset-Fake {
    if (Test-Path -LiteralPath $State) { Remove-Item -LiteralPath $State -Force }
}

function With-Device([string]$Variant, [scriptblock]$Body) {
    $env:OP16_FAKE_DEVICE = $Variant
    try { return (& $Body) } finally { Remove-Item Env:\OP16_FAKE_DEVICE -ErrorAction SilentlyContinue }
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
    return ($out -match '42[.,]5 mAh')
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
    $out = With-Device 'oppo' { Run @('check') }
    return ($out -match 'CPH2581' -and $out -match 'Поддержка:\s+Совместимо')
}

Test-Case 'кастомная прошивка — отдельный статус' {
    $out = With-Device 'lineage' { Run @('check') }
    return ($out -match 'lineage' -and $out -match 'Поддержка:\s+Кастомная прошивка')
}

Test-Case 'HyperOS CN: прошивка, регион и поддержка' {
    $out = With-Device 'hyperos' { Run @('check') }
    return ($out -match 'HyperOS' -and $out -match 'CN' -and $out -match 'Поддержка:\s+Совместимо' -and $out -match 'Xiaomi')
}

Test-Case 'HyperOS: CN-пакеты только на CN-прошивке' {
    $cn = With-Device 'hyperos' { Run @('plan') }
    $eea = With-Device 'hyperos-eea' { Run @('plan') }
    return ($cn -match 'com\.miui\.systemAdSolution' -and $eea -notmatch 'com\.miui\.systemAdSolution')
}

Test-Case 'HyperOS: запрещённые пакеты не попадают в план' {
    $out = With-Device 'hyperos' { Run @('plan', '-Force', '-All') }
    return ($out -notmatch 'com\.miui\.securitycenter' -and $out -notmatch 'com\.miui\.home' -and $out -notmatch 'com\.miui\.powerkeeper')
}

Test-Case 'HyperOS: ads -Apply отключает рекламу' {
    Reset-Fake
    $out = With-Device 'hyperos' { Run @('ads', '-Apply') }
    return ($out -match 'Выполнено и проверено' -and $out -match 'com\.miui\.msa\.global')
}

Test-Case 'HyperOS: power и search не применимы' {
    $out = With-Device 'hyperos' { (Run @('power')) + (Run @('search')) }
    return ($out -match 'только на ColorOS' -and $out -match 'только на ColorOS')
}

Test-Case 'Android 17: запрет не выдаётся за успех' {
    Reset-Fake
    $out = With-Device 'blocked' { Run @('debloat', '-Apply', '-Yes') }
    if ($out -notmatch 'Выполнено и проверено: (\d+) из (\d+)') { return $false }
    $allOk = ($Matches[1] -eq $Matches[2])
    return ($out -match 'Не удалось' -and -not $allOk)
}

Test-Case 'удаление стороннего пакета сохраняет копию APK' {
    Reset-Fake
    $out = Run @('debloat', '-Package', 'com.tencent.mtt', '-Remove', '-Apply', '-Yes')
    return ($out -match 'Выполнено и проверено: 1 из 1' -and $out -match 'копия APK')
}

Test-Case 'точка восстановления откатывает пакет' {
    Reset-Fake
    [void](Run @('snapshot'))
    [void](Run @('freeze', 'com.example.game'))
    $out = Run @('restore', '-Point', 'latest')
    return ($out -match 'Выполнено и проверено: 1 из 1')
}

Test-Case '-Serial работает для разрушающих команд' {
    Reset-Fake
    $env:OP16_FAKE_DEVICES = '2'
    try {
        $out = Run @('plan', '-Serial', 'FAKE123')
        return ($out -notmatch 'несколько устройств' -and $out -match 'План|нечего делать')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICES -ErrorAction SilentlyContinue
    }
}

Test-Case 'restore не тянет чужое устройство' {
    Reset-Fake
    $env:OP16_FAKE_DEVICES = '2'
    try {
        [void](Run @('freeze', 'com.example.game', '-Serial', 'FAKE123'))
        $out = Run @('restore', '-All', '-Serial', 'FAKE456')
        return ($out -match 'Нечего восстанавливать')
    } finally {
        Remove-Item Env:\OP16_FAKE_DEVICES -ErrorAction SilentlyContinue
    }
}

Test-Case 'неизвестная прошивка: план требует -Force' {
    $out = With-Device 'lineage' { Run @('plan') }
    return ($out -match 'не распознана|Очистка списком отключена')
}

Test-Case 'уведомления: пустой dumpsys не считается успехом' {
    Reset-Fake
    $env:OP16_FAKE_EMPTY_NOTIF = '1'
    try {
        $out = Run @('notify', '-Package', 'org.telegram.messenger')
        return ($out -notmatch 'Уведомления включены')
    } finally {
        Remove-Item Env:\OP16_FAKE_EMPTY_NOTIF -ErrorAction SilentlyContinue
    }
}

Test-Case 'окно собирается' {
    if ($env:OP16_SKIP_GUI_TEST) { return $true }
    $env:OP16_GUI_TEST = '1'
    try {
        $out = Run @('gui')
        return ($out -notmatch 'Ошибка')
    } finally {
        Remove-Item Env:\OP16_GUI_TEST -ErrorAction SilentlyContinue
    }
}

Write-Host ''
Write-Host ('Пройдено: ' + $script:Pass + ', провалено: ' + $script:Fail)
if ($script:Fail -gt 0) { exit 1 }
