# gui.ps1 - оконный интерфейс на WinForms.

function Register-Themed {
    param($Control, [string]$Role)
    if (-not $script:Gui) { return }
    $script:Gui.Themed.Add([pscustomobject]@{ Control = $Control; Role = $Role })
}

function Apply-Theme {
    param($Theme)
    if (-not $script:Gui) { return }
    $script:Gui.Theme = $Theme
    foreach ($t in $script:Gui.Themed) {
        $c = $t.Control
        if (-not $c) { continue }
        try {
            switch ($t.Role) {
                'form'     { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
                'back'     { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
                'panel'    { $c.BackColor = $Theme.Panel; $c.ForeColor = $Theme.Text }
                'panelAlt' { $c.BackColor = $Theme.PanelAlt; $c.ForeColor = $Theme.Text }
                'header'   { $c.BackColor = $Theme.Header }
                'title'    { $c.ForeColor = $Theme.HeaderText }
                'subtitle' { $c.ForeColor = $Theme.HeaderSub }
                'label'    { $c.ForeColor = $Theme.Text }
                'dim'      { $c.ForeColor = $Theme.TextDim }
                'button'   {
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    $c.FlatAppearance.BorderColor = $Theme.Border
                    $c.FlatAppearance.MouseOverBackColor = $Theme.PanelAlt
                }
                'accent'   {
                    $c.BackColor = $Theme.Accent
                    $c.ForeColor = [Drawing.Color]::White
                    $c.FlatAppearance.BorderColor = $Theme.Accent
                    $c.FlatAppearance.MouseOverBackColor = $Theme.AccentHover
                }
                'headerButton' {
                    $c.BackColor = $Theme.Header
                    $c.ForeColor = $Theme.HeaderText
                    $c.FlatAppearance.BorderColor = $Theme.HeaderSub
                    $c.FlatAppearance.MouseOverBackColor = $Theme.Accent
                }
                'textbox'  { $c.BackColor = $Theme.Panel; $c.ForeColor = $Theme.Text }
                'grid'     {
                    $c.BackgroundColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    $c.GridColor = $Theme.GridLine
                    $c.ColumnHeadersDefaultCellStyle.BackColor = $Theme.GridHeader
                    $c.ColumnHeadersDefaultCellStyle.ForeColor = $Theme.GridHeaderText
                    $c.AlternatingRowsDefaultCellStyle.BackColor = $Theme.GridAlt
                    $c.DefaultCellStyle.SelectionBackColor = $Theme.Selection
                    $c.DefaultCellStyle.SelectionForeColor = $Theme.SelectionText
                    $c.DefaultCellStyle.BackColor = $Theme.Panel
                    $c.DefaultCellStyle.ForeColor = $Theme.Text
                }
                'tab'      { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
            }
        } catch { }
    }
    try { [Windows.Forms.Application]::DoEvents() } catch { }
}

function Gui-Status {
    param([string]$Text)
    if ($script:Gui -and $script:Gui.Status) {
        $script:Gui.Status.Text = $Text
        try { [Windows.Forms.Application]::DoEvents() } catch { }
    }
}

function Gui-Busy {
    param([bool]$Busy)
    if (-not $script:Gui) { return }
    $script:Gui.Busy = $Busy
    if ($script:Gui.Form) {
        $script:Gui.Form.Cursor = if ($Busy) { [Windows.Forms.Cursors]::WaitCursor } else { [Windows.Forms.Cursors]::Default }
    }
    foreach ($b in $script:Gui.Buttons) {
        try { $b.Enabled = (-not $Busy) -and $b.Tag -ne 'off' } catch { }
    }
    if ($script:Gui.Progress) {
        try {
            if ($Busy) {
                $script:Gui.Progress.Style = 'Marquee'
                $script:Gui.Progress.MarqueeAnimationSpeed = 30
            } else {
                $script:Gui.Progress.MarqueeAnimationSpeed = 0
                $script:Gui.Progress.Style = 'Continuous'
                $script:Gui.Progress.Value = 0
            }
        } catch { }
    }
    try { [Windows.Forms.Application]::DoEvents() } catch { }
}

function Gui-ShowProfile {
    param($Profile)
    if (-not $script:Gui) { return }
    if ($script:Gui.DeviceInfo -and $Profile) {
        $script:Gui.DeviceInfo.Text = Format-DeviceProfile $Profile
    }
    $badge = $script:Gui.DeviceBadge
    if (-not $badge -or -not $Profile) { return }
    $badge.Text = $Profile.LevelLabel
    $theme = $script:Gui.Theme
    switch ($Profile.Level) {
        'tested'     { $badge.BackColor = $theme.Ok }
        'compatible' { $badge.BackColor = $theme.Info }
        'custom'     { $badge.BackColor = $theme.Warn }
        default      { $badge.BackColor = $theme.Muted }
    }
}

function Gui-Run {
    param([string]$Title, [scriptblock]$Action)
    if ($script:Gui.Busy) { return }
    Gui-Busy $true
    Gui-Status $Title
    try {
        & $Action
    } catch {
        Write-Ui ('Ошибка: ' + (Format-AdbError $_.Exception.Message)) 'bad'
        [void][Windows.Forms.MessageBox]::Show((Format-AdbError $_.Exception.Message), 'OnePlus 16 Toolkit', 'OK', 'Error')
    } finally {
        Gui-Busy $false
        Gui-Status 'Готово'
    }
}

function Get-CheckedPackages {
    param($Grid)
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($row in $Grid.Rows) {
        if ($row.Cells['Pick'].Value -eq $true -and $row.Tag) { $list.Add([string]$row.Tag) }
    }
    return $list.ToArray()
}

function New-GridColumn {
    param($Grid, [string]$Name, [string]$Header, [int]$Weight, [switch]$Check)
    if ($Check) {
        $col = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
        $col.Name = $Name
        $col.HeaderText = $Header
        $col.FillWeight = $Weight
        $col.Width = (S 34)
    } else {
        $col = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $col.Name = $Name
        $col.HeaderText = $Header
        $col.FillWeight = $Weight
        $col.ReadOnly = $true
    }
    [void]$Grid.Columns.Add($col)
}

function New-Grid {
    $theme = $script:Gui.Theme
    $grid = New-Object System.Windows.Forms.DataGridView
    $grid.Dock = 'Fill'
    $grid.AutoGenerateColumns = $false
    $grid.AllowUserToAddRows = $false
    $grid.AllowUserToDeleteRows = $false
    $grid.AllowUserToResizeRows = $false
    $grid.RowHeadersVisible = $false
    $grid.SelectionMode = 'FullRowSelect'
    $grid.MultiSelect = $false
    $grid.AutoSizeColumnsMode = 'Fill'
    $grid.BackgroundColor = $theme.Panel
    $grid.BorderStyle = 'None'
    $grid.RowTemplate.Height = (S 28)
    $grid.Font = New-Object Drawing.Font('Segoe UI', 9)
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersHeight = (S 32)
    $grid.ColumnHeadersHeightSizeMode = 'DisableResizing'
    $grid.ColumnHeadersDefaultCellStyle.BackColor = $theme.GridHeader
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = $theme.GridHeaderText
    $grid.ColumnHeadersDefaultCellStyle.Font = New-Object Drawing.Font('Segoe UI', 9, [Drawing.FontStyle]::Bold)
    $grid.ColumnHeadersDefaultCellStyle.Padding = New-Object Windows.Forms.Padding(5, 0, 0, 0)
    $grid.AlternatingRowsDefaultCellStyle.BackColor = $theme.GridAlt
    $grid.DefaultCellStyle.SelectionBackColor = $theme.Selection
    $grid.DefaultCellStyle.SelectionForeColor = $theme.SelectionText
    $grid.DefaultCellStyle.Padding = New-Object Windows.Forms.Padding(5, 0, 0, 0)
    $grid.GridColor = $theme.GridLine
    $grid.CellBorderStyle = 'SingleHorizontal'
    $grid.Add_CurrentCellDirtyStateChanged({
        param($sender, $e)
        if ($sender.IsCurrentCellDirty) { $sender.CommitEdit([Windows.Forms.DataGridViewDataErrorContexts]::Commit) }
    })
    Register-Themed -Control $grid -Role 'grid'
    return $grid
}

function Gui-FillCleanup {
    if (-not $script:Gui -or -not $script:ScanRows) { return }
    $grid = $script:Gui.CleanGrid
    $filter = [string]$script:Gui.CleanFilter.SelectedItem
    $needle = ''
    if ($script:Gui.CleanSearch) { $needle = ([string]$script:Gui.CleanSearch.Text).Trim().ToLowerInvariant() }
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        $rows = @($script:ScanRows.Values | Sort-Object @{ Expression = { if ($_.Recommend -eq '1') { 0 } else { 1 } } }, Name)
        foreach ($r in $rows) {
            if ($filter -eq 'Рекомендованные') {
                if ($r.Recommend -ne '1' -or -not $r.Optional -or $r.Keep -or $r.HardBlock) { continue }
                if (-not $r.Installed -or $r.Disabled) { continue }
            } elseif ($filter -eq 'Все с описанием') {
                if (-not ($r.Optional -or $r.Keep -or $r.HardBlock -or $r.Preload)) { continue }
            } elseif ($filter -eq 'Уже убраны/отключены') {
                if ($r.Installed -and -not $r.Disabled) { continue }
            }
            if ($needle) {
                $hay = (([string]$r.Name) + ' ' + ([string]$r.Package) + ' ' + ([string]$r.Note)).ToLowerInvariant()
                if (-not $hay.Contains($needle)) { continue }
            }
            $elig = @(Get-Eligibility -Row $r)
            $action = ''
            if ($elig.Count -gt 0) { $action = Format-Action (Get-DefaultAction $r) }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, (Get-RowState $r), $action, $r.Note)
            $grid.Rows[$idx].Tag = $r.Package
            if ($elig.Count -eq 0) {
                $grid.Rows[$idx].Cells['Pick'].ReadOnly = $true
                $grid.Rows[$idx].DefaultCellStyle.ForeColor = $script:Gui.Theme.TextDim
            }
        }
        $script:Gui.CleanCount.Text = 'Строк: ' + $grid.Rows.Count
    } finally {
        $grid.ResumeLayout()
    }
}

function Gui-FillNotify {
    if (-not $script:Gui -or -not $script:ScanRows) { return }
    $grid = $script:Gui.NotifyGrid
    $filter = [string]$script:Gui.NotifyFilter.SelectedItem
    $order = @{}
    for ($i = 0; $i -lt $script:ImportantPackages.Count; $i++) { $order[$script:ImportantPackages[$i]] = $i }
    $rows = @($script:ScanRows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) } |
        Sort-Object @{ Expression = { if ($order.ContainsKey($_.Package)) { $order[$_.Package] } else { 999 } } }, Name)
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        foreach ($r in $rows) {
            if ($filter -eq 'Рабочие и связь' -and -not $order.ContainsKey($r.Package)) { continue }
            if ($filter -eq 'Запрещены' -and $r.Grant -ne $false) { continue }
            $perm = if ($null -eq $r.Grant) { 'нет данных' } elseif ($r.Grant) { 'Разрешены' } else { 'Запрещены' }
            $ch = if ($r.Cats) { 'каналов: ' + $r.Cats.Count } else { 'каналов нет' }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, $perm, $ch)
            $grid.Rows[$idx].Tag = $r.Package
        }
        $script:Gui.NotifyCount.Text = 'Строк: ' + $grid.Rows.Count
    } finally {
        $grid.ResumeLayout()
    }
}

