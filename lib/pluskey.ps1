# pluskey.ps1 - переназначение левой кнопки Плюс (OnePlus Action / Plus Key) через ADB getevent без root.
# Одно нажатие -> скриншот (KEYCODE_SYSRQ), двойное -> Google, удержание -> Circle to Search (MiCTS). Живёт до перезагрузки.

function Get-PlusKeyStatus {
    Ensure-Device
    $dev = (Invoke-Sh 'getevent -lp 2>/dev/null | awk "/^add device/{d=\$NF} /BTN_TRIGGER_HAPPY32/{print d; exit}"' -AllowFail | Out-String).Trim()
    $state = (Invoke-Sh 'settings get system oplus_action_button_switch_state' -AllowFail | Out-String).Trim()
    $pidRaw = (Invoke-Sh 'cat /data/local/tmp/pluskey.pid 2>/dev/null || true' -AllowFail | Out-String).Trim()
    $running = $false
    if ($pidRaw -match '^\d+$') {
        $chk = (Invoke-Sh ('ps -p ' + $pidRaw + ' -o args= 2>/dev/null || true') -AllowFail | Out-String).Trim()
        if ($chk -match 'pluskey_daemon|sh') { $running = $true }
    }
    if (-not $running) {
        $pg = (Invoke-Sh 'ps -A | grep pluskey_daemon || true' -AllowFail | Out-String).Trim()
        if ($pg -match '(\d+)') { $running = $true }
    }
    return [pscustomobject]@{
        Supported = [bool]$dev
        InputDev  = $dev
        SysState  = $state
        Pid       = $(if ($running) { $pidRaw } else { '' })
        Running   = $running
    }
}

function Reset-PlusKeyRuntimeFiles {
    [void](Invoke-Sh 'rm -f /data/local/tmp/pluskey.pid /data/local/tmp/pluskey.log 2>/dev/null; true' -AllowFail)
    $left = (Invoke-Sh '[ -f /data/local/tmp/pluskey.pid ] && echo 1 || echo 0' -AllowFail | Out-String).Trim()
    if ($left -eq '1') {
        try {
            if (Get-Command Invoke-SuShell -ErrorAction SilentlyContinue) {
                [void](Invoke-SuShell 'rm -f /data/local/tmp/pluskey.pid /data/local/tmp/pluskey.log')
            } else {
                [void](Invoke-Sh 'su -c "rm -f /data/local/tmp/pluskey.pid /data/local/tmp/pluskey.log"' -AllowFail)
            }
        } catch { }
    }
}

