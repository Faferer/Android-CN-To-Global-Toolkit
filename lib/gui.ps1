# gui.ps1 - оконный интерфейс на WinForms.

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
        try { $b.Enabled = -not $Busy } catch { }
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
    switch ($Profile.Level) {
        'tested'     { $badge.BackColor = [Drawing.Color]::FromArgb(30, 107, 87) }
        'compatible' { $badge.BackColor = [Drawing.Color]::FromArgb(38, 106, 158) }
        'custom'     { $badge.BackColor = [Drawing.Color]::FromArgb(158, 106, 28) }
        default      { $badge.BackColor = [Drawing.Color]::FromArgb(122, 132, 127) }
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
        Write-Ui ('Ошибка: ' + $_.Exception.Message) 'bad'
        [void][Windows.Forms.MessageBox]::Show($_.Exception.Message, 'OnePlus 16 Toolkit', 'OK', 'Error')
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
        $col.Width = 34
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
    $grid.BackgroundColor = [Drawing.Color]::White
    $grid.BorderStyle = 'None'
    $grid.RowTemplate.Height = 28
    $grid.Font = New-Object Drawing.Font('Segoe UI', 9)
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersHeight = 32
    $grid.ColumnHeadersHeightSizeMode = 'DisableResizing'
    $grid.ColumnHeadersDefaultCellStyle.BackColor = [Drawing.Color]::FromArgb(236, 242, 238)
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = [Drawing.Color]::FromArgb(32, 58, 50)
    $grid.ColumnHeadersDefaultCellStyle.Font = New-Object Drawing.Font('Segoe UI', 9, [Drawing.FontStyle]::Bold)
    $grid.ColumnHeadersDefaultCellStyle.Padding = New-Object Windows.Forms.Padding(5, 0, 0, 0)
    $grid.AlternatingRowsDefaultCellStyle.BackColor = [Drawing.Color]::FromArgb(249, 251, 250)
    $grid.DefaultCellStyle.SelectionBackColor = [Drawing.Color]::FromArgb(210, 231, 220)
    $grid.DefaultCellStyle.SelectionForeColor = [Drawing.Color]::FromArgb(20, 40, 34)
    $grid.DefaultCellStyle.Padding = New-Object Windows.Forms.Padding(5, 0, 0, 0)
    $grid.GridColor = [Drawing.Color]::FromArgb(228, 235, 231)
    $grid.CellBorderStyle = 'SingleHorizontal'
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
                if ($r.Recommend -ne '1' -or -not $r.Optional -or $r.Keep) { continue }
            } elseif ($filter -eq 'Все с описанием') {
                if (-not ($r.Optional -or $r.Keep -or $r.Factory)) { continue }
            } elseif ($filter -eq 'Уже убраны/отключены') {
                if ($r.Installed -and -not $r.Disabled) { continue }
            }
            if ($needle) {
                $hay = (([string]$r.Name) + ' ' + ([string]$r.Package)).ToLowerInvariant()
                if (-not $hay.Contains($needle)) { continue }
            }
            $elig = @(Get-Eligibility -Row $r)
            $action = ''
            if ($elig.Count -gt 0) { $action = Format-Action (Get-DefaultAction $r) }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, (Get-RowState $r), $action)
            $grid.Rows[$idx].Tag = $r.Package
            if ($elig.Count -eq 0) {
                $grid.Rows[$idx].Cells['Pick'].ReadOnly = $true
                $grid.Rows[$idx].DefaultCellStyle.ForeColor = [Drawing.Color]::Gray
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
    [void]$sb.AppendLine('=== Журнал действий ===')
    if (Test-Path -LiteralPath $script:JournalFile) {
        $lines = @(Get-Content -LiteralPath $script:JournalFile -Encoding UTF8 -Tail 200 -ErrorAction SilentlyContinue)
        foreach ($l in $lines) {
            try {
                $j = $l | ConvertFrom-Json
                [void]$sb.AppendLine(('{0}  {1,-10} {2,-10} {3}' -f $j.time, $j.event, $j.action, $j.package))
                if ($j.error) { [void]$sb.AppendLine('    ' + $j.error) }
            } catch { [void]$sb.AppendLine($l) }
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
    $script:Gui.LogBox.Text = $sb.ToString()
}

function Gui-ServiceGroup {
    param([string]$Title, [object[]]$Buttons)
    $group = New-Object System.Windows.Forms.GroupBox
    $group.Text = $Title
    $group.AutoSize = $true
    $group.AutoSizeMode = 'GrowAndShrink'
    $group.Padding = New-Object Windows.Forms.Padding(8)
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
    return $group
}

function New-ServiceButton {
    param([string]$Text, [scriptblock]$Click)
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Width = 245
    $b.Height = 30
    $b.TextAlign = 'MiddleLeft'
    $b.Add_Click($Click)
    return $b
}

function Show-Gui {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    try { [Windows.Forms.Application]::EnableVisualStyles() } catch { }

    $script:GuiActive = $true
    $script:Gui = @{
        Busy = $false
        Buttons = New-Object System.Collections.Generic.List[object]
        Devices = @()
        BatteryUsage = @()
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'OnePlus 16 Toolkit ' + $script:Version
    $form.StartPosition = 'CenterScreen'
    $form.Size = New-Object Drawing.Size(1220, 820)
    $form.MinimumSize = New-Object Drawing.Size(1040, 700)
    $form.Font = New-Object Drawing.Font('Segoe UI', 9)
    $form.BackColor = [Drawing.Color]::FromArgb(243, 246, 244)
    $script:Gui.Form = $form

    $root = New-Object System.Windows.Forms.TableLayoutPanel
    $root.Dock = 'Fill'
    $root.ColumnCount = 1
    $root.RowCount = 4
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 72)))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 54)))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$root.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 30)))
    $form.Controls.Add($root)

    # --- шапка ---
    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = 'Fill'
    $header.BackColor = [Drawing.Color]::FromArgb(22, 48, 43)
    $root.Controls.Add($header, 0, 0)

    $headerLayout = New-Object System.Windows.Forms.TableLayoutPanel
    $headerLayout.Dock = 'Fill'
    $headerLayout.ColumnCount = 2
    $headerLayout.RowCount = 1
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, 120)))
    $header.Controls.Add($headerLayout)

    $headerText = New-Object System.Windows.Forms.TableLayoutPanel
    $headerText.Dock = 'Fill'
    $headerText.ColumnCount = 1
    $headerText.RowCount = 2
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 42)))
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $headerLayout.Controls.Add($headerText, 0, 0)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'OnePlus 16 Toolkit'
    $title.Font = New-Object Drawing.Font('Segoe UI', 17, [Drawing.FontStyle]::Bold)
    $title.ForeColor = [Drawing.Color]::White
    $title.Dock = 'Fill'
    $title.TextAlign = 'MiddleLeft'
    $title.Margin = New-Object Windows.Forms.Padding(22, 6, 0, 0)
    $headerText.Controls.Add($title, 0, 0)

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = 'ColorOS, OxygenOS и Realme UI без root: очистка, уведомления, батарея, Google'
    $subtitle.Font = New-Object Drawing.Font('Segoe UI', 9)
    $subtitle.ForeColor = [Drawing.Color]::FromArgb(169, 196, 186)
    $subtitle.Dock = 'Fill'
    $subtitle.TextAlign = 'MiddleLeft'
    $subtitle.Margin = New-Object Windows.Forms.Padding(24, 0, 0, 4)
    $headerText.Controls.Add($subtitle, 0, 1)

    $ver = New-Object System.Windows.Forms.Label
    $ver.Text = 'v' + $script:Version
    $ver.Font = New-Object Drawing.Font('Segoe UI', 9)
    $ver.ForeColor = [Drawing.Color]::FromArgb(169, 196, 186)
    $ver.Dock = 'Fill'
    $ver.TextAlign = 'MiddleRight'
    $ver.Margin = New-Object Windows.Forms.Padding(0, 8, 20, 0)
    $headerLayout.Controls.Add($ver, 1, 0)

    # --- строка устройства ---
    $devBar = New-Object System.Windows.Forms.TableLayoutPanel
    $devBar.Dock = 'Fill'
    $devBar.ColumnCount = 2
    $devBar.RowCount = 1
    $devBar.BackColor = [Drawing.Color]::White
    $devBar.Padding = New-Object Windows.Forms.Padding(14, 8, 14, 6)
    [void]$devBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$devBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    $root.Controls.Add($devBar, 0, 1)

    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.AutoSize = $true
    $flow.Dock = 'Fill'
    $flow.WrapContents = $false
    $devBar.Controls.Add($flow, 0, 0)

    $lblDevice = New-Object System.Windows.Forms.Label
    $lblDevice.Text = 'Телефон:'
    $lblDevice.AutoSize = $true
    $lblDevice.Margin = New-Object Windows.Forms.Padding(0, 7, 6, 0)
    $flow.Controls.Add($lblDevice)

    $deviceBox = New-Object System.Windows.Forms.ComboBox
    $deviceBox.DropDownStyle = 'DropDownList'
    $deviceBox.Width = 300
    $deviceBox.Margin = New-Object Windows.Forms.Padding(0, 2, 8, 0)
    $flow.Controls.Add($deviceBox)
    $script:Gui.DeviceBox = $deviceBox

    $btnFind = New-Object System.Windows.Forms.Button
    $btnFind.Text = 'Найти'
    $btnFind.Width = 84
    $btnFind.Height = 28
    $btnFind.Margin = New-Object Windows.Forms.Padding(0, 2, 6, 0)
    $btnFind.Add_Click({ Gui-Find })
    $flow.Controls.Add($btnFind)
    $script:Gui.Buttons.Add($btnFind)

    $btnScan = New-Object System.Windows.Forms.Button
    $btnScan.Text = 'Анализировать'
    $btnScan.Width = 124
    $btnScan.Height = 28
    $btnScan.Margin = New-Object Windows.Forms.Padding(0, 2, 6, 0)
    $btnScan.Add_Click({ Gui-Scan })
    $flow.Controls.Add($btnScan)
    $script:Gui.Buttons.Add($btnScan)

    $btnHelp = New-Object System.Windows.Forms.Button
    $btnHelp.Text = 'Справка'
    $btnHelp.Width = 90
    $btnHelp.Height = 28
    $btnHelp.Margin = New-Object Windows.Forms.Padding(0, 2, 10, 0)
    $btnHelp.Add_Click({
        $text = "1. Подключите телефон, включите отладку по USB и подтвердите запрос.`r`n" +
                "2. Нажмите «Найти», выберите телефон, нажмите «Анализировать».`r`n" +
                "3. «Очистка»: отметьте приложения, выберите «Убрать» или «Отключить», примените.`r`n" +
                "4. «Уведомления»: отметьте нужные приложения и включите. Экран должен быть разблокирован.`r`n" +
                "5. «Батарея»: отметьте приложения и разрешите работу без ограничений.`r`n" +
                "6. «Сервис»: GMS, поиск по точкам, Breeno, часы, APK, root, ROM.`r`n" +
                "7. Если что-то не так — «Вернуть всё» на вкладке «Очистка».`r`n`r`n" +
                "Подробности — в README.md и docs\FAQ.md."
        [void][Windows.Forms.MessageBox]::Show($text, 'Краткая инструкция', 'OK', 'Information')
    })
    $flow.Controls.Add($btnHelp)
    $script:Gui.Buttons.Add($btnHelp)

    $badge = New-Object System.Windows.Forms.Label
    $badge.Text = 'Не проверено'
    $badge.AutoSize = $false
    $badge.Size = New-Object Drawing.Size(146, 24)
    $badge.TextAlign = 'MiddleCenter'
    $badge.Font = New-Object Drawing.Font('Segoe UI', 8, [Drawing.FontStyle]::Bold)
    $badge.BackColor = [Drawing.Color]::FromArgb(122, 132, 127)
    $badge.ForeColor = [Drawing.Color]::White
    $badge.Margin = New-Object Windows.Forms.Padding(2, 4, 10, 0)
    $flow.Controls.Add($badge)
    $script:Gui.DeviceBadge = $badge

    $deviceInfo = New-Object System.Windows.Forms.Label
    $deviceInfo.Text = 'Подключите телефон с включённой отладкой по USB.'
    $deviceInfo.Dock = 'Fill'
    $deviceInfo.TextAlign = 'MiddleLeft'
    $deviceInfo.AutoEllipsis = $true
    $deviceInfo.ForeColor = [Drawing.Color]::FromArgb(56, 83, 69)
    $deviceInfo.Margin = New-Object Windows.Forms.Padding(6, 4, 0, 0)
    $devBar.Controls.Add($deviceInfo, 1, 0)
    $script:Gui.DeviceInfo = $deviceInfo

    $tabs = New-Object System.Windows.Forms.TabControl
    $tabs.Dock = 'Fill'
    $root.Controls.Add($tabs, 0, 2)

    # --- Очистка ---
    $pageClean = New-Object System.Windows.Forms.TabPage
    $pageClean.Text = 'Очистка'
    $pageClean.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageClean)
    $layClean = New-Object System.Windows.Forms.TableLayoutPanel
    $layClean.Dock = 'Fill'
    $layClean.ColumnCount = 1
    $layClean.RowCount = 2
    [void]$layClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 72)))
    [void]$layClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageClean.Controls.Add($layClean)

    $barClean = New-Object System.Windows.Forms.TableLayoutPanel
    $barClean.Dock = 'Fill'
    $barClean.ColumnCount = 1
    $barClean.RowCount = 2
    [void]$barClean.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 34)))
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
    $cleanFilter.Width = 190
    [void]$cleanFilter.Items.AddRange(@('Рекомендованные', 'Все с описанием', 'Уже убраны/отключены', 'Все пакеты'))
    $cleanFilter.SelectedIndex = 0
    $cleanFilter.Margin = New-Object Windows.Forms.Padding(0, 5, 6, 0)
    $cleanFilter.Add_SelectedIndexChanged({ Gui-FillCleanup })
    $barCleanTop.Controls.Add($cleanFilter)
    $script:Gui.CleanFilter = $cleanFilter

    $lblSearch = New-Object System.Windows.Forms.Label
    $lblSearch.Text = 'Поиск:'
    $lblSearch.AutoSize = $true
    $lblSearch.Margin = New-Object Windows.Forms.Padding(4, 9, 4, 0)
    $barCleanTop.Controls.Add($lblSearch)

    $cleanSearch = New-Object System.Windows.Forms.TextBox
    $cleanSearch.Width = 150
    $cleanSearch.Margin = New-Object Windows.Forms.Padding(0, 5, 6, 0)
    $cleanSearch.Add_TextChanged({ Gui-FillCleanup })
    $barCleanTop.Controls.Add($cleanSearch)
    $script:Gui.CleanSearch = $cleanSearch

    $btnRecommend = New-Object System.Windows.Forms.Button
    $btnRecommend.Text = 'Отметить рекомендованные'
    $btnRecommend.Width = 190
    $btnRecommend.Height = 26
    $btnRecommend.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnRecommend.Add_Click({
        $grid = $script:Gui.CleanGrid
        foreach ($row in $grid.Rows) {
            if (-not $row.Cells['Pick'].ReadOnly -and $row.Cells['Action'].Value) { $row.Cells['Pick'].Value = $true }
        }
    })
    $barCleanTop.Controls.Add($btnRecommend)
    $script:Gui.Buttons.Add($btnRecommend)

    $btnUncheck = New-Object System.Windows.Forms.Button
    $btnUncheck.Text = 'Снять все'
    $btnUncheck.Width = 90
    $btnUncheck.Height = 26
    $btnUncheck.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnUncheck.Add_Click({
        foreach ($row in $script:Gui.CleanGrid.Rows) { $row.Cells['Pick'].Value = $false }
    })
    $barCleanTop.Controls.Add($btnUncheck)
    $script:Gui.Buttons.Add($btnUncheck)

    $rbRemove = New-Object System.Windows.Forms.RadioButton
    $rbRemove.Text = 'Убирать'
    $rbRemove.Checked = $true
    $rbRemove.AutoSize = $true
    $rbRemove.Margin = New-Object Windows.Forms.Padding(6, 7, 4, 0)
    $barCleanBottom.Controls.Add($rbRemove)
    $script:Gui.RbRemove = $rbRemove

    $rbDisable = New-Object System.Windows.Forms.RadioButton
    $rbDisable.Text = 'Отключать'
    $rbDisable.AutoSize = $true
    $rbDisable.Margin = New-Object Windows.Forms.Padding(0, 7, 6, 0)
    $barCleanBottom.Controls.Add($rbDisable)
    $script:Gui.RbDisable = $rbDisable

    $chkFallback = New-Object System.Windows.Forms.CheckBox
    $chkFallback.Text = 'При отказе отключать'
    $chkFallback.Checked = $true
    $chkFallback.AutoSize = $true
    $chkFallback.Margin = New-Object Windows.Forms.Padding(6, 7, 6, 0)
    $barCleanBottom.Controls.Add($chkFallback)
    $script:Gui.ChkFallback = $chkFallback

    $btnApplyClean = New-Object System.Windows.Forms.Button
    $btnApplyClean.Text = 'Применить'
    $btnApplyClean.Width = 110
    $btnApplyClean.Height = 26
    $btnApplyClean.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnApplyClean.Add_Click({ Gui-ApplyCleanup })
    $barCleanBottom.Controls.Add($btnApplyClean)
    $script:Gui.Buttons.Add($btnApplyClean)

    $btnRestoreAll = New-Object System.Windows.Forms.Button
    $btnRestoreAll.Text = 'Вернуть всё'
    $btnRestoreAll.Width = 110
    $btnRestoreAll.Height = 26
    $btnRestoreAll.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnRestoreAll.Add_Click({ Gui-RestoreAll })
    $barCleanBottom.Controls.Add($btnRestoreAll)
    $script:Gui.Buttons.Add($btnRestoreAll)

    $cleanCount = New-Object System.Windows.Forms.Label
    $cleanCount.AutoSize = $true
    $cleanCount.Text = 'Строк: 0'
    $cleanCount.Margin = New-Object Windows.Forms.Padding(8, 9, 0, 0)
    $barCleanTop.Controls.Add($cleanCount)
    $script:Gui.CleanCount = $cleanCount

    $cleanGrid = New-Grid
    New-GridColumn -Grid $cleanGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $cleanGrid -Name 'Name' -Header 'Приложение' -Weight 30
    New-GridColumn -Grid $cleanGrid -Name 'Package' -Header 'Пакет' -Weight 30
    New-GridColumn -Grid $cleanGrid -Name 'State' -Header 'Состояние' -Weight 28
    New-GridColumn -Grid $cleanGrid -Name 'Action' -Header 'Действие' -Weight 10
    $layClean.Controls.Add($cleanGrid, 0, 1)
    $script:Gui.CleanGrid = $cleanGrid

    # --- Уведомления ---
    $pageNotify = New-Object System.Windows.Forms.TabPage
    $pageNotify.Text = 'Уведомления'
    $pageNotify.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageNotify)
    $layNotify = New-Object System.Windows.Forms.TableLayoutPanel
    $layNotify.Dock = 'Fill'
    $layNotify.ColumnCount = 1
    $layNotify.RowCount = 2
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 42)))
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageNotify.Controls.Add($layNotify)

    $barNotify = New-Object System.Windows.Forms.FlowLayoutPanel
    $barNotify.Dock = 'Fill'
    $barNotify.WrapContents = $false
    $layNotify.Controls.Add($barNotify, 0, 0)

    $notifyFilter = New-Object System.Windows.Forms.ComboBox
    $notifyFilter.DropDownStyle = 'DropDownList'
    $notifyFilter.Width = 170
    [void]$notifyFilter.Items.AddRange(@('Все с уведомлениями', 'Рабочие и связь', 'Запрещены'))
    $notifyFilter.SelectedIndex = 0
    $notifyFilter.Margin = New-Object Windows.Forms.Padding(0, 5, 6, 0)
    $notifyFilter.Add_SelectedIndexChanged({ Gui-FillNotify })
    $barNotify.Controls.Add($notifyFilter)
    $script:Gui.NotifyFilter = $notifyFilter

    $btnEnableNotify = New-Object System.Windows.Forms.Button
    $btnEnableNotify.Text = 'Включить выбранные'
    $btnEnableNotify.Width = 150
    $btnEnableNotify.Height = 26
    $btnEnableNotify.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnEnableNotify.Add_Click({ Gui-ApplyNotify -Mute:$false })
    $barNotify.Controls.Add($btnEnableNotify)
    $script:Gui.Buttons.Add($btnEnableNotify)

    $btnMuteNotify = New-Object System.Windows.Forms.Button
    $btnMuteNotify.Text = 'Выключить выбранные'
    $btnMuteNotify.Width = 160
    $btnMuteNotify.Height = 26
    $btnMuteNotify.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnMuteNotify.Add_Click({ Gui-ApplyNotify -Mute:$true })
    $barNotify.Controls.Add($btnMuteNotify)
    $script:Gui.Buttons.Add($btnMuteNotify)

    $btnRefreshNotify = New-Object System.Windows.Forms.Button
    $btnRefreshNotify.Text = 'Обновить'
    $btnRefreshNotify.Width = 90
    $btnRefreshNotify.Height = 26
    $btnRefreshNotify.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnRefreshNotify.Add_Click({ Gui-RefreshNotifications })
    $barNotify.Controls.Add($btnRefreshNotify)
    $script:Gui.Buttons.Add($btnRefreshNotify)

    $notifyCount = New-Object System.Windows.Forms.Label
    $notifyCount.AutoSize = $true
    $notifyCount.Text = 'Строк: 0'
    $notifyCount.Margin = New-Object Windows.Forms.Padding(8, 9, 0, 0)
    $barNotify.Controls.Add($notifyCount)
    $script:Gui.NotifyCount = $notifyCount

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
    $layBattery = New-Object System.Windows.Forms.TableLayoutPanel
    $layBattery.Dock = 'Fill'
    $layBattery.ColumnCount = 1
    $layBattery.RowCount = 2
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 42)))
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageBattery.Controls.Add($layBattery)

    $barBattery = New-Object System.Windows.Forms.FlowLayoutPanel
    $barBattery.Dock = 'Fill'
    $barBattery.WrapContents = $false
    $layBattery.Controls.Add($barBattery, 0, 0)

    $batteryFilter = New-Object System.Windows.Forms.ComboBox
    $batteryFilter.DropDownStyle = 'DropDownList'
    $batteryFilter.Width = 130
    [void]$batteryFilter.Items.AddRange(@('С расходом', 'Все'))
    $batteryFilter.SelectedIndex = 0
    $batteryFilter.Margin = New-Object Windows.Forms.Padding(0, 5, 6, 0)
    $batteryFilter.Add_SelectedIndexChanged({ Gui-FillBattery })
    $barBattery.Controls.Add($batteryFilter)
    $script:Gui.BatteryFilter = $batteryFilter

    $btnUsage = New-Object System.Windows.Forms.Button
    $btnUsage.Text = 'Показать расход'
    $btnUsage.Width = 125
    $btnUsage.Height = 26
    $btnUsage.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnUsage.Add_Click({ Gui-RefreshBattery })
    $barBattery.Controls.Add($btnUsage)
    $script:Gui.Buttons.Add($btnUsage)

    $btnUnrestricted = New-Object System.Windows.Forms.Button
    $btnUnrestricted.Text = 'Без ограничений'
    $btnUnrestricted.Width = 135
    $btnUnrestricted.Height = 26
    $btnUnrestricted.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnUnrestricted.Add_Click({ Gui-ApplyBattery })
    $barBattery.Controls.Add($btnUnrestricted)
    $script:Gui.Buttons.Add($btnUnrestricted)

    $batteryCount = New-Object System.Windows.Forms.Label
    $batteryCount.AutoSize = $true
    $batteryCount.Text = 'Строк: 0'
    $batteryCount.Margin = New-Object Windows.Forms.Padding(8, 9, 0, 0)
    $barBattery.Controls.Add($batteryCount)
    $script:Gui.BatteryCount = $batteryCount

    $batteryGrid = New-Grid
    New-GridColumn -Grid $batteryGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $batteryGrid -Name 'Name' -Header 'Приложение' -Weight 32
    New-GridColumn -Grid $batteryGrid -Name 'Package' -Header 'Пакет' -Weight 30
    New-GridColumn -Grid $batteryGrid -Name 'Mah' -Header 'mAh' -Weight 10
    New-GridColumn -Grid $batteryGrid -Name 'Note' -Header 'Примечание' -Weight 23
    $layBattery.Controls.Add($batteryGrid, 0, 1)
    $script:Gui.BatteryGrid = $batteryGrid

    # --- Сервис ---
    $pageService = New-Object System.Windows.Forms.TabPage
    $pageService.Text = 'Сервис'
    $pageService.Padding = New-Object Windows.Forms.Padding(6)
    $tabs.TabPages.Add($pageService)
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
    $layJournal = New-Object System.Windows.Forms.TableLayoutPanel
    $layJournal.Dock = 'Fill'
    $layJournal.ColumnCount = 1
    $layJournal.RowCount = 2
    [void]$layJournal.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 42)))
    [void]$layJournal.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageJournal.Controls.Add($layJournal)

    $barJournal = New-Object System.Windows.Forms.FlowLayoutPanel
    $barJournal.Dock = 'Fill'
    $barJournal.WrapContents = $false
    $layJournal.Controls.Add($barJournal, 0, 0)

    $btnJournal = New-Object System.Windows.Forms.Button
    $btnJournal.Text = 'Обновить'
    $btnJournal.Width = 100
    $btnJournal.Height = 26
    $btnJournal.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnJournal.Add_Click({ Gui-UpdateJournal })
    $barJournal.Controls.Add($btnJournal)
    $script:Gui.Buttons.Add($btnJournal)

    $btnLogs = New-Object System.Windows.Forms.Button
    $btnLogs.Text = 'Открыть папку'
    $btnLogs.Width = 120
    $btnLogs.Height = 26
    $btnLogs.Margin = New-Object Windows.Forms.Padding(0, 3, 6, 0)
    $btnLogs.Add_Click({ Start-Process -FilePath $script:LogsDir })
    $barJournal.Controls.Add($btnLogs)
    $script:Gui.Buttons.Add($btnLogs)

    $logBox = New-Object System.Windows.Forms.TextBox
    $logBox.Multiline = $true
    $logBox.ScrollBars = 'Both'
    $logBox.ReadOnly = $true
    $logBox.Dock = 'Fill'
    $logBox.Font = New-Object Drawing.Font('Consolas', 9)
    $logBox.BackColor = [Drawing.Color]::White
    $layJournal.Controls.Add($logBox, 0, 1)
    $script:Gui.LogBox = $logBox

    $bottom = New-Object System.Windows.Forms.TableLayoutPanel
    $bottom.Dock = 'Fill'
    $bottom.ColumnCount = 2
    $bottom.RowCount = 1
    [void]$bottom.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$bottom.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, 300)))
    $root.Controls.Add($bottom, 0, 3)

    $bottomStatus = New-Object System.Windows.Forms.Label
    $bottomStatus.Dock = 'Fill'
    $bottomStatus.TextAlign = 'MiddleLeft'
    $bottomStatus.Text = 'Готово'
    $bottomStatus.ForeColor = [Drawing.Color]::FromArgb(56, 83, 69)
    $bottomStatus.Margin = New-Object Windows.Forms.Padding(14, 0, 0, 0)
    $bottom.Controls.Add($bottomStatus, 0, 0)
    $script:Gui.BottomStatus = $bottomStatus
    $script:Gui.Status = $bottomStatus

    $progress = New-Object System.Windows.Forms.ProgressBar
    $progress.Dock = 'Fill'
    $progress.Style = 'Marquee'
    $progress.MarqueeAnimationSpeed = 0
    $progress.Margin = New-Object Windows.Forms.Padding(0, 6, 14, 6)
    $bottom.Controls.Add($progress, 1, 0)
    $script:Gui.Progress = $progress

    $accent = [Drawing.Color]::FromArgb(30, 107, 87)
    foreach ($b in $script:Gui.Buttons) {
        try {
            $b.FlatStyle = 'Flat'
            $b.BackColor = [Drawing.Color]::White
            $b.ForeColor = [Drawing.Color]::FromArgb(36, 56, 48)
            $b.FlatAppearance.BorderColor = [Drawing.Color]::FromArgb(206, 218, 212)
            $b.FlatAppearance.MouseOverBackColor = [Drawing.Color]::FromArgb(236, 244, 240)
            $b.Cursor = [Windows.Forms.Cursors]::Hand
        } catch { }
    }
    foreach ($b in @($btnFind, $btnScan, $btnApplyClean, $btnEnableNotify, $btnUnrestricted)) {
        try {
            $b.BackColor = $accent
            $b.ForeColor = [Drawing.Color]::White
            $b.FlatAppearance.BorderColor = $accent
            $b.FlatAppearance.MouseOverBackColor = [Drawing.Color]::FromArgb(24, 88, 71)
        } catch { }
    }

    $form.Add_Shown({
        Gui-UpdateJournal
        Gui-Find
    })
    $form.Add_FormClosed({
        $script:GuiActive = $false
    })

    if ($env:OP16_GUI_TEST) {
        $script:GuiTestTimer = New-Object System.Windows.Forms.Timer
        $script:GuiTestTimer.Interval = 1500
        $script:GuiTestTimer.Add_Tick({
            $script:GuiTestTimer.Stop()
            try { $script:Gui.Form.Close() } catch { }
        })
        $script:GuiTestTimer.Start()
    }

    [void][Windows.Forms.Application]::Run($form)
    $script:GuiActive = $false
}