function Gui-FillBattery {
    if (-not $script:Gui -or -not $script:ScanRows) { return }
    $grid = $script:Gui.BatteryGrid
    $usage = $script:Gui.BatteryUsage
    if (-not $usage) { $usage = @() }
    $map = @{}
    foreach ($u in $usage) { $map[$u.Package] = $u.Mah }
    $filter = [string]$script:Gui.BatteryFilter.SelectedItem
    $rows = @($script:ScanRows.Values | Where-Object Installed | Sort-Object @{ Expression = { if ($map.ContainsKey($_.Package)) { $map[$_.Package] } else { 0 } }; Descending = $true }, Name)
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        foreach ($r in $rows) {
            $mah = 0.0
            if ($map.ContainsKey($r.Package)) { $mah = [double]$map[$r.Package] }
            if ($filter -eq 'С расходом' -and $mah -le 0) { continue }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, ('{0:N1}' -f $mah), $r.Note)
            $grid.Rows[$idx].Tag = $r.Package
        }
        $script:Gui.BatteryCount.Text = 'Строк: ' + $grid.Rows.Count
    } finally {
        $grid.ResumeLayout()
    }
}

function Gui-UpdateJournal {
    if (-not $script:Gui) { return }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('=== Журнал действий этого телефона ===')
    $entries = @()
    try { $entries = @(Get-JournalEntries) } catch { }
    if ($entries.Count -gt 0) {
        foreach ($j in ($entries | Select-Object -Last 200)) {
            [void]$sb.AppendLine(('{0}  {1,-10} {2,-10} {3}' -f $j.time, $j.event, $j.action, $j.package))
            if ($j.error) { [void]$sb.AppendLine('    ' + $j.error) }
        }
    } else {
        [void]$sb.AppendLine('журнал пуст')
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('=== ROM watch ===')
    $romLog = Join-Path $script:LogsDir 'romwatch.log'
    if (Test-Path -LiteralPath $romLog) {
        foreach ($l in @(Get-Content -LiteralPath $romLog -Encoding UTF8 -Tail 50 -ErrorAction SilentlyContinue)) { [void]$sb.AppendLine($l) }
    } else {
        [void]$sb.AppendLine('romwatch.log пуст')
    }
    $script:Gui.JournalBox.Text = $sb.ToString()
}

function Gui-FillOverview {
    if (-not $script:Gui) { return }
    $sb = New-Object System.Text.StringBuilder
    $p = $script:DeviceProfile
    if (-not $p) {
        [void]$sb.AppendLine('Телефон ещё не проанализирован.')
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('1. Подключите телефон с включённой отладкой по USB.')
        [void]$sb.AppendLine('2. Нажмите «Найти» и выберите телефон.')
        [void]$sb.AppendLine('3. Нажмите «Анализировать».')
    } else {
        [void]$sb.AppendLine('УСТРОЙСТВО')
        [void]$sb.AppendLine('  Модель:     ' + $p.Model + '  (' + $p.Device + ')')
        [void]$sb.AppendLine('  Прошивка:   ' + (Format-DeviceProfile $p))
        [void]$sb.AppendLine('  Сборка:     ' + $p.Build)
        [void]$sb.AppendLine('  Android:    ' + $p.Android + '  (SDK ' + $p.Sdk + ')')
        [void]$sb.AppendLine('  Регион:     ' + $(if ($p.Region) { $p.Region.ToUpperInvariant() } else { 'не определён' }))
        [void]$sb.AppendLine('  Поддержка:  ' + $p.LevelLabel + ' — ' + $p.Detail)
        [void]$sb.AppendLine('')
        $feat = Get-FeatureSupport -Profile $p
        $on = New-Object System.Collections.Generic.List[string]
        $off = New-Object System.Collections.Generic.List[string]
        $names = [ordered]@{ Notifications = 'уведомления'; Battery = 'батарея'; PowerButton = 'кнопка питания'; SearchDots = 'поиск по точкам'; Ads = 'реклама'; Autostart = 'автозапуск' }
        foreach ($k in $names.Keys) {
            if ($feat[$k]) { $on.Add($names[$k]) } else { $off.Add($names[$k]) }
        }
        [void]$sb.AppendLine('ВОЗМОЖНОСТИ')
        [void]$sb.AppendLine('  Доступно:   ' + $(if ($on.Count -gt 0) { $on -join ', ' } else { 'только анализ и установка APK' }))
        if ($off.Count -gt 0) { [void]$sb.AppendLine('  Недоступно: ' + ($off -join ', ')) }
        [void]$sb.AppendLine('')
    }

    if ($script:ScanRows) {
        $rows = @($script:ScanRows.Values)
        $total = $rows.Count
        $inst = @($rows | Where-Object Installed).Count
        $opt = @($rows | Where-Object Optional).Count
        $dis = @($rows | Where-Object Disabled).Count
        $hard = @($rows | Where-Object HardBlock).Count
        $removedByTool = 0
        try {
            $removedByTool = @(Get-JournalEntries | Where-Object { $_.event -eq 'verified' -and $_.action -in @('Remove', 'Disable') }).Count
        } catch { }
        [void]$sb.AppendLine('СОСТОЯНИЕ')
        [void]$sb.AppendLine('  Пакетов всего:         ' + $total)
        [void]$sb.AppendLine('  В профиле владельца:   ' + $inst)
        [void]$sb.AppendLine('  Кандидатов на очистку: ' + $opt)
        [void]$sb.AppendLine('  Отключено сейчас:      ' + $dis)
        [void]$sb.AppendLine('  Запрещено трогать:     ' + $hard)
        [void]$sb.AppendLine('  Убрано программой:     ' + $removedByTool)
        [void]$sb.AppendLine('')
    }

    $warn = New-Object System.Collections.Generic.List[string]
    if ($script:UninstallRestricted) {
        $warn.Add('Android 17: системные пакеты можно только отключать, удаление требует root.')
    }
    if ($p -and $p.IsXiaomi) {
        $warn.Add('Xiaomi: для нажатий по экрану включите «Отладка по USB (настройки безопасности)», для установки APK — «Установка через USB».')
    }
    if ($p -and $p.Level -in @('unknown', 'custom')) {
        $warn.Add('Прошивка не распознана: очистка списком отключена, указывайте пакеты вручную.')
    }
    if ($warn.Count -gt 0) {
        [void]$sb.AppendLine('ВАЖНО')
        foreach ($w in $warn) { [void]$sb.AppendLine('  ! ' + $w) }
        [void]$sb.AppendLine('')
    }

    [void]$sb.AppendLine('ПОДСКАЗКА')
    [void]$sb.AppendLine('  Перед применением всегда смотрите план на вкладке «Очистка».')
    [void]$sb.AppendLine('  Любое действие можно откатить: вкладка «Откат» или restore -All.')
    $script:Gui.OverviewBox.Text = $sb.ToString()
}

function Gui-FillRestore {
    if (-not $script:Gui) { return }
    $grid = $script:Gui.RestoreGrid
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        $points = @()
        try { $points = @(Get-RestorePoints) } catch { }
        foreach ($pt in $points) {
            [void]$grid.Rows.Add($pt.Id, $pt.Time, $pt.Reason, $pt.Packages)
        }
        $script:Gui.RestoreCount.Text = 'Точек: ' + $grid.Rows.Count
    } finally {
        $grid.ResumeLayout()
    }
}