function Start-PlusKeyDaemon {
    Ensure-Device
    $st = Get-PlusKeyStatus
    if (-not $st.Supported) {
        Warn 'Аппаратная кнопка Плюс (BTN_TRIGGER_HAPPY32) на этом устройстве не обнаружена.'
        return $false
    }
    Head 'Запуск обработчика левой кнопки Плюс (Plus Key -> Скриншот / Google / Circle to Search)'
    [void](Stop-PlusKeyDaemon -Quiet)
    Reset-PlusKeyRuntimeFiles

    $assist = (Invoke-Sh 'cmd role get-role-holders android.app.role.ASSISTANT 2>/dev/null' -AllowFail | Out-String).Trim()
    if ($assist -notmatch 'googlequicksearchbox') {
        [void](Invoke-Sh 'cmd role add-role-holder android.app.role.ASSISTANT com.google.android.googlequicksearchbox 2>/dev/null' -AllowFail)
    }

    if ($st.SysState -and $st.SysState -ne 'null' -and $st.SysState -ne 'nothing') {
        [void](Invoke-Sh ('[ -f /data/local/tmp/pluskey_prev.txt ] || echo "' + $st.SysState + '" > /data/local/tmp/pluskey_prev.txt') -AllowFail)
    }
    [void](Invoke-Sh 'settings put system oplus_action_button_switch_state nothing' -AllowFail)

    $daemonSh = @'
#!/system/bin/sh
DEV=$(getevent -lp 2>/dev/null | awk '/^add device/{d=$NF} /BTN_TRIGGER_HAPPY32/{print d; exit}')
[ -n "$DEV" ] || { echo "NO_PLUS_KEY_DEV"; exit 1; }
P=/data/local/tmp/pluskey.pid
if [ -f "$P" ]; then
  OP=$(cat "$P" 2>/dev/null)
  if [ -n "$OP" ] && [ "$OP" != "$$" ] && kill -0 "$OP" 2>/dev/null; then
    echo "already running pid=$OP"; exit 0
  fi
fi
echo $$ > "$P" 2>/dev/null || true
cmd role add-role-holder android.app.role.ASSISTANT com.google.android.googlequicksearchbox >/dev/null 2>&1 || true
echo "READY dev=$DEV pid=$$"

fire_short()  { input keyevent 120 >/dev/null 2>&1 & }
fire_double() { am start -n com.google.android.googlequicksearchbox/com.google.android.apps.search.googleapp.activity.GoogleAppActivity >/dev/null 2>&1 & }
fire_long()   {
  if pm list packages com.parallelc.micts 2>/dev/null | grep -q com.parallelc.micts; then
    am start -n com.parallelc.micts/.ui.activity.MainActivity >/dev/null 2>&1 &
  else
    am start -n com.google.android.googlequicksearchbox/com.google.android.apps.search.googleapp.activity.GoogleAppActivity >/dev/null 2>&1 &
  fi
}

while :; do
getevent -l "$DEV" | {
  while IFS= read -r line; do
    case "$line" in
      *BTN_TRIGGER_HAPPY32*DOWN*)
        t_end=$(($(date +%s%3N) + 450))
        released=0
        while :; do
          now=$(date +%s%3N)
          rem=$((t_end - now))
          [ "$rem" -le 0 ] && break
          if [ "$rem" -lt 10 ]; then tstr="0.01"; elif [ "$rem" -lt 100 ]; then tstr="0.0$rem"; else tstr="0.$rem"; fi
          if IFS= read -t "$tstr" -r l2; then
            case "$l2" in
              *BTN_TRIGGER_HAPPY32*UP*) released=1; break ;;
            esac
          else
            break
          fi
        done
        if [ "$released" -eq 0 ]; then
          fire_long
          while IFS= read -r l3; do
            case "$l3" in
              *BTN_TRIGGER_HAPPY32*UP*) break ;;
            esac
          done
        else
          t2_end=$(($(date +%s%3N) + 280))
          dbl=0
          while :; do
            now=$(date +%s%3N)
            rem=$((t2_end - now))
            [ "$rem" -le 0 ] && break
            if [ "$rem" -lt 10 ]; then tstr="0.01"; elif [ "$rem" -lt 100 ]; then tstr="0.0$rem"; else tstr="0.$rem"; fi
            if IFS= read -t "$tstr" -r l4; then
              case "$l4" in
                *BTN_TRIGGER_HAPPY32*DOWN*) dbl=1; break ;;
              esac
            else
              break
            fi
          done
          if [ "$dbl" -eq 1 ]; then
            fire_double
            while IFS= read -r l5; do
              case "$l5" in
                *BTN_TRIGGER_HAPPY32*UP*) break ;;
              esac
            done
          else
            fire_short
          fi
        fi
        ;;
    esac
  done
}
sleep 1
done
'@
    $tmpLocal = Join-Path ([IO.Path]::GetTempPath()) ('pluskey_' + ([Guid]::NewGuid().ToString('N').Substring(0, 8)) + '.sh')
    [IO.File]::WriteAllText($tmpLocal, ($daemonSh -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
    try {
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $tmpLocal, '/data/local/tmp/pluskey_daemon.sh') -Timeout 20 -AllowFail)
    } finally {
        if (Test-Path -LiteralPath $tmpLocal) { Remove-Item -LiteralPath $tmpLocal -Force }
    }
    [void](Invoke-Sh 'chmod 0755 /data/local/tmp/pluskey_daemon.sh' -AllowFail)
    $setsidHelp = (Invoke-Sh 'setsid --help 2>&1' -AllowFail | Out-String)
    $launchPrefix = if ($setsidHelp -match '-d') { 'setsid -d' } elseif ($setsidHelp -match 'new session') { 'setsid' } else { 'nohup' }
    [void](Invoke-Sh ($launchPrefix + ' /system/bin/sh /data/local/tmp/pluskey_daemon.sh </dev/null >/data/local/tmp/pluskey.log 2>&1 &') -Timeout 15 -AllowFail)
    Start-Sleep -Milliseconds 800

    $after = Get-PlusKeyStatus
    $logOut = (Invoke-Sh 'tail -n 5 /data/local/tmp/pluskey.log 2>/dev/null || true' -AllowFail | Out-String).Trim()
    if ($logOut) { Say ('  ' + $logOut) }
    if ($after.Running) {
        Ok 'Левая кнопка Плюс активна [До перезагрузки]: Короткое = Скриншот | Двойное = Google | Удержание = Circle to Search'
        return $true
    }
    Warn 'Не удалось подтвердить фоновый процесс pluskey_daemon — проверьте log выше.'
    return $false
}