function Gui-Find {
    Gui-Run 'Ищу телефоны…' {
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
                $script:Gui.DeviceBadge.BackColor = [Drawing.Color]::FromArgb(122, 132, 127)
            }
            Write-Ui ('Найдено: ' + (($devices | ForEach-Object { $_.Label }) -join '; ')) 'ok'
        } else {
            if ($script:Gui.DeviceInfo) { $script:Gui.DeviceInfo.Text = 'Телефон не найден. Включите отладку по USB.' }
            Write-Ui 'Телефон не найден. Включите отладку по USB и подтвердите запрос.' 'warn'
        }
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
        Gui-UpdateJournal
        Gui-Status ('Анализ готов: ' + $script:ScanRows.Count + ' пакетов')
    }
}

function Gui-RefreshNotifications {
    Gui-Run 'Обновляю уведомления…' {
        $perm = Get-NotificationPermissions
        $ch = Get-NotificationChannels
        foreach ($p in @($script:ScanRows.Keys)) {
            $row = $script:ScanRows[$p]
            $row.Grant = $perm[$p]
            $row.Cats = $(if ($ch.ContainsKey($p)) { $ch[$p] } else { @{} })
        }
        Gui-FillNotify
    }
}

function Gui-RefreshBattery {
    Gui-Run 'Читаю расход батареи…' {
        $script:Gui.BatteryUsage = @(Get-BatteryUsage)
        Gui-FillBattery
    }
}