function Gui-ServiceGroup {
    param([string]$Title, [object[]]$Buttons)
    $theme = $script:Gui.Theme
    $group = New-Object System.Windows.Forms.GroupBox
    $group.Text = $Title
    $group.AutoSize = $true
    $group.AutoSizeMode = 'GrowAndShrink'
    $group.Padding = New-Object Windows.Forms.Padding(8)
    $group.ForeColor = $theme.Text
    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.Dock = 'Fill'
    $flow.AutoSize = $true
    $flow.FlowDirection = 'TopDown'
    $flow.WrapContents = $false
    foreach ($b in $Buttons) {
        $flow.Controls.Add($b)
        $script:Gui.Buttons.Add($b)
    }
    $group.Controls.Add($flow)
    Register-Themed -Control $group -Role 'panel'
    return $group
}

function New-ServiceButton {
    param([string]$Text, [scriptblock]$Click, [switch]$Accent, [switch]$Disabled, [string]$Hint = '')
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Width = (S 245)
    $b.Height = (S 30)
    $b.TextAlign = 'MiddleLeft'
    $b.FlatStyle = 'Flat'
    $b.Cursor = [Windows.Forms.Cursors]::Hand
    if ($Click) { $b.Add_Click($Click) }
    if ($Disabled) {
        $b.Tag = 'off'
        $b.Enabled = $false
        if ($Hint) {
            $tip = New-Object System.Windows.Forms.ToolTip
            $tip.SetToolTip($b, $Hint)
        }
    }
    Register-Themed -Control $b -Role $(if ($Accent) { 'accent' } else { 'button' })
    return $b
}

function Gui-ToggleTheme {
    $next = if ($script:Gui.Theme.Name -eq 'dark') { 'light' } else { 'dark' }
    Set-UiSetting -Name 'theme' -Value $next
    Apply-Theme (Get-Theme $next)
    Gui-ShowProfile $script:DeviceProfile
    Gui-FillCleanup
    Gui-FillNotify
    Gui-FillBattery
}

