# op16.ps1 - OnePlus 16 Toolkit: точка входа.
# Запуск: Start.cmd (GUI) или op16.cmd <команда> (CLI).

$script:Root = $PSScriptRoot
$script:Version = '1.2.0'
$verFile = Join-Path $script:Root 'VERSION'
if (Test-Path -LiteralPath $verFile) {
    $verText = (Get-Content -LiteralPath $verFile -Raw -Encoding UTF8).Trim()
    if ($verText) { $script:Version = $verText }
}
$script:GuiActive = $false
$script:AdbPath = $null
$script:Serial = $null
$script:OptSerial = $null

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

. (Join-Path $script:Root 'lib\core.ps1')
Initialize-Paths
. (Join-Path $script:Root 'lib\device.ps1')
. (Join-Path $script:Root 'lib\journal.ps1')
. (Join-Path $script:Root 'lib\debloat.ps1')
. (Join-Path $script:Root 'lib\scan.ps1')
. (Join-Path $script:Root 'lib\notify.ps1')
. (Join-Path $script:Root 'lib\battery.ps1')
. (Join-Path $script:Root 'lib\extras.ps1')
. (Join-Path $script:Root 'lib\support.ps1')
. (Join-Path $script:Root 'lib\theme.ps1')
. (Join-Path $script:Root 'lib\gui.ps1')