function Gui-ApplyCleanup {
    $grid = $script:Gui.CleanGrid
    $steps = New-Object System.Collections.Generic.List[object]
    $defaultAction = if ($script:Gui.RbDisable.Checked) { 'Disable' } else { 'Remove' }
    foreach ($row in $grid.Rows) {
        if ($row.Cells['Pick'].Value -ne $true -or -not $row.Tag) { continue }
        $p = [string]$row.Tag
        $action = $defaultAction
        if ($row.Cells['Action'].Value -eq 'Вернуть') { $action = 'Restore' }
        $name = [string]$row.Cells['Name'].Value
        $steps.Add([pscustomobject]@{ Package = $p; Action = $action; Name = $name; Note = '' })
    }
    if ($steps.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте хотя бы одно приложение.', 'План пуст', 'OK', 'Information'); return }
    $ans = [Windows.Forms.MessageBox]::Show(('Выполнить действий: ' + $steps.Count + '?`r`nТелефон должен быть разблокирован.'), 'Подтверждение', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Применяю план…' {
        Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$script:Gui.ChkFallback.Checked
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
    }
}

function Gui-RestoreAll {
    $ans = [Windows.Forms.MessageBox]::Show(
        'Вернуть все приложения, которые программа убирала или отключала на этом телефоне?',
        'Откат', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Возвращаю приложения…' {
        Invoke-Restore -All -Yes
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
    }
}

function Gui-ApplyNotify {
    param([switch]$Mute)
    $packages = @(Get-CheckedPackages -Grid $script:Gui.NotifyGrid)
    if ($packages.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте приложения.', 'Нет выбора', 'OK', 'Information'); return }
    $ans = [Windows.Forms.MessageBox]::Show(('Приложений: ' + $packages.Count + '. Экран телефона должен быть разблокирован. Продолжить?'), 'Уведомления', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run $(if ($Mute) { 'Выключаю уведомления…' } else { 'Включаю уведомления…' }) {
        $failed = 0
        foreach ($p in $packages) {
            try {
                if ($Mute) { Mute-AppNotifications -Package $p } else { Enable-AppNotifications -Package $p }
            } catch {
                $failed++
                Write-Ui ($p + ' — ' + $_.Exception.Message) 'bad'
            }
        }
        Gui-RefreshNotifications
        if ($failed -gt 0) { Write-Ui ('Не удалось: ' + $failed + '. Смотрите журнал.') 'warn' } else { Write-Ui 'Готово.' 'ok' }
    }
}

function Gui-ApplyBattery {
    $packages = @(Get-CheckedPackages -Grid $script:Gui.BatteryGrid)
    if ($packages.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Отметьте приложения.', 'Нет выбора', 'OK', 'Information'); return }
    $ans = [Windows.Forms.MessageBox]::Show(('Разрешить работу без ограничений для ' + $packages.Count + ' приложений?'), 'Батарея', 'YesNo', 'Question')
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Настраиваю батарею…' {
        $failed = 0
        foreach ($p in $packages) {
            try { Set-AppUnrestricted -Package $p } catch { $failed++; Write-Ui ($p + ' — ' + $_.Exception.Message) 'bad' }
        }
        if ($failed -gt 0) { Write-Ui ('Не удалось: ' + $failed) 'warn' } else { Write-Ui 'Готово.' 'ok' }
    }
}