function Show-Gui {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    try { [Windows.Forms.Application]::EnableVisualStyles() } catch { }

    try {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class Op16Dpi {
    [DllImport("shcore.dll")]
    public static extern int SetProcessDpiAwareness(int value);
    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();
}
'@
        try { [void][Op16Dpi]::SetProcessDpiAwareness(2) } catch { try { [void][Op16Dpi]::SetProcessDPIAware() } catch { } }
    } catch { }

    $script:DpiScale = Get-DpiScale
    $themeName = [string](Get-UiSetting -Name 'theme' -Default 'light')
    if ($env:OP16_GUI_THEME) { $themeName = [string]$env:OP16_GUI_THEME }
    $theme = Get-Theme $themeName

    $script:GuiActive = $true
    $script:Gui = @{
        Busy         = $false
        Buttons      = New-Object System.Collections.Generic.List[object]
        Themed       = New-Object System.Collections.Generic.List[object]
        Devices      = @()
        BatteryUsage = @()
        Theme        = $theme
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'OnePlus 16 Toolkit ' + $script:Version
    $form.StartPosition = 'CenterScreen'
    $form.Size = New-Object Drawing.Size((S 1220), (S 820))
    $form.MinimumSize = New-Object Drawing.Size((S 1040), (S 700))
    $form.Font = New-Object Drawing.Font('Segoe UI', 9)
    $form.BackColor = $theme.Back
    $form.ForeColor = $theme.Text
    $script:Gui.Form = $form
    Register-Themed -Control $form -Role 'form'

    $root = New-Object System.Windows.Forms.TableLayoutPanel
    $root.Dock = 'Fill'
    $root.ColumnCount = 1
    $root.RowCount = 4
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 72))))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 54))))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 30))))
    $form.Controls.Add($root)
    Register-Themed -Control $root -Role 'back'

    # --- шапка ---
    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = 'Fill'
    $header.BackColor = $theme.Header
    $root.Controls.Add($header, 0, 0)
    Register-Themed -Control $header -Role 'header'

    $headerLayout = New-Object System.Windows.Forms.TableLayoutPanel
    $headerLayout.Dock = 'Fill'
    $headerLayout.ColumnCount = 3
    $headerLayout.RowCount = 1
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 130))))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 120))))
    $header.Controls.Add($headerLayout)

    $headerText = New-Object System.Windows.Forms.TableLayoutPanel
    $headerText.Dock = 'Fill'
    $headerText.ColumnCount = 1
    $headerText.RowCount = 2
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $headerLayout.Controls.Add($headerText, 0, 0)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'OnePlus 16 Toolkit'
    $title.Font = New-Object Drawing.Font('Segoe UI', 17, [Drawing.FontStyle]::Bold)
    $title.ForeColor = $theme.HeaderText
    $title.Dock = 'Fill'
    $title.TextAlign = 'MiddleLeft'
    $title.Margin = New-Object Windows.Forms.Padding((S 22), (S 6), 0, 0)
    $headerText.Controls.Add($title, 0, 0)
    Register-Themed -Control $title -Role 'title'

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = 'ColorOS, OxygenOS, Realme UI и HyperOS без root: очистка, уведомления, батарея, откат'
    $subtitle.Font = New-Object Drawing.Font('Segoe UI', 9)
    $subtitle.ForeColor = $theme.HeaderSub
    $subtitle.Dock = 'Fill'
    $subtitle.TextAlign = 'MiddleLeft'
    $subtitle.Margin = New-Object Windows.Forms.Padding((S 24), 0, 0, (S 4))
    $headerText.Controls.Add($subtitle, 0, 1)
    Register-Themed -Control $subtitle -Role 'subtitle'

    $btnTheme = New-Object System.Windows.Forms.Button
    $btnTheme.Text = 'Тема'
    $btnTheme.Width = (S 110)
    $btnTheme.Height = (S 28)
    $btnTheme.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 10), 0)
    $btnTheme.FlatStyle = 'Flat'
    $btnTheme.UseVisualStyleBackColor = $false
    $btnTheme.BackColor = $theme.Header
    $btnTheme.ForeColor = $theme.HeaderText
    $btnTheme.FlatAppearance.BorderColor = $theme.HeaderSub
    $btnTheme.FlatAppearance.MouseOverBackColor = $theme.Accent
    $btnTheme.Add_Click({ Gui-ToggleTheme })
    $headerLayout.Controls.Add($btnTheme, 1, 0)
    $script:Gui.Buttons.Add($btnTheme)
    Register-Themed -Control $btnTheme -Role 'headerButton'

    $ver = New-Object System.Windows.Forms.Label
    $ver.Text = 'v' + $script:Version
    $ver.Font = New-Object Drawing.Font('Segoe UI', 9)
    $ver.ForeColor = $theme.HeaderSub
    $ver.Dock = 'Fill'
    $ver.TextAlign = 'MiddleRight'
    $ver.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 20), 0)
    $headerLayout.Controls.Add($ver, 2, 0)
    Register-Themed -Control $ver -Role 'subtitle'

    # --- строка устройства ---
    $devBar = New-Object System.Windows.Forms.TableLayoutPanel
    $devBar.Dock = 'Fill'
    $devBar.ColumnCount = 2
    $devBar.RowCount = 1
    $devBar.BackColor = $theme.Panel
    $devBar.Padding = New-Object Windows.Forms.Padding((S 14), (S 8), (S 14), (S 6))
    [void]$devBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$devBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    $root.Controls.Add($devBar, 0, 1)
    Register-Themed -Control $devBar -Role 'panel'

    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.AutoSize = $true
    $flow.Dock = 'Fill'
    $flow.WrapContents = $false
    $devBar.Controls.Add($flow, 0, 0)

    $lblDevice = New-Object System.Windows.Forms.Label
    $lblDevice.Text = 'Телефон:'
    $lblDevice.AutoSize = $true
    $lblDevice.Margin = New-Object Windows.Forms.Padding(0, (S 7), (S 6), 0)
    $flow.Controls.Add($lblDevice)
    Register-Themed -Control $lblDevice -Role 'label'

    $deviceBox = New-Object System.Windows.Forms.ComboBox
    $deviceBox.DropDownStyle = 'DropDownList'
    $deviceBox.Width = (S 300)
    $deviceBox.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 8), 0)
    $flow.Controls.Add($deviceBox)
    $script:Gui.DeviceBox = $deviceBox

    $btnFind = New-Object System.Windows.Forms.Button
    $btnFind.Text = 'Найти'
    $btnFind.Width = (S 84)
    $btnFind.Height = (S 28)
    $btnFind.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0)
    $btnFind.FlatStyle = 'Flat'
    $btnFind.Add_Click({ Gui-Find })
    $flow.Controls.Add($btnFind)
    $script:Gui.Buttons.Add($btnFind)
    Register-Themed -Control $btnFind -Role 'button'

    $btnScan = New-Object System.Windows.Forms.Button
    $btnScan.Text = 'Анализировать'
    $btnScan.Width = (S 124)
    $btnScan.Height = (S 28)
    $btnScan.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0)
    $btnScan.FlatStyle = 'Flat'
    $btnScan.Add_Click({ Gui-Scan })
    $flow.Controls.Add($btnScan)
    $script:Gui.Buttons.Add($btnScan)
    Register-Themed -Control $btnScan -Role 'accent'

    $btnHelp = New-Object System.Windows.Forms.Button
    $btnHelp.Text = 'Справка'
    $btnHelp.Width = (S 90)
    $btnHelp.Height = (S 28)
    $btnHelp.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 10), 0)
    $btnHelp.FlatStyle = 'Flat'
    $btnHelp.Add_Click({
        $text = "1. Подключите телефон, включите отладку по USB и подтвердите запрос.`r`n" +
                "2. Нажмите «Найти», выберите телефон, нажмите «Анализировать».`r`n" +
                "3. «Очистка»: отметьте приложения, выберите «Убирать» или «Отключать», примените.`r`n" +
                "4. «Уведомления»: отметьте нужные приложения и включите. Экран должен быть разблокирован.`r`n" +
                "5. «Батарея»: отметьте приложения и разрешите работу без ограничений.`r`n" +
                "6. «Сервис»: GMS, реклама, автозапуск, часы, APK, root, ROM.`r`n" +
                "7. Если что-то не так — вкладка «Откат» или «Вернуть всё».`r`n`r`n" +
                "Программа меняет настройки телефона на ваш страх и риск. Подробности — README.md и docs\."
        [void][Windows.Forms.MessageBox]::Show($text, 'Краткая инструкция', 'OK', 'Information')
    })
    $flow.Controls.Add($btnHelp)
    $script:Gui.Buttons.Add($btnHelp)
    Register-Themed -Control $btnHelp -Role 'button'

    $badge = New-Object System.Windows.Forms.Label
    $badge.Text = 'Не проверено'
    $badge.AutoSize = $false
    $badge.Size = New-Object Drawing.Size((S 146), (S 24))
    $badge.TextAlign = 'MiddleCenter'
    $badge.Font = New-Object Drawing.Font('Segoe UI', 8, [Drawing.FontStyle]::Bold)
    $badge.BackColor = $theme.Muted
    $badge.ForeColor = [Drawing.Color]::White
    $badge.Margin = New-Object Windows.Forms.Padding((S 2), (S 4), (S 10), 0)
    $flow.Controls.Add($badge)
    $script:Gui.DeviceBadge = $badge

    $deviceInfo = New-Object System.Windows.Forms.Label
    $deviceInfo.Text = 'Подключите телефон с включённой отладкой по USB.'
    $deviceInfo.Dock = 'Fill'
    $deviceInfo.TextAlign = 'MiddleLeft'
    $deviceInfo.AutoEllipsis = $true
    $deviceInfo.ForeColor = $theme.TextDim
    $deviceInfo.Margin = New-Object Windows.Forms.Padding((S 6), (S 4), 0, 0)
    $devBar.Controls.Add($deviceInfo, 1, 0)
    $script:Gui.DeviceInfo = $deviceInfo
    Register-Themed -Control $deviceInfo -Role 'dim'

    $tabs = New-Object System.Windows.Forms.TabControl
    $script:Gui.Tabs = $tabs
    $tabs.Dock = 'Fill'
    $root.Controls.Add($tabs, 0, 2)

    # --- Обзор ---
    $pageOverview = New-Object System.Windows.Forms.TabPage
    $pageOverview.Text = 'Обзор'
    $pageOverview.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageOverview)
    Register-Themed -Control $pageOverview -Role 'tab'
    $overviewBox = New-Object System.Windows.Forms.TextBox
    $overviewBox.Multiline = $true
    $overviewBox.ReadOnly = $true
    $overviewBox.Dock = 'Fill'
    $overviewBox.ScrollBars = 'Both'
    $overviewBox.Font = New-Object Drawing.Font('Consolas', 10)
    $pageOverview.Controls.Add($overviewBox)
    $script:Gui.OverviewBox = $overviewBox
    Register-Themed -Control $overviewBox -Role 'textbox'

    # --- Очистка ---
    $pageClean = New-Object System.Windows.Forms.TabPage
    $pageClean.Text = 'Очистка'
    $pageClean.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageClean)
    Register-Themed -Control $pageClean -Role 'tab'
    $layClean = New-Object System.Windows.Forms.TableLayoutPanel
    $layClean.Dock = 'Fill'
    $layClean.ColumnCount = 1
    $layClean.RowCount = 2
    [void]$layClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 72))))
    [void]$layClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageClean.Controls.Add($layClean)

    $barClean = New-Object System.Windows.Forms.TableLayoutPanel
    $barClean.Dock = 'Fill'
    $barClean.ColumnCount = 1
    $barClean.RowCount = 2
    [void]$barClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 34))))
    [void]$barClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $layClean.Controls.Add($barClean, 0, 0)

    $barCleanTop = New-Object System.Windows.Forms.FlowLayoutPanel
    $barCleanTop.Dock = 'Fill'
    $barCleanTop.WrapContents = $false
    $barClean.Controls.Add($barCleanTop, 0, 0)

    $barCleanBottom = New-Object System.Windows.Forms.FlowLayoutPanel
    $barCleanBottom.Dock = 'Fill'
    $barCleanBottom.WrapContents = $false
    $barClean.Controls.Add($barCleanBottom, 0, 1)

    $cleanFilter = New-Object System.Windows.Forms.ComboBox
    $cleanFilter.DropDownStyle = 'DropDownList'
    $cleanFilter.Width = (S 190)
    [void]$cleanFilter.Items.AddRange(@('Рекомендованные', 'Все с описанием', 'Уже убраны/отключены', 'Все пакеты'))
    $cleanFilter.SelectedIndex = 0
    $cleanFilter.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 6), 0)
    $cleanFilter.Add_SelectedIndexChanged({ Gui-FillCleanup })
    $barCleanTop.Controls.Add($cleanFilter)
    $script:Gui.CleanFilter = $cleanFilter

    $lblSearch = New-Object System.Windows.Forms.Label
    $lblSearch.Text = 'Поиск:'
    $lblSearch.AutoSize = $true
    $lblSearch.Margin = New-Object Windows.Forms.Padding((S 4), (S 9), (S 4), 0)
    $barCleanTop.Controls.Add($lblSearch)
    Register-Themed -Control $lblSearch -Role 'label'

    $cleanSearch = New-Object System.Windows.Forms.TextBox
    $cleanSearch.Width = (S 150)
    $cleanSearch.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 6), 0)
    $cleanSearch.Add_TextChanged({ Gui-FillCleanup })
    $barCleanTop.Controls.Add($cleanSearch)
    $script:Gui.CleanSearch = $cleanSearch

    $btnRecommend = New-Object System.Windows.Forms.Button
    $btnRecommend.Text = 'Отметить рекомендованные'
    $btnRecommend.Width = (S 190)
    $btnRecommend.Height = (S 26)
    $btnRecommend.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRecommend.FlatStyle = 'Flat'
    $btnRecommend.Add_Click({
        $grid = $script:Gui.CleanGrid
        foreach ($row in $grid.Rows) {
            if ($row.Cells['Pick'].ReadOnly) { continue }
            $action = $row.Cells['Action'].Value
            if (-not $action -or $action -eq 'Вернуть') { continue }
            $row.Cells['Pick'].Value = $true
        }
    })
    $barCleanTop.Controls.Add($btnRecommend)
    $script:Gui.Buttons.Add($btnRecommend)
    Register-Themed -Control $btnRecommend -Role 'button'

    $btnUncheck = New-Object System.Windows.Forms.Button
    $btnUncheck.Text = 'Снять все'
    $btnUncheck.Width = (S 90)
    $btnUncheck.Height = (S 26)
    $btnUncheck.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnUncheck.FlatStyle = 'Flat'
    $btnUncheck.Add_Click({
        foreach ($row in $script:Gui.CleanGrid.Rows) { $row.Cells['Pick'].Value = $false }
    })
    $barCleanTop.Controls.Add($btnUncheck)
    $script:Gui.Buttons.Add($btnUncheck)
    Register-Themed -Control $btnUncheck -Role 'button'

    $rbRemove = New-Object System.Windows.Forms.RadioButton
    $rbRemove.Text = 'Убирать'
    $rbRemove.Checked = $true
    $rbRemove.AutoSize = $true
    $rbRemove.Margin = New-Object Windows.Forms.Padding((S 6), (S 7), (S 4), 0)
    $barCleanBottom.Controls.Add($rbRemove)
    $script:Gui.RbRemove = $rbRemove
    Register-Themed -Control $rbRemove -Role 'label'

    $rbDisable = New-Object System.Windows.Forms.RadioButton
    $rbDisable.Text = 'Отключать'
    $rbDisable.AutoSize = $true
    $rbDisable.Margin = New-Object Windows.Forms.Padding(0, (S 7), (S 6), 0)
    $barCleanBottom.Controls.Add($rbDisable)
    $script:Gui.RbDisable = $rbDisable
    Register-Themed -Control $rbDisable -Role 'label'

    $chkFallback = New-Object System.Windows.Forms.CheckBox
    $chkFallback.Text = 'При отказе пробовать запасной способ'
    $chkFallback.Checked = $true
    $chkFallback.AutoSize = $true
    $chkFallback.Margin = New-Object Windows.Forms.Padding((S 6), (S 7), (S 6), 0)
    $barCleanBottom.Controls.Add($chkFallback)
    $script:Gui.ChkFallback = $chkFallback
    Register-Themed -Control $chkFallback -Role 'label'

    $btnApplyClean = New-Object System.Windows.Forms.Button
    $btnApplyClean.Text = 'Применить'
    $btnApplyClean.Width = (S 110)
    $btnApplyClean.Height = (S 26)
    $btnApplyClean.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnApplyClean.FlatStyle = 'Flat'
    $btnApplyClean.Add_Click({ Gui-ApplyCleanup })
    $barCleanBottom.Controls.Add($btnApplyClean)
    $script:Gui.Buttons.Add($btnApplyClean)
    Register-Themed -Control $btnApplyClean -Role 'accent'

    $btnRestoreAll = New-Object System.Windows.Forms.Button
    $btnRestoreAll.Text = 'Вернуть всё'
    $btnRestoreAll.Width = (S 110)
    $btnRestoreAll.Height = (S 26)
    $btnRestoreAll.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRestoreAll.FlatStyle = 'Flat'
    $btnRestoreAll.Add_Click({ Gui-RestoreAll })
    $barCleanBottom.Controls.Add($btnRestoreAll)
    $script:Gui.Buttons.Add($btnRestoreAll)
    Register-Themed -Control $btnRestoreAll -Role 'button'

    $cleanCount = New-Object System.Windows.Forms.Label
    $cleanCount.AutoSize = $true
    $cleanCount.Text = 'Строк: 0'
    $cleanCount.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $barCleanTop.Controls.Add($cleanCount)
    $script:Gui.CleanCount = $cleanCount
    Register-Themed -Control $cleanCount -Role 'dim'

    $cleanGrid = New-Grid
    New-GridColumn -Grid $cleanGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $cleanGrid -Name 'Name' -Header 'Приложение' -Weight 26
    New-GridColumn -Grid $cleanGrid -Name 'Package' -Header 'Пакет' -Weight 26
    New-GridColumn -Grid $cleanGrid -Name 'State' -Header 'Состояние' -Weight 26
    New-GridColumn -Grid $cleanGrid -Name 'Action' -Header 'Действие' -Weight 10
    New-GridColumn -Grid $cleanGrid -Name 'Note' -Header 'Примечание' -Weight 20
    $layClean.Controls.Add($cleanGrid, 0, 1)
    $script:Gui.CleanGrid = $cleanGrid

    # --- Уведомления ---
    $pageNotify = New-Object System.Windows.Forms.TabPage
    $pageNotify.Text = 'Уведомления'
    $pageNotify.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageNotify)
    Register-Themed -Control $pageNotify -Role 'tab'
    $layNotify = New-Object System.Windows.Forms.TableLayoutPanel
    $layNotify.Dock = 'Fill'
    $layNotify.ColumnCount = 1
    $layNotify.RowCount = 2
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageNotify.Controls.Add($layNotify)

    $barNotify = New-Object System.Windows.Forms.FlowLayoutPanel
    $barNotify.Dock = 'Fill'
    $barNotify.WrapContents = $false
    $layNotify.Controls.Add($barNotify, 0, 0)

    $notifyFilter = New-Object System.Windows.Forms.ComboBox
    $notifyFilter.DropDownStyle = 'DropDownList'
    $notifyFilter.Width = (S 170)
    [void]$notifyFilter.Items.AddRange(@('Все с уведомлениями', 'Рабочие и связь', 'Запрещены'))
    $notifyFilter.SelectedIndex = 0
    $notifyFilter.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 6), 0)
    $notifyFilter.Add_SelectedIndexChanged({ Gui-FillNotify })
    $barNotify.Controls.Add($notifyFilter)
    $script:Gui.NotifyFilter = $notifyFilter

    $btnEnableNotify = New-Object System.Windows.Forms.Button
    $btnEnableNotify.Text = 'Включить выбранные'
    $btnEnableNotify.Width = (S 150)
    $btnEnableNotify.Height = (S 26)
    $btnEnableNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnEnableNotify.FlatStyle = 'Flat'
    $btnEnableNotify.Add_Click({ Gui-ApplyNotify -Mute:$false })
    $barNotify.Controls.Add($btnEnableNotify)
    $script:Gui.Buttons.Add($btnEnableNotify)
    Register-Themed -Control $btnEnableNotify -Role 'accent'

    $btnMuteNotify = New-Object System.Windows.Forms.Button
    $btnMuteNotify.Text = 'Выключить выбранные'
    $btnMuteNotify.Width = (S 160)
    $btnMuteNotify.Height = (S 26)
    $btnMuteNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnMuteNotify.FlatStyle = 'Flat'
    $btnMuteNotify.Add_Click({ Gui-ApplyNotify -Mute:$true })
    $barNotify.Controls.Add($btnMuteNotify)
    $script:Gui.Buttons.Add($btnMuteNotify)
    Register-Themed -Control $btnMuteNotify -Role 'button'

    $btnRefreshNotify = New-Object System.Windows.Forms.Button
    $btnRefreshNotify.Text = 'Обновить'
    $btnRefreshNotify.Width = (S 90)
    $btnRefreshNotify.Height = (S 26)
    $btnRefreshNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRefreshNotify.FlatStyle = 'Flat'
    $btnRefreshNotify.Add_Click({ Gui-RefreshNotifications })
    $barNotify.Controls.Add($btnRefreshNotify)
    $script:Gui.Buttons.Add($btnRefreshNotify)
    Register-Themed -Control $btnRefreshNotify -Role 'button'

    $notifyCount = New-Object System.Windows.Forms.Label
    $notifyCount.AutoSize = $true
    $notifyCount.Text = 'Строк: 0'
    $notifyCount.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $barNotify.Controls.Add($notifyCount)
    $script:Gui.NotifyCount = $notifyCount
    Register-Themed -Control $notifyCount -Role 'dim'

    $notifyGrid = New-Grid
    New-GridColumn -Grid $notifyGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $notifyGrid -Name 'Name' -Header 'Приложение' -Weight 34
    New-GridColumn -Grid $notifyGrid -Name 'Package' -Header 'Пакет' -Weight 30
    New-GridColumn -Grid $notifyGrid -Name 'Perm' -Header 'Разрешение' -Weight 12
    New-GridColumn -Grid $notifyGrid -Name 'Channels' -Header 'Каналы' -Weight 14
    $layNotify.Controls.Add($notifyGrid, 0, 1)
    $script:Gui.NotifyGrid = $notifyGrid

    # --- Батарея ---
    $pageBattery = New-Object System.Windows.Forms.TabPage
    $pageBattery.Text = 'Батарея'
    $pageBattery.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageBattery)
    Register-Themed -Control $pageBattery -Role 'tab'
    $layBattery = New-Object System.Windows.Forms.TableLayoutPanel
    $layBattery.Dock = 'Fill'
    $layBattery.ColumnCount = 1
    $layBattery.RowCount = 2
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageBattery.Controls.Add($layBattery)

    $barBattery = New-Object System.Windows.Forms.FlowLayoutPanel
    $barBattery.Dock = 'Fill'
    $barBattery.WrapContents = $false
    $layBattery.Controls.Add($barBattery, 0, 0)

    $batteryFilter = New-Object System.Windows.Forms.ComboBox
    $batteryFilter.DropDownStyle = 'DropDownList'
    $batteryFilter.Width = (S 130)
    [void]$batteryFilter.Items.AddRange(@('С расходом', 'Все'))
    $batteryFilter.SelectedIndex = 0
    $batteryFilter.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 6), 0)
    $batteryFilter.Add_SelectedIndexChanged({ Gui-FillBattery })
    $barBattery.Controls.Add($batteryFilter)
    $script:Gui.BatteryFilter = $batteryFilter

    $btnUsage = New-Object System.Windows.Forms.Button
    $btnUsage.Text = 'Показать расход'
    $btnUsage.Width = (S 125)
    $btnUsage.Height = (S 26)
    $btnUsage.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnUsage.FlatStyle = 'Flat'
    $btnUsage.Add_Click({ Gui-RefreshBattery })
    $barBattery.Controls.Add($btnUsage)
    $script:Gui.Buttons.Add($btnUsage)
    Register-Themed -Control $btnUsage -Role 'button'

    $btnUnrestricted = New-Object System.Windows.Forms.Button
    $btnUnrestricted.Text = 'Без ограничений'
    $btnUnrestricted.Width = (S 135)
    $btnUnrestricted.Height = (S 26)
    $btnUnrestricted.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnUnrestricted.FlatStyle = 'Flat'
    $btnUnrestricted.Add_Click({ Gui-ApplyBattery })
    $barBattery.Controls.Add($btnUnrestricted)
    $script:Gui.Buttons.Add($btnUnrestricted)
    Register-Themed -Control $btnUnrestricted -Role 'accent'

    $batteryCount = New-Object System.Windows.Forms.Label
    $batteryCount.AutoSize = $true
    $batteryCount.Text = 'Строк: 0'
    $batteryCount.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $barBattery.Controls.Add($batteryCount)
    $script:Gui.BatteryCount = $batteryCount
    Register-Themed -Control $batteryCount -Role 'dim'

    $batteryGrid = New-Grid
    New-GridColumn -Grid $batteryGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $batteryGrid -Name 'Name' -Header 'Приложение' -Weight 32
    New-GridColumn -Grid $batteryGrid -Name 'Package' -Header 'Пакет' -Weight 30
    New-GridColumn -Grid $batteryGrid -Name 'Mah' -Header 'mAh' -Weight 10
    New-GridColumn -Grid $batteryGrid -Name 'Note' -Header 'Примечание' -Weight 23
    $layBattery.Controls.Add($batteryGrid, 0, 1)
    $script:Gui.BatteryGrid = $batteryGrid

    # --- Откат ---
    $pageRestore = New-Object System.Windows.Forms.TabPage
    $pageRestore.Text = 'Откат'
    $pageRestore.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageRestore)
    Register-Themed -Control $pageRestore -Role 'tab'
    $layRestore = New-Object System.Windows.Forms.TableLayoutPanel
    $layRestore.Dock = 'Fill'
    $layRestore.ColumnCount = 1
    $layRestore.RowCount = 2
    [void]$layRestore.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$layRestore.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageRestore.Controls.Add($layRestore)

    $barRestore = New-Object System.Windows.Forms.FlowLayoutPanel
    $barRestore.Dock = 'Fill'
    $barRestore.WrapContents = $false
    $layRestore.Controls.Add($barRestore, 0, 0)

    $btnRestorePoint = New-Object System.Windows.Forms.Button
    $btnRestorePoint.Text = 'Откатить к выбранной'
    $btnRestorePoint.Width = (S 170)
    $btnRestorePoint.Height = (S 26)
    $btnRestorePoint.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRestorePoint.FlatStyle = 'Flat'
    $btnRestorePoint.Add_Click({ Gui-RestorePoint })
    $barRestore.Controls.Add($btnRestorePoint)
    $script:Gui.Buttons.Add($btnRestorePoint)
    Register-Themed -Control $btnRestorePoint -Role 'accent'

    $btnSnapshot = New-Object System.Windows.Forms.Button
    $btnSnapshot.Text = 'Создать точку'
    $btnSnapshot.Width = (S 120)
    $btnSnapshot.Height = (S 26)
    $btnSnapshot.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnSnapshot.FlatStyle = 'Flat'
    $btnSnapshot.Add_Click({ Gui-Run 'Создаю точку восстановления…' { $s = New-RestorePoint -Reason 'manual'; Ok ('Точка: ' + $s.Id); Gui-FillRestore } })
    $barRestore.Controls.Add($btnSnapshot)
    $script:Gui.Buttons.Add($btnSnapshot)
    Register-Themed -Control $btnSnapshot -Role 'button'

    $btnRestoreJournal = New-Object System.Windows.Forms.Button
    $btnRestoreJournal.Text = 'Вернуть всё по журналу'
    $btnRestoreJournal.Width = (S 175)
    $btnRestoreJournal.Height = (S 26)
    $btnRestoreJournal.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRestoreJournal.FlatStyle = 'Flat'
    $btnRestoreJournal.Add_Click({ Gui-RestoreAll })
    $barRestore.Controls.Add($btnRestoreJournal)
    $script:Gui.Buttons.Add($btnRestoreJournal)
    Register-Themed -Control $btnRestoreJournal -Role 'button'

    $btnRestoreFactory = New-Object System.Windows.Forms.Button
    $btnRestoreFactory.Text = 'Вернуть заводские'
    $btnRestoreFactory.Width = (S 150)
    $btnRestoreFactory.Height = (S 26)
    $btnRestoreFactory.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRestoreFactory.FlatStyle = 'Flat'
    $btnRestoreFactory.Add_Click({ Gui-RestoreFactory })
    $barRestore.Controls.Add($btnRestoreFactory)
    $script:Gui.Buttons.Add($btnRestoreFactory)
    Register-Themed -Control $btnRestoreFactory -Role 'button'

    $btnRefreshRestore = New-Object System.Windows.Forms.Button
    $btnRefreshRestore.Text = 'Обновить'
    $btnRefreshRestore.Width = (S 90)
    $btnRefreshRestore.Height = (S 26)
    $btnRefreshRestore.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnRefreshRestore.FlatStyle = 'Flat'
    $btnRefreshRestore.Add_Click({ Gui-FillRestore })
    $barRestore.Controls.Add($btnRefreshRestore)
    $script:Gui.Buttons.Add($btnRefreshRestore)
    Register-Themed -Control $btnRefreshRestore -Role 'button'

    $restoreCount = New-Object System.Windows.Forms.Label
    $restoreCount.AutoSize = $true
    $restoreCount.Text = 'Точек: 0'
    $restoreCount.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $barRestore.Controls.Add($restoreCount)
    $script:Gui.RestoreCount = $restoreCount
    Register-Themed -Control $restoreCount -Role 'dim'

    $restoreGrid = New-Grid
    New-GridColumn -Grid $restoreGrid -Name 'Id' -Header 'Точка' -Weight 20
    New-GridColumn -Grid $restoreGrid -Name 'Time' -Header 'Время' -Weight 25
    New-GridColumn -Grid $restoreGrid -Name 'Reason' -Header 'Причина' -Weight 25
    New-GridColumn -Grid $restoreGrid -Name 'Packages' -Header 'Пакетов' -Weight 12
    $layRestore.Controls.Add($restoreGrid, 0, 1)
    $script:Gui.RestoreGrid = $restoreGrid

    # --- Сервис ---
    $pageService = New-Object System.Windows.Forms.TabPage
    $pageService.Text = 'Сервис'
    $pageService.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageService)
    Register-Themed -Control $pageService -Role 'tab'
    $serviceFlow = New-Object System.Windows.Forms.FlowLayoutPanel
    $serviceFlow.Dock = 'Fill'
    $serviceFlow.AutoScroll = $true
    $serviceFlow.WrapContents = $true
    $pageService.Controls.Add($serviceFlow)

    $gGoogle = Gui-ServiceGroup -Title 'Google' -Buttons @(
        (New-ServiceButton 'Включить GMS и проверить Play' { Gui-Run 'GMS' { Enable-Gms } }),
        (New-ServiceButton 'Circle to Search' { Gui-Run 'Circle to Search' { Show-CircleInfo } })
    )
    $serviceFlow.Controls.Add($gGoogle)

    $gXiaomi = Gui-ServiceGroup -Title 'Xiaomi' -Buttons @(
        (New-ServiceButton 'Убрать рекламу и аналитику' { Gui-Run 'Реклама' { Invoke-Ads } } -Accent),
        (New-ServiceButton 'Открыть автозапуск' { Gui-Run 'Автозапуск' { Invoke-Autostart } }),
        (New-ServiceButton 'Отключить рекламные пакеты' { Gui-Run 'Реклама' { Invoke-Ads -Apply } })
    )
    $serviceFlow.Controls.Add($gXiaomi)

    $gHome = Gui-ServiceGroup -Title 'Рабочий стол и кнопка' -Buttons @(
        (New-ServiceButton 'Включить поиск по точкам' { Gui-Run 'Поиск по точкам' { Enable-Search } }),
        (New-ServiceButton 'Отключить Breeno с кнопки' { Gui-Run 'Кнопка питания' { Disable-PowerAssistant } })
    )
    $serviceFlow.Controls.Add($gHome)

    $gWear = Gui-ServiceGroup -Title 'Часы' -Buttons @(
        (New-ServiceButton 'Проверить и настроить часы' { Gui-Run 'Часы' { Show-WearInfo } })
    )
    $serviceFlow.Controls.Add($gWear)

    $gApk = Gui-ServiceGroup -Title 'Приложения' -Buttons @(
        (New-ServiceButton 'Установить APK из apks\' { Gui-Run 'Установка APK' { Install-Apks } })
    )
    $serviceFlow.Controls.Add($gApk)

    $gRoot = Gui-ServiceGroup -Title 'Root и загрузчик' -Buttons @(
        (New-ServiceButton 'Проверить совместимость root' { Gui-Run 'Root' { Show-RootInfo } }),
        (New-ServiceButton 'Условия разблокировки' { Gui-Run 'Загрузчик' { Show-UnlockInfo } })
    )
    $serviceFlow.Controls.Add($gRoot)

    $gRom = Gui-ServiceGroup -Title 'Кастомные прошивки' -Buttons @(
        (New-ServiceButton 'Проверить сейчас' { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @() } }),
        (New-ServiceButton 'Включить ежедневную проверку' { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @('-Register') } }),
        (New-ServiceButton 'Выключить ежедневную проверку' { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @('-Unregister') } }),
        (New-ServiceButton 'Что уже найдено' { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @('-List') } })
    )
    $serviceFlow.Controls.Add($gRom)

    $gReport = Gui-ServiceGroup -Title 'Поддержка' -Buttons @(
        (New-ServiceButton 'Создать отчёт для 4PDA' { Gui-Run 'Отчёт' { [void](New-Report) } }),
        (New-ServiceButton 'Открыть папку журнала' { Start-Process -FilePath $script:LogsDir })
    )
    $serviceFlow.Controls.Add($gReport)

    # --- Журнал ---
    $pageJournal = New-Object System.Windows.Forms.TabPage
    $pageJournal.Text = 'Журнал'
    $pageJournal.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageJournal)
    Register-Themed -Control $pageJournal -Role 'tab'
    $layJournal = New-Object System.Windows.Forms.TableLayoutPanel
    $layJournal.Dock = 'Fill'
    $layJournal.ColumnCount = 1
    $layJournal.RowCount = 3
    [void]$layJournal.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$layJournal.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 50)))
    [void]$layJournal.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 50)))
    $pageJournal.Controls.Add($layJournal)

    $barJournal = New-Object System.Windows.Forms.FlowLayoutPanel
    $barJournal.Dock = 'Fill'
    $barJournal.WrapContents = $false
    $layJournal.Controls.Add($barJournal, 0, 0)

    $btnJournal = New-Object System.Windows.Forms.Button
    $btnJournal.Text = 'Обновить журнал'
    $btnJournal.Width = (S 130)
    $btnJournal.Height = (S 26)
    $btnJournal.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnJournal.FlatStyle = 'Flat'
    $btnJournal.Add_Click({ Gui-UpdateJournal })
    $barJournal.Controls.Add($btnJournal)
    $script:Gui.Buttons.Add($btnJournal)
    Register-Themed -Control $btnJournal -Role 'button'

    $btnLogs = New-Object System.Windows.Forms.Button
    $btnLogs.Text = 'Открыть папку'
    $btnLogs.Width = (S 120)
    $btnLogs.Height = (S 26)
    $btnLogs.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnLogs.FlatStyle = 'Flat'
    $btnLogs.Add_Click({ Start-Process -FilePath $script:LogsDir })
    $barJournal.Controls.Add($btnLogs)
    $script:Gui.Buttons.Add($btnLogs)
    Register-Themed -Control $btnLogs -Role 'button'

    $lblLive = New-Object System.Windows.Forms.Label
    $lblLive.Text = 'Вверху — живой вывод команд, внизу — журнал действий телефона.'
    $lblLive.AutoSize = $true
    $lblLive.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $barJournal.Controls.Add($lblLive)
    Register-Themed -Control $lblLive -Role 'dim'

    $logBox = New-Object System.Windows.Forms.TextBox
    $logBox.Multiline = $true
    $logBox.ScrollBars = 'Both'
    $logBox.ReadOnly = $true
    $logBox.Dock = 'Fill'
    $logBox.Font = New-Object Drawing.Font('Consolas', 9)
    $layJournal.Controls.Add($logBox, 0, 1)
    $script:Gui.LogBox = $logBox
    Register-Themed -Control $logBox -Role 'textbox'

    $journalBox = New-Object System.Windows.Forms.TextBox
    $journalBox.Multiline = $true
    $journalBox.ScrollBars = 'Both'
    $journalBox.ReadOnly = $true
    $journalBox.Dock = 'Fill'
    $journalBox.Font = New-Object Drawing.Font('Consolas', 9)
    $layJournal.Controls.Add($journalBox, 0, 2)
    $script:Gui.JournalBox = $journalBox
    Register-Themed -Control $journalBox -Role 'textbox'

    $bottom = New-Object System.Windows.Forms.TableLayoutPanel
    $bottom.Dock = 'Fill'
    $bottom.ColumnCount = 2
    $bottom.RowCount = 1
    [void]$bottom.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$bottom.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 300))))
    $root.Controls.Add($bottom, 0, 3)
    Register-Themed -Control $bottom -Role 'back'

    $bottomStatus = New-Object System.Windows.Forms.Label
    $bottomStatus.Dock = 'Fill'
    $bottomStatus.TextAlign = 'MiddleLeft'
    $bottomStatus.Text = 'Готово'
    $bottomStatus.Margin = New-Object Windows.Forms.Padding((S 14), 0, 0, 0)
    $bottom.Controls.Add($bottomStatus, 0, 0)
    $script:Gui.BottomStatus = $bottomStatus
    $script:Gui.Status = $bottomStatus
    Register-Themed -Control $bottomStatus -Role 'dim'

    $progress = New-Object System.Windows.Forms.ProgressBar
    $progress.Dock = 'Fill'
    $progress.Style = 'Marquee'
    $progress.MarqueeAnimationSpeed = 0
    $progress.Margin = New-Object Windows.Forms.Padding(0, (S 6), (S 14), (S 6))
    $bottom.Controls.Add($progress, 1, 0)
    $script:Gui.Progress = $progress

    $form.Add_Shown({
        Gui-UpdateJournal
        Gui-FillOverview
        Gui-FillRestore
        Gui-Find
        if ($env:OP16_GUI_AUTORUN) { Gui-Scan }
        if ($env:OP16_GUI_TAB) {
            try { $script:Gui.Tabs.SelectedIndex = [int]$env:OP16_GUI_TAB } catch { }
        }
    })
    $form.Add_FormClosed({
        $script:GuiActive = $false
    })

    if ($env:OP16_GUI_TEST) {
        $script:GuiTestTimer = New-Object System.Windows.Forms.Timer
        $script:GuiTestTimer.Interval = 1500
        if ($env:OP16_GUI_TEST_MS) { $script:GuiTestTimer.Interval = [int]$env:OP16_GUI_TEST_MS }
        $script:GuiTestTimer.Add_Tick({
            $script:GuiTestTimer.Stop()
            try { $script:Gui.Form.Close() } catch { }
        })
        $script:GuiTestTimer.Start()
    }

    [void][Windows.Forms.Application]::Run($form)
    $script:GuiActive = $false
    try { $form.Dispose() } catch { }
}