function Split-List {
    param($Value)
    if (-not $Value) { return @() }
    return @(([string]$Value) -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Show-Help {
    Say @'
OnePlus 16 Toolkit 1.2 — настройка ColorOS, OxygenOS, Realme UI и HyperOS без root.

  op16.cmd gui                         открыть окно (то же, что Start.cmd)
  op16.cmd check                       сведения о телефоне и прошивке
  op16.cmd scan                        анализ и снимок в reports\
  op16.cmd plan [-Tier 1,2]            показать план (безопасное)
  op16.cmd debloat [-Tier 1,2] [-Apply] [-Yes]
  op16.cmd debloat -All -Apply         включая ручные (Alipay, WeChat)
  op16.cmd debloat -Remove -Apply      удалять системные, где это разрешено
  op16.cmd debloat -NoFallback         не отключать пакет при отказе удаления
  op16.cmd snapshot                    сделать точку восстановления вручную
  op16.cmd restore -All                вернуть всё, что убирали
  op16.cmd restore -Factory            вернуть заводские приложения
  op16.cmd restore -List               показать точки восстановления
  op16.cmd restore -Point latest       откатить к точке восстановления
  op16.cmd freeze com.example.app      отключить пакет
  op16.cmd unfreeze com.example.app    включить пакет
  op16.cmd notify [-Package a,b]       включить уведомления и каналы
  op16.cmd notify -All3rd              все сторонние приложения
  op16.cmd notify -Mute -Package a     выключить уведомления
  op16.cmd battery                     расход с последней зарядки
  op16.cmd battery -Apply -Package a   режим «Без ограничений»
  op16.cmd search                      поиск по точкам на рабочем столе
  op16.cmd power                       отключить Breeno с кнопки питания
  op16.cmd ads [-Apply] [-Remove]      реклама и аналитика Xiaomi
  op16.cmd autostart                   открыть экран автозапуска Xiaomi
  op16.cmd circle                      Circle to Search: проверка и настройки
  op16.cmd gms                         включить сервисы Google
  op16.cmd install                     установить APK из apks\
  op16.cmd wear                        часы Huawei / Wear OS / OHealth
  op16.cmd root                        совместимость с временным root
  op16.cmd unlock                      условия разблокировки загрузчика
  op16.cmd romwatch -Register          ежедневная проверка новых ROM
  op16.cmd report                      отчёт для 4PDA
  op16.cmd support [-Package a]       диагностический бандл для issue на GitHub

Общие ключи: -Serial <id> (если подключено несколько телефонов).
Перед удалением всегда смотрите plan. Для возврата: restore -All или restore -Point.
'@
}

$Command = 'gui'
if ($args.Count -gt 0) { $Command = ([string]$args[0]).ToLowerInvariant() }

$Opt = @{}
$Pos = @()
$valueOptions = @('tier', 'package', 'serial', 'point')
for ($i = 1; $i -lt $args.Count; $i++) {
    $a = [string]$args[$i]
    if ($a -match '^-([A-Za-z]+)(?::(.+))?$') {
        $name = $Matches[1].ToLowerInvariant()
        if ($Matches[2]) {
            $Opt[$name] = $Matches[2]
        } elseif ($valueOptions -contains $name) {
            if ($i + 1 -lt $args.Count) { $Opt[$name] = [string]$args[++$i] }
        } else {
            $Opt[$name] = $true
        }
    } else {
        $Pos += $a
    }
}
$script:Opt = $Opt
$script:OptSerial = $Opt['serial']

function Has-Opt {
    param([string]$Name)
    return $script:Opt.ContainsKey($Name.ToLowerInvariant())
}

try {
    switch ($Command) {
        'gui' {
            Show-Gui
        }
        'check' {
            Invoke-Check
        }
        'scan' {
            Invoke-Scan -Save | Out-Null
        }
        'plan' {
            $tiers = Split-List $Opt['tier']
            $rec = (Has-Opt 'recommend') -or (-not $tiers -and -not (Has-Opt 'all') -and -not $Opt['package'])
            Invoke-PlanCli -Tiers $tiers -Recommend:$rec -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) -Force:(Has-Opt 'force') -Remove:(Has-Opt 'remove')
        }
        'debloat' {
            $tiers = Split-List $Opt['tier']
            $rec = (Has-Opt 'recommend') -or (-not $tiers -and -not (Has-Opt 'all') -and -not $Opt['package'])
            Invoke-DebloatCli -Tiers $tiers -Recommend:$rec -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) `
                -Freeze:(Has-Opt 'freeze') -Force:(Has-Opt 'force') -Remove:(Has-Opt 'remove') -Apply:(Has-Opt 'apply') -Yes:(Has-Opt 'yes') `
                -Fallback:(-not (Has-Opt 'nofallback'))
        }
        'restore' {
            if (Has-Opt 'point') {
                Restore-ToPoint -Id ([string]$Opt['point'])
            } elseif (Has-Opt 'list') {
                Show-RestorePoints
            } else {
                Invoke-Restore -All:(Has-Opt 'all') -Packages (Split-List $Opt['package']) -Factory:(Has-Opt 'factory')
            }
        }
        'snapshot' {
            Ensure-Device
            $snap = New-RestorePoint -Reason 'manual'
            Ok ('Точка восстановления: ' + $snap.Id)
        }
        'freeze' {
            Invoke-Freeze -Packages $Pos
        }
        'unfreeze' {
            Invoke-Freeze -Packages $Pos -Enable
        }
        'notify' {
            Invoke-NotifyCli -Packages (Split-List $Opt['package']) -All3rd:(Has-Opt 'all3rd') -Mute:(Has-Opt 'mute') -GrantOnly:(Has-Opt 'grantonly')
        }
        'battery' {
            Invoke-BatteryCli -Packages (Split-List $Opt['package']) -Apply:(Has-Opt 'apply')
        }
        'search' {
            Enable-Search
        }
        'power' {
            Disable-PowerAssistant
        }
        'ads' {
            Invoke-Ads -Apply:(Has-Opt 'apply') -Remove:(Has-Opt 'remove')
        }
        'autostart' {
            Invoke-Autostart
        }
        'circle' {
            Show-CircleInfo
        }
        'gms' {
            Enable-Gms
        }
        'install' {
            Install-Apks
        }
        'wear' {
            Show-WearInfo
        }
        'root' {
            Show-RootInfo
        }
        'unlock' {
            Show-UnlockInfo
        }
        'romwatch' {
            $raw = @()
            if ($args.Count -gt 1) { $raw = @($args[1..($args.Count - 1)]) }
            Invoke-RomWatch -Arguments $raw
        }
        'report' {
            [void](New-Report)
        }
        'support' {
            [void](New-SupportBundle -Package $Opt['package'])
        }
        default {
            Show-Help
        }
    }
} catch {
    Write-Ui ('Ошибка: ' + $_.Exception.Message) 'bad'
    exit 1
}