function Stop-PlusKeyDaemon {
    param([switch]$Quiet)
    Ensure-Device
    if (-not $Quiet) { Head 'Остановка обработчика кнопки Плюс' }
    [void](Invoke-Sh 'P=$(cat /data/local/tmp/pluskey.pid 2>/dev/null || true); [ -n "$P" ] && kill "$P" 2>/dev/null || true; pkill -f "getevent -l /dev/input/event" 2>/dev/null || true; rm -f /data/local/tmp/pluskey.pid' -AllowFail)
    Reset-PlusKeyRuntimeFiles
    $prev = (Invoke-Sh 'cat /data/local/tmp/pluskey_prev.txt 2>/dev/null || true' -AllowFail | Out-String).Trim()
    if ($prev -and $prev -ne 'null') {
        [void](Invoke-Sh ('settings put system oplus_action_button_switch_state ' + $prev) -AllowFail)
    }
    if (-not $Quiet) { Ok 'Обработчик кнопки Плюс остановлен.' }
}

function Test-ShizukuServer {
    $r = (Invoke-Sh 'ps -A 2>/dev/null | grep -q shizuku_server && echo 1 || echo 0' -AllowFail | Out-String).Trim()
    return ($r -eq '1')
}

function Install-PlusKeyPersistence {
    Ensure-Device
    $st = Get-PlusKeyStatus
    if (-not $st.Supported) {
        Warn 'Аппаратная кнопка Плюс (BTN_TRIGGER_HAPPY32) на этом устройстве не обнаружена.'
        return $false
    }
    Head 'Кнопка Плюс: подготовка запуска без ПК (persist)'
    [void](Start-PlusKeyDaemon)

    $startSh = @'
#!/system/bin/sh
D=/data/local/tmp/pluskey_daemon.sh
[ -f "$D" ] || D=/sdcard/PlusKey/pluskey_daemon.sh
[ -f "$D" ] || { echo "pluskey_daemon.sh not found"; exit 1; }
P=/data/local/tmp/pluskey.pid
if [ -f "$P" ] && kill -0 "$(cat "$P" 2>/dev/null)" 2>/dev/null; then
  echo "already running: $(cat "$P")"; exit 0
fi
chmod 0755 "$D" 2>/dev/null
if command -v setsid >/dev/null 2>&1; then
  setsid -d /system/bin/sh "$D" </dev/null >/data/local/tmp/pluskey.log 2>&1 &
else
  nohup /system/bin/sh "$D" </dev/null >/data/local/tmp/pluskey.log 2>&1 &
fi
sleep 0.4
cat /data/local/tmp/pluskey.pid 2>/dev/null
'@

    $readme = @'
Plus Key (OnePlus Action) - запуск без ПК
=========================================

1 нажатие = скриншот, 2 = Google, удержание = Circle to Search (через MiCTS,
com.parallelc.micts). Нужно: MiCTS установлен, Google - ассистент по умолчанию.
Если MiCTS нет - открывается Google.
Простой: 0% CPU, Wake Locks = 0 (getevent спит в do_sys_poll).

Как поднять после перезагрузки БЕЗ компьютера
---------------------------------------------
1. Настройки -> Для разработчиков -> Беспроводная отладка -> включить.
2. Открыть Shizuku -> "Запустить" (сопряжение по Wi-Fi).
3. В a-Shell или Termux:
      rish -c "sh /sdcard/PlusKey/start.sh"

Автозапуск (MacroDroid, без root)
---------------------------------
Триггер: "Device Boot"; действие: "Shell Script" (через Shizuku)
Команда: sh /sdcard/PlusKey/start.sh
Работает, только если телефон перезагружен рядом с домашним Wi-Fi.

С компьютера
------------
toolkit.cmd pluskey -Action start
'@

    $dir = Join-Path ([IO.Path]::GetTempPath()) ('pluskeyp_' + ([Guid]::NewGuid().ToString('N').Substring(0, 8)))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    try {
        $f1 = Join-Path $dir 'start.sh'
        $f2 = Join-Path $dir 'README.txt'
        [IO.File]::WriteAllText($f1, ($startSh -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
        [IO.File]::WriteAllText($f2, ($readme -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
        [void](Invoke-Sh 'mkdir -p /sdcard/PlusKey' -AllowFail)
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $f1, '/sdcard/PlusKey/start.sh') -Timeout 20 -AllowFail)
        [void](Invoke-Adb -Arguments @('-s', $script:Serial, 'push', $f2, '/sdcard/PlusKey/README.txt') -Timeout 20 -AllowFail)
        [void](Invoke-Sh 'cp /data/local/tmp/pluskey_daemon.sh /sdcard/PlusKey/pluskey_daemon.sh 2>/dev/null; chmod 0755 /sdcard/PlusKey/start.sh /sdcard/PlusKey/pluskey_daemon.sh 2>/dev/null' -AllowFail)
    } finally {
        if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    }
    Ok 'Готово: /sdcard/PlusKey/start.sh + README.txt. После ребута: rish -c "sh /sdcard/PlusKey/start.sh"'
    if (Test-ShizukuServer) { Ok 'Shizuku сейчас запущен — запуск без ПК доступен.' }
    else { Warn 'Shizuku не запущен: для запуска без ПК включите Беспроводную отладку и запустите Shizuku.' }
    return $true
}

function Invoke-PlusKeyCli {
    param([string]$Action = 'status')
    Ensure-Device
    $act = if ($Action) { $Action.Trim().ToLowerInvariant() } else { 'status' }
    switch ($act) {
        'start' { [void](Start-PlusKeyDaemon) }
        'stop'  { Stop-PlusKeyDaemon }
        'persist' { [void](Install-PlusKeyPersistence) }
        default {
            $st = Get-PlusKeyStatus
            $persist = ((Invoke-Sh '[ -f /sdcard/PlusKey/start.sh ] && echo 1 || echo 0' -AllowFail | Out-String).Trim() -eq '1')
            $shiz = Test-ShizukuServer
            Head 'Левая кнопка Плюс (Plus Key -> Скриншот / Google / Circle to Search)'
            Say ('  Устройство ввода:   ' + $(if ($st.InputDev) { $st.InputDev + ' (BTN_TRIGGER_HAPPY32)' } else { 'не обнаружено' }))
            Say ('  Режим ColorOS:      ' + $(if ($st.SysState) { $st.SysState } else { '—' }))
            Say ('  Статус обработчика: ' + $(if ($st.Running) { 'ЗАПУЩЕН (PID ' + $st.Pid + ')' } else { 'остановлен' }))
            Say ('  Запуск без ПК:      ' + $(if ($persist) { 'подготовлен (/sdcard/PlusKey/start.sh)' } else { 'не подготовлен (pluskey -Action persist)' }))
            Say ('  Shizuku:            ' + $(if ($shiz) { 'запущен' } else { 'не запущен' }))
        }
    }
}