function Gui-Find {
    Gui-Run 'Ищу телефоны…' {
        $script:Serial = $null
        $script:DeviceModel = $null
        $script:DeviceHash = $null
        $script:ScanRows = $null
        $script:DeviceProfile = $null
        $script:Gui.BatteryUsage = @()
        foreach ($name in @('CleanGrid', 'NotifyGrid', 'BatteryGrid')) {
            $g = $script:Gui[$name]
            if ($g) { $g.Rows.Clear() }
        }
        foreach ($name in @('CleanCount', 'NotifyCount', 'BatteryCount')) {
            $lbl = $script:Gui[$name]
            if ($lbl) { $lbl.Text = 'Строк: 0' }
        }
        $devices = @(Get-Devices)
        $box = $script:Gui.DeviceBox
        $box.Items.Clear()
        $script:Gui.Devices = $devices
        foreach ($d in $devices) { [void]$box.Items.Add($d.Label) }
        if ($devices.Count -gt 0) {
            $box.SelectedIndex = 0
            if ($script:Gui.DeviceInfo) {
                $script:Gui.DeviceInfo.Text = 'Нажмите «Анализировать» — покажу модель и прошивку.'
            }
            if ($script:Gui.DeviceBadge) {
                $script:Gui.DeviceBadge.Text = 'Не проверено'
                $script:Gui.DeviceBadge.BackColor = $script:Gui.Theme.Muted
            }
            Write-Ui ('Найдено: ' + (($devices | ForEach-Object { $_.Label }) -join '; ')) 'ok'
        } else {
            if ($script:Gui.DeviceInfo) { $script:Gui.DeviceInfo.Text = 'Телефон не найден. Включите отладку по USB.' }
            Write-Ui 'Телефон не найден. Включите отладку по USB и подтвердите запрос.' 'warn'
        }
        Gui-FillOverview
    }
}

function Gui-Scan {
    Gui-Run 'Анализирую телефон…' {
        $idx = $script:Gui.DeviceBox.SelectedIndex
        if ($idx -lt 0 -or -not $script:Gui.Devices -or $idx -ge $script:Gui.Devices.Count) { throw 'Сначала нажмите «Найти» и выберите телефон.' }
        $d = $script:Gui.Devices[$idx]
        $script:Serial = $d.Serial
        $script:DeviceModel = $d.Model
        $script:DeviceHash = Get-ShortHash $d.Serial
        $script:ScanRows = Invoke-Scan
        Gui-ShowProfile $script:DeviceProfile
        $script:Gui.BatteryUsage = @()
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
        Gui-Status ('Анализ готов: ' + $script:ScanRows.Count + ' пакетов')
    }
}

function Gui-RefreshNotifications {
    if (-not $script:ScanRows) { throw 'Сначала нажмите «Анализировать».' }
    Gui-Run 'Обновляю уведомления…' {
        $perm = Get-NotificationPermissions
        $ch = Get-NotificationChannels
        foreach ($p in @($script:ScanRows.Keys)) {
            $row = $script:ScanRows[$p]
            $row.Grant = $perm[$p]
            $row.Cats = $(if ($ch -and $ch.ContainsKey($p)) { $ch[$p] } else { @{} })
        }
        Gui-FillNotify
    }
}

function Gui-RefreshBattery {
    if (-not $script:ScanRows) { throw 'Сначала нажмите «Анализировать».' }
    Gui-Run 'Читаю расход батареи…' {
        $script:Gui.BatteryUsage = @(Get-BatteryUsage)
        Gui-FillBattery
    }
}

function Gui-ApplyCleanup {
    if (-not $script:ScanRows) {
        [void][Windows.Forms.MessageBox]::Show('Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information')
        return
    }
    $grid = $script:Gui.CleanGrid
    $steps = New-Object System.Collections.Generic.List[object]
    $preferDisable = $script:Gui.RbDisable.Checked
    foreach ($row in $grid.Rows) {
        if ($row.Cells['Pick'].Value -ne $true -or -not $row.Tag) { continue }
        $p = [string]$row.Tag
        $rowData = $script:ScanRows[$p]
        $action = if ($preferDisable) { 'Disable' } else { 'Remove' }
        if ($row.Cells['Action'].Value -eq 'Вернуть') { $action = 'Restore' }
        $note = ''
        if ($rowData) {
            $elig = @(Get-Eligibility -Row $rowData)
            if ($elig.Count -eq 0) { continue }
            if ($action -notin $elig) { $action = $elig[0] }
            $note = [string]$rowData.Note
        }
        $name = [string]$row.Cells['Name'].Value
        $steps.Add([pscustomobject]@{ Package = $p; Action = $action; Name = $name; Note = $note })
    }
    if ($steps.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте хотя бы одно приложение.', 'План пуст', 'OK', 'Information'); return }
    $text = 'Выполнить действий: ' + $steps.Count + '?' + "`r`n" + 'Телефон должен быть разблокирован.'
    $ans = [Windows.Forms.MessageBox]::Show($text, 'Подтверждение', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Применяю план…' {
        Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$script:Gui.ChkFallback.Checked -Reason 'debloat'
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-RestoreAll {
    $ans = [Windows.Forms.MessageBox]::Show(
        'Вернуть все приложения, которые программа убирала или отключала на этом телефоне?',
        'Откат', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Возвращаю приложения…' {
        Invoke-Restore -All
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-RestoreFactory {
    $ans = [Windows.Forms.MessageBox]::Show(
        'Вернуть все заводские приложения, которых сейчас нет в профиле?',
        'Откат', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Возвращаю заводские приложения…' {
        Invoke-Restore -Factory
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-RestorePoint {
    $grid = $script:Gui.RestoreGrid
    if (-not $grid -or $grid.SelectedRows.Count -eq 0) {
        [void][Windows.Forms.MessageBox]::Show('Выберите точку восстановления в списке.', 'Нет выбора', 'OK', 'Information')
        return
    }
    $id = [string]$grid.SelectedRows[0].Cells['Id'].Value
    $ans = [Windows.Forms.MessageBox]::Show(
        ('Откатить телефон к точке ' + $id + '?'),
        'Откат', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Откатываю к точке…' {
        Restore-ToPoint -Id $id
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-ApplyNotify {
    param([switch]$Mute)
    if (-not $script:ScanRows) {
        [void][Windows.Forms.MessageBox]::Show('Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information')
        return
    }
    $packages = @(Get-CheckedPackages -Grid $script:Gui.NotifyGrid)
    if ($packages.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте приложения.', 'Нет выбора', 'OK', 'Information'); return }
    $ans = [Windows.Forms.MessageBox]::Show(('Приложений: ' + $packages.Count + '. Экран телефона должен быть разблокирован. Продолжить?'), 'Уведомления', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run $(if ($Mute) { 'Выключаю уведомления…' } else { 'Включаю уведомления…' }) {
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'notify' -Packages $packages } catch { Write-Ui ('Точка восстановления не создана: ' + $_.Exception.Message) 'warn' }
        $channels = Get-NotificationChannels
        $failed = 0
        foreach ($p in $packages) {
            try {
                if ($Mute) { Mute-AppNotifications -Package $p } else { Enable-AppNotifications -Package $p -Channels $channels }
            } catch {
                $failed++
                Write-Ui ($p + ' — ' + (Format-AdbError $_.Exception.Message)) 'bad'
            }
        }
        Gui-RefreshNotifications
        if ($snap) { Write-Ui ('Откатить: restore -Point ' + $snap.Id) 'info' }
        if ($failed -gt 0) { Write-Ui ('Не удалось: ' + $failed + '. Смотрите журнал.') 'warn' } else { Write-Ui 'Готово.' 'ok' }
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-ApplyBattery {
    if (-not $script:ScanRows) {
        [void][Windows.Forms.MessageBox]::Show('Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information')
        return
    }
    $packages = @(Get-CheckedPackages -Grid $script:Gui.BatteryGrid)
    if ($packages.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте приложения.', 'Нет выбора', 'OK', 'Information'); return }
    $ans = [Windows.Forms.MessageBox]::Show(('Разрешить работу без ограничений для ' + $packages.Count + ' приложений?'), 'Батарея', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Настраиваю батарею…' {
        $failed = 0
        foreach ($p in $packages) {
            try { Set-AppUnrestricted -Package $p } catch { $failed++; Write-Ui ($p + ' — ' + (Format-AdbError $_.Exception.Message)) 'bad' }
        }
        if ($failed -gt 0) { Write-Ui ('Не удалось: ' + $failed) 'warn' } else { Write-Ui 'Готово.' 'ok' }
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}
