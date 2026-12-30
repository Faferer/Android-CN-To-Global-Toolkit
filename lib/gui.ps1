# gui.ps1 - оконный интерфейс на WinForms.

function Register-Themed {
    param($Control, [string]$Role)
    if (-not $script:Gui) { return }
    $script:Gui.Themed.Add([pscustomobject]@{ Control = $Control; Role = $Role })
}

function Copy-TextToClipboard {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $false }
    try {
        [Windows.Forms.Clipboard]::SetDataObject($Text, $true, 8, 50)
        return $true
    } catch {
        try {
            $Text | Set-Clipboard -ErrorAction Stop
            return $true
        } catch {
            return $false
        }
    }
}

function Sync-SelectedDeviceFromBox {
    if (-not $script:Gui -or -not $script:Gui.DeviceBox -or -not $script:Gui.Devices) { return }
    $idx = $script:Gui.DeviceBox.SelectedIndex
    if ($idx -ge 0 -and $idx -lt $script:Gui.Devices.Count) {
        $d = $script:Gui.Devices[$idx]
        if ($script:Serial -ne $d.Serial) {
            $script:Serial = $d.Serial
            $script:DeviceModel = $d.Model
            $script:DeviceHash = Get-ShortHash $d.Serial
            $script:DeviceProfile = $null
        }
    }
}

function Invoke-GuiAiPromptCopy {
    param($CustomRoms = $null)
    Gui-Run 'Промпт для ИИ' {
        Sync-SelectedDeviceFromBox
        $pr = Get-AiUnlockPrompt -CustomRoms $CustomRoms
        if (-not (Copy-TextToClipboard -Text $pr)) {
            throw (T 'Не удалось записать промпт в буфер обмена Windows. Закройте менеджер буфера обмена или повторите ещё раз.')
        }
        Ok 'Промпт с параметрами вашего телефона скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'
        $null = Show-Msg (T 'Промпт с параметрами вашего телефона скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'), (T 'Промпт для ИИ'), 'OK', 'Information'
        if ($script:GuiActive -and $script:Gui -and $script:Gui.LogBox) {
            try {
                $box = $script:Gui.LogBox
                $box.SelectionStart = $box.TextLength
                $box.SelectionLength = 0
                $box.SelectionColor = $script:Gui.Theme.Text
                $box.AppendText("`r`n" + $pr + "`r`n")
                $box.ScrollToCaret()
            } catch { }
        }
    }
}

function Invoke-GuiAiRootPromptCopy {
    Gui-Run 'Промпт для ИИ (Root / Temp-Root)' {
        Sync-SelectedDeviceFromBox
        $pr = Get-AiRootPrompt
        if (-not (Copy-TextToClipboard -Text $pr)) {
            throw (T 'Не удалось записать промпт в буфер обмена Windows. Закройте менеджер буфера обмена или повторите ещё раз.')
        }
        Ok 'Промпт ИИ для поиска Root / Temp-Root под ваше ядро скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'
        $null = Show-Msg (T 'Промпт ИИ для поиска Root / Temp-Root под ваше ядро скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'), (T 'Промпт ИИ (Root / Temp-Root)'), 'OK', 'Information'
        if ($script:GuiActive -and $script:Gui -and $script:Gui.LogBox) {
            try {
                $box = $script:Gui.LogBox
                $box.SelectionStart = $box.TextLength
                $box.SelectionLength = 0
                $box.SelectionColor = $script:Gui.Theme.Text
                $box.AppendText("`r`n" + $pr + "`r`n")
                $box.ScrollToCaret()
            } catch { }
        }
    }
}

function New-BorderWrap {
    param($Control, [int]$InnerPadding = 0, [int]$Width = 0, [int]$Height = 0, $Margin = $null)
    $theme = $script:Gui.Theme
    $outer = New-Object System.Windows.Forms.Panel
    $outer.Padding = New-Object Windows.Forms.Padding(1)
    $outer.BackColor = $theme.Border
    if ($Width -gt 0 -or $Height -gt 0) {
        $outer.Width = $Width
        $outer.Height = $Height
    } else {
        $outer.Dock = 'Fill'
    }
    if ($Margin) { $outer.Margin = $Margin }
    Register-Themed -Control $outer -Role 'border'

    try { $Control.BorderStyle = 'None' } catch { }
    $useScroll = ($Control -is [System.Windows.Forms.RichTextBox] -or $Control -is [System.Windows.Forms.DataGridView])
    $hosted = if ($useScroll) { New-DarkScrollHost -Control $Control -Theme $theme -BackRole 'panel' } else { $Control.Dock = 'Fill'; $Control }
    if ($InnerPadding -gt 0) {
        $inner = New-Object System.Windows.Forms.Panel
        $inner.Dock = 'Fill'
        $inner.Padding = New-Object Windows.Forms.Padding($InnerPadding)
        $inner.BackColor = $theme.Panel
        Register-Themed -Control $inner -Role 'panel'
        $inner.Controls.Add($hosted)
        $outer.Controls.Add($inner)
    } else {
        $outer.Controls.Add($hosted)
    }
    return $outer
}

function Initialize-ThemedCombo {
    param($Combo)
    if (-not $Combo -or $Combo.Tag -eq 'comboInit') { return }
    $Combo.Tag = 'comboInit'
    try {
        $Combo.DrawMode = 'OwnerDrawFixed'
        $Combo.FlatStyle = 'Flat'
        $Combo.ItemHeight = [Math]::Max((S 20), 18)
    } catch { }
    $Combo.Add_DrawItem({
        param($sender, $e)
        if ($e.Index -lt 0 -or $e.Index -ge $sender.Items.Count) { return }
        $theme = $script:Gui.Theme
        if (-not $theme) { return }
        $selected = (($e.State -band [Windows.Forms.DrawItemState]::Selected) -ne 0) -and (($e.State -band [Windows.Forms.DrawItemState]::ComboBoxEdit) -eq 0)
        $bg = if ($selected) { $theme.Selection } else { $theme.Panel }
        $fg = if ($selected) { $theme.SelectionText } else { $theme.Text }
        $brushBg = New-Object Drawing.SolidBrush($bg)
        $brushFg = New-Object Drawing.SolidBrush($fg)
        try {
            $e.Graphics.FillRectangle($brushBg, $e.Bounds)
            $text = [string]$sender.GetItemText($sender.Items[$e.Index])
            $rect = New-Object Drawing.RectangleF(($e.Bounds.X + 4), $e.Bounds.Y, [Math]::Max(1, $e.Bounds.Width - 6), $e.Bounds.Height)
            $sf = New-Object Drawing.StringFormat
            $sf.LineAlignment = [Drawing.StringAlignment]::Center
            $sf.FormatFlags = [Drawing.StringFormatFlags]::NoWrap
            $sf.Trimming = [Drawing.StringTrimming]::EllipsisCharacter
            $e.Graphics.DrawString($text, $sender.Font, $brushFg, $rect, $sf)
            $sf.Dispose()
        } finally {
            $brushBg.Dispose()
            $brushFg.Dispose()
        }
    })
    $Combo.Add_HandleCreated({
        param($sender, $e)
        try {
            $dark = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
            Set-DarkControlTheme -Control $sender -Dark $dark -Mode 'CFD'
        } catch { }
    })
    try {
        if ('Op16ComboWindow' -as [type]) {
            $painter = New-Object Op16ComboWindow($Combo)
            if ($script:Gui -and $null -ne $script:Gui.ComboPainters) { $script:Gui.ComboPainters.Add($painter) }
        }
    } catch { }
}

function Register-ThemedTree {
    param($Control)
    if (-not $Control) { return }
    $typeName = $Control.GetType().Name
    if ($typeName -in @('Label', 'Button', 'CheckBox', 'RadioButton')) {
        try { $Control.UseMnemonic = $false } catch { }
    }
    $known = $false
    foreach ($t in $script:Gui.Themed) {
        if ($t.Control -eq $Control) { $known = $true; break }
    }
    if (-not $known) {
        $typeName = $Control.GetType().Name
        $role = switch ($typeName) {
            'Form'              { 'form' }
            'Button'            { 'button' }
            'ComboBox'          { 'combo' }
            'TextBox'           { 'textbox' }
            'CheckBox'          { 'check' }
            'RadioButton'       { 'check' }
            'DataGridView'      { 'grid' }
            'Label'             { 'label' }
            'Panel'             { 'back' }
            'TableLayoutPanel'  { 'back' }
            'FlowLayoutPanel'   { 'back' }
            'GroupBox'          { 'group' }
            default             { '' }
        }
        if ($role) { Register-Themed -Control $Control -Role $role }
        if ($typeName -eq 'ComboBox') { Initialize-ThemedCombo $Control }
        if ($typeName -in @('TextBox', 'RichTextBox', 'DataGridView', 'FlowLayoutPanel', 'Panel')) {
            $Control.Add_HandleCreated({
                param($sender, $e)
                try {
                    $dark = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
                    Set-DarkControlTheme -Control $sender -Dark $dark -Mode 'Explorer'
                } catch { }
            })
        }
        if ($typeName -eq 'DataGridView') {
            $Control.Add_ControlAdded({
                param($sender, $e)
                try {
                    if ($e.Control -and $e.Control.GetType().Name -in @('VScrollBar', 'HScrollBar', 'ScrollBar')) {
                        $dark = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
                        Set-DarkControlTheme -Control $e.Control -Dark $dark -Mode 'Explorer'
                    }
                } catch { }
            })
        }
    }
    foreach ($child in $Control.Controls) { Register-ThemedTree $child }
}

function Set-GuiText {
    param($Control, [string]$RuText)
    if (-not $Control) { return }
    if (-not $script:Gui.SrcText) { $script:Gui.SrcText = @{} }
    $script:Gui.SrcText[$Control] = $RuText
    $Control.Text = (T $RuText)
}

function Show-Msg {
    param([object]$Text, [string]$Title = '', [string]$Buttons = 'OK', [string]$Icon = 'Information')
    if ($Text -is [array]) {
        $parts = @($Text)
        $Text = [string]$parts[0]
        if ($parts.Count -gt 1) { $Title = [string]$parts[1] }
        if ($parts.Count -gt 2) { $Buttons = [string]$parts[2] }
        if ($parts.Count -gt 3) { $Icon = [string]$parts[3] }
    }
    return [Windows.Forms.MessageBox]::Show((T ([string]$Text)), (T $Title), $Buttons, $Icon)
}

function Apply-Language {
    if (-not $script:Gui -or -not $script:Gui.Form) { return }
    if (-not $script:Gui.SrcText) { $script:Gui.SrcText = @{} }
    $src = $script:Gui.SrcText
    $stack = New-Object System.Collections.Generic.Stack[object]
    $stack.Push($script:Gui.Form)
    while ($stack.Count -gt 0) {
        $c = $stack.Pop()
        try {
            if ($script:Gui.LangButton -and $c -eq $script:Gui.LangButton) {
                continue
            }
            if ($c -is [Windows.Forms.DataGridView]) {
                foreach ($col in $c.Columns) {
                    if (-not $src.ContainsKey($col)) { $src[$col] = [string]$col.HeaderText }
                    $col.HeaderText = (T $src[$col])
                }
                foreach ($row in $c.Rows) {
                    if ($row.IsNewRow) { continue }
                    foreach ($cell in $row.Cells) {
                        if ($cell.Value -is [string] -and $cell.Value) {
                            if (-not $src.ContainsKey($cell)) { $src[$cell] = [string]$cell.Value }
                            $cell.Value = (T $src[$cell])
                        }
                    }
                }
            } elseif ($c -is [Windows.Forms.ComboBox]) {
                $items = @($c.Items)
                if ($items.Count -gt 0 -and $items[0] -is [string]) {
                    if (-not $src.ContainsKey($c) -or @($src[$c]).Count -ne $items.Count) {
                        $src[$c] = @($items | ForEach-Object { [string]$_ })
                    }
                    $source = @($src[$c])
                    $selIdx = $c.SelectedIndex
                    for ($i = 0; $i -lt $items.Count; $i++) {
                        $translated = (T $source[$i])
                        if ([string]$c.Items[$i] -ne $translated) {
                            $c.Items[$i] = $translated
                        }
                    }
                    if ($selIdx -ge 0 -and $selIdx -lt $c.Items.Count -and $c.SelectedIndex -ne $selIdx) {
                        $c.SelectedIndex = $selIdx
                    }
                }
            } else {
                $typeName = $c.GetType().Name
                if ($typeName -in @('Label', 'Button', 'CheckBox', 'RadioButton', 'TabPage', 'GroupBox', 'Form')) {
                    if (-not $src.ContainsKey($c)) { $src[$c] = [string]$c.Text }
                    $c.Text = (T $src[$c])
                    if ($typeName -eq 'Button' -and $c.Tag -eq 'wrapbtn') { Resize-WrappedButton -Button $c }
                }
            }
        } catch { }
        foreach ($child in $c.Controls) { $stack.Push($child) }
    }
    if ($script:Gui.LangButton) {
        $script:Gui.LangButton.Text = if ((Get-Lang) -eq 'en') { 'RU' } else { 'EN' }
    }
    if (Get-Command -Name 'Update-UiTooltipsLanguage' -ErrorAction SilentlyContinue) { Update-UiTooltipsLanguage }
    Gui-RefreshCapabilityStates
    Gui-RelayoutAdaptiveGrids -Force
}

function Update-TabStyles {
    if (-not $script:Gui -or -not $script:Gui.TabButtons) { return }
    $theme = $script:Gui.Theme
    if (-not $theme) { return }
    $active = [int]$script:Gui.ActiveTab
    for ($i = 0; $i -lt $script:Gui.TabButtons.Count; $i++) {
        $b = $script:Gui.TabButtons[$i]
        try { $b.UseVisualStyleBackColor = $false } catch { }
        if ($i -eq $active) {
            $b.BackColor = $theme.Accent
            $b.ForeColor = [Drawing.Color]::White
            $b.FlatAppearance.BorderColor = $theme.Accent
            $b.FlatAppearance.MouseOverBackColor = $theme.AccentHover
            $b.FlatAppearance.MouseDownBackColor = $theme.AccentHover
        } else {
            $b.BackColor = $theme.Panel
            $b.ForeColor = $theme.TextDim
            $b.FlatAppearance.BorderColor = $theme.Border
            $b.FlatAppearance.MouseOverBackColor = $theme.PanelAlt
            $b.FlatAppearance.MouseDownBackColor = $theme.PanelAlt
        }
    }
}

function Select-GuiTab {
    param([int]$Index)
    if (-not $script:Gui -or -not $script:Gui.TabPages) { return }
    if ($Index -lt 0 -or $Index -ge $script:Gui.TabPages.Count) { return }
    $script:Gui.ActiveTab = $Index
    for ($i = 0; $i -lt $script:Gui.TabPages.Count; $i++) {
        $script:Gui.TabPages[$i].Visible = ($i -eq $Index)
    }
    Update-TabStyles
    Gui-RelayoutAdaptiveGrids
    if ($null -ne $script:Gui.ScrollOverlays) {
        foreach ($ov in $script:Gui.ScrollOverlays) { try { $ov.Sync() } catch { } }
    }
}

function Apply-Theme {
    param($Theme)
    if (-not $script:Gui) { return }
    $script:Gui.Theme = $Theme
    $isDark = ($Theme.Name -eq 'dark')
    Enable-AppDarkMode -Dark $isDark
    foreach ($t in $script:Gui.Themed) {
        $c = $t.Control
        if (-not $c) { continue }
        try {
            switch ($t.Role) {
                'form'     { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
                'back'     {
                    $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text
                    if ($c -is [Windows.Forms.ScrollableControl] -and $c.AutoScroll) {
                        Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'Explorer'
                    }
                }
                'splitter' {
                    $c.BackColor = $Theme.Border
                    if ($c.Panel1) { $c.Panel1.BackColor = $Theme.Back; $c.Panel1.ForeColor = $Theme.Text }
                    if ($c.Panel2) { $c.Panel2.BackColor = $Theme.Back; $c.Panel2.ForeColor = $Theme.Text }
                    $c.Invalidate()
                }
                'border'   { $c.BackColor = $Theme.Border }
                'panel'    {
                    $c.BackColor = $Theme.Panel; $c.ForeColor = $Theme.Text
                    if ($c -is [Windows.Forms.ScrollableControl] -and $c.AutoScroll) {
                        Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'Explorer'
                    }
                }
                'panelAlt' { $c.BackColor = $Theme.PanelAlt; $c.ForeColor = $Theme.Text }
                'group'    { $c.BackColor = $Theme.Panel; $c.ForeColor = $Theme.Text; $c.Invalidate() }
                'header'   { $c.BackColor = $Theme.Header }
                'title'    { $c.ForeColor = $Theme.HeaderText }
                'subtitle' { $c.ForeColor = $Theme.HeaderSub }
                'label'    { $c.ForeColor = $Theme.Text }
                'dim'      { $c.ForeColor = $Theme.TextDim }
                'button'   {
                    try { $c.UseVisualStyleBackColor = $false } catch { }
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    $c.FlatAppearance.BorderColor = $Theme.Border
                    $c.FlatAppearance.MouseOverBackColor = $Theme.PanelAlt
                    $c.FlatAppearance.MouseDownBackColor = $Theme.PanelAlt
                }
                'accent'   {
                    try { $c.UseVisualStyleBackColor = $false } catch { }
                    $c.BackColor = $Theme.Accent
                    $c.ForeColor = [Drawing.Color]::White
                    $c.FlatAppearance.BorderColor = $Theme.Accent
                    $c.FlatAppearance.MouseOverBackColor = $Theme.AccentHover
                    $c.FlatAppearance.MouseDownBackColor = $Theme.AccentHover
                }
                'headerButton' {
                    try { $c.UseVisualStyleBackColor = $false } catch { }
                    $c.BackColor = $Theme.Header
                    $c.ForeColor = $Theme.HeaderText
                    $c.FlatAppearance.BorderColor = $Theme.HeaderSub
                    $c.FlatAppearance.MouseOverBackColor = $Theme.Accent
                    $c.FlatAppearance.MouseDownBackColor = $Theme.AccentHover
                }
                'combo'    {
                    try { $c.FlatStyle = 'Flat' } catch { }
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'CFD'
                    $c.Invalidate()
                }
                'check'    {
                    try { $c.UseVisualStyleBackColor = $false } catch { }
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                }
                'tabs'     { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
                'progress' { $c.BackColor = $Theme.PanelAlt }
                'progressBar' { $c.BackColor = $Theme.Accent }
                'textbox'  {
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'Explorer'
                }
                'richbox'  {
                    $c.BackColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'Explorer'
                }
                'grid'     {
                    $c.BackgroundColor = $Theme.Panel
                    $c.ForeColor = $Theme.Text
                    $c.GridColor = $Theme.GridLine
                    try { $c.EnableHeadersVisualStyles = $false } catch { }
                    $c.ColumnHeadersDefaultCellStyle.BackColor = $Theme.GridHeader
                    $c.ColumnHeadersDefaultCellStyle.ForeColor = $Theme.GridHeaderText
                    $c.ColumnHeadersDefaultCellStyle.SelectionBackColor = $Theme.GridHeader
                    $c.ColumnHeadersDefaultCellStyle.SelectionForeColor = $Theme.GridHeaderText
                    $c.RowHeadersDefaultCellStyle.BackColor = $Theme.GridHeader
                    $c.RowHeadersDefaultCellStyle.ForeColor = $Theme.GridHeaderText
                    $c.AlternatingRowsDefaultCellStyle.BackColor = $Theme.GridAlt
                    $c.DefaultCellStyle.SelectionBackColor = $Theme.Selection
                    $c.DefaultCellStyle.SelectionForeColor = $Theme.SelectionText
                    $c.DefaultCellStyle.BackColor = $Theme.Panel
                    $c.DefaultCellStyle.ForeColor = $Theme.Text
                    foreach ($col in $c.Columns) {
                        if ($col -is [Windows.Forms.DataGridViewCheckBoxColumn]) {
                            try { $col.FlatStyle = if ($isDark) { 'Flat' } else { 'Standard' } } catch { }
                            $col.DefaultCellStyle.BackColor = $Theme.Panel
                            $col.DefaultCellStyle.ForeColor = $Theme.Text
                        }
                    }
                    Set-DarkControlTheme -Control $c -Dark $isDark -Mode 'Explorer'
                }
                'tab'      { $c.BackColor = $Theme.Back; $c.ForeColor = $Theme.Text }
            }
        } catch { }
    }
    if ($null -ne $script:Gui.ScrollOverlays) {
        foreach ($ov in $script:Gui.ScrollOverlays) {
            try {
                $ov.DarkMode = $true
                $ov.TrackColor = $Theme.Panel
                $ov.ThumbColor = $Theme.Border
                $ov.ThumbHoverColor = if ($isDark) { $Theme.Muted } else { $Theme.TextDim }
                $ov.Invalidate()
                $ov.Sync()
            } catch { }
        }
    }
    if ($null -ne $script:Gui.ComboPainters) {
        foreach ($p in $script:Gui.ComboPainters) {
            try {
                $p.BorderColor = $Theme.Border
                $p.FillColor = $Theme.Panel
                $p.ArrowColor = $Theme.Text
            } catch { }
        }
    }
    Update-TabStyles
    if ($script:Gui.Form) {
        try { Set-DarkTitleBar -Form $script:Gui.Form -Dark $isDark } catch { }
        try { $script:Gui.Form.Invalidate($true) } catch { }
    }
    try { [Windows.Forms.Application]::DoEvents() } catch { }
}

function Gui-Status {
    param([string]$Text)
    if ($script:Gui -and $script:Gui.Status) {
        Set-GuiText -Control $script:Gui.Status -RuText $Text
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
            $script:Gui.Progress.Visible = $Busy
            if ($Busy) {
                if (-not $script:Gui.ProgressTimer) {
                    $script:Gui.ProgressTimer = New-Object Windows.Forms.Timer
                    $script:Gui.ProgressTimer.Interval = 40
                    $script:Gui.ProgressTimer.Add_Tick({
                        try {
                            $host2 = $script:Gui.ProgressHost
                            $bar = $script:Gui.Progress
                            if (-not $host2 -or -not $bar) { return }
                            $max = [Math]::Max($host2.ClientSize.Width - $bar.Width, 1)
                            $script:Gui.ProgressPos = (($script:Gui.ProgressPos + 8) % ($max + $bar.Width))
                            $bar.Left = [Math]::Min($script:Gui.ProgressPos, $max)
                        } catch { }
                    })
                }
                $script:Gui.ProgressTimer.Start()
            } elseif ($script:Gui.ProgressTimer) {
                $script:Gui.ProgressTimer.Stop()
            }
        } catch { }
    }
    try { [Windows.Forms.Application]::DoEvents() } catch { }
}

function Gui-ShowProfile {
    param($Profile)
    if (-not $script:Gui) { return }
    if ($script:Gui.DeviceInfo -and $Profile) {
        Set-GuiText -Control $script:Gui.DeviceInfo -RuText (Format-DeviceProfile $Profile)
    }
    $badge = $script:Gui.DeviceBadge
    if (-not $badge) { return }
    $theme = $script:Gui.Theme
    if (-not $Profile) {
        Set-GuiText -Control $badge -RuText 'Не проверено'
        $badge.BackColor = $theme.Muted
        return
    }
    Set-GuiText -Control $badge -RuText $Profile.LevelLabel
    switch ($Profile.Level) {
        'tested'     { $badge.BackColor = $theme.Ok }
        'compatible' { $badge.BackColor = $theme.Info }
        'custom'     { $badge.BackColor = $theme.Warn }
        default      { $badge.BackColor = $theme.Muted }
    }
    Gui-RefreshCapabilityStates
}

function Gui-RefreshCapabilityStates {
    if (-not $script:Gui -or -not $script:Gui.CapButtons) { return }
    $p = $script:DeviceProfile
    $feat = if ($p) { Get-FeatureSupport -Profile $p } else { $null }
    $hasRoot = $false
    if ($p) {
        try { $hasRoot = [bool](Test-DeviceRoot) } catch { $hasRoot = $false }
    }
    $th = $script:Gui.Theme
    if ($script:Gui.RootBanner) {
        if (-not $p) {
            Set-GuiText -Control $script:Gui.RootBanner -RuText 'Нажмите «Анализировать» сверху, чтобы проверить наличие Root (su), состояние загрузчика и совместимость модулей.'
            $script:Gui.RootBanner.ForeColor = $th.TextDim
        } elseif ($hasRoot) {
            $script:Gui.RootBanner.Text = (T 'Root (su) АКТИВЕН на ') + $p.Model + (T '. Доступны модули Magisk/KernelSU/APatch, Overlay, EFS и перенос /data/data.')
            $script:Gui.RootBanner.ForeColor = $th.Ok
        } else {
            $script:Gui.RootBanner.Text = (T 'Root (su) НЕ НАЙДЕН на ') + $p.Model + (T '. Кнопки разблокировки, ARB и гайды Root активны сразу ниже; системные Root-модификации заблокированы без su.')
            $script:Gui.RootBanner.ForeColor = $th.Warn
        }
    }

    foreach ($entry in $script:Gui.CapButtons) {
        $b = $entry.Button
        $key = $entry.CapKey
        $enabled = $true
        $suffix = ''
        $hint = $entry.BaseHint

        if ($p) {
            switch ($key) {
                'root' {
                    if (-not $hasRoot) { $enabled = $false; $suffix = ' [Нет Root]'; $hint = 'Требуется Root-доступ (su / Magisk / KernelSU / APatch). На этом устройстве сейчас root отсутствует.' }
                }
                'root_coloros' {
                    if (-not $hasRoot) { $enabled = $false; $suffix = ' [Нет Root]'; $hint = 'Требуется Root (su), т.к. снимает/монтирует overlay в /my_region / /my_product.' }
                    elseif (-not $p.IsColorOs) { $enabled = $false; $suffix = ' [Не требуется]'; $hint = 'Overlay/Discover bind-mount предназначен только для ColorOS/OnePlus/OPPO.' }
                }
                'root_qcom' {
                    $isQcom = ($p.Fingerprint -match '(?i)qcom|qualcomm|kalama|pineapple|sun|taro|sm\d+' -or $p.Rom -match '(?i)qcom')
                    if (-not $hasRoot) { $enabled = $false; $suffix = ' [Нет Root]'; $hint = 'Требуется Root (su) и чипсет Qualcomm для чтения /nv/item_files/rfnv и policyman XML.' }
                }
                'xiaomi' {
                    if (-not $feat.Autostart) { $enabled = $false; $suffix = ' [Не требуется]'; $hint = 'Экран автозапуска доступен на прошивках Xiaomi (HyperOS / MIUI) и vivo / iQOO (OriginOS / FuntouchOS).' }
                }
                'coloros_dots' {
                    if (-not $p.IsColorOs) { $enabled = $false; $suffix = ' [Только ColorOS]'; $hint = 'Поиск по точкам и отключение Breeno с кнопки питания работают только на прошивках ColorOS / OPPO / OnePlus CN.' }
                }
                'coloros_cn_search' {
                    if (-not ($p.IsColorOs -and $p.IsCn)) { $enabled = $false; $suffix = ' [Только ColorOS CN]'; $hint = '[Не требуется] ColorGoogle (Search -> Gemini / Google) рассчитан только на китайские прошивки ColorOS 16/17 (OnePlus / OPPO / realme CN).' }
                }
                'oem_global' {
                    $romLbl = if ($p.RomName) { $p.RomName } else { $p.Family }
                    if (-not ($p.IsColorOs -or $p.IsVivo)) { $enabled = $false; $suffix = ' [Только ColorOS / OriginOS]'; $hint = ('На прошивке ' + $romLbl + ' пакетная глобализация не требуется — используйте Чеклист твиков или Умную рекламорезку.') }
                }
                'vivo_only' {
                    if (-not ($p.IsVivo -or $p.Family -eq 'vivo / iQOO')) { $enabled = $false; $suffix = ' [Только vivo / iQOO]'; $hint = 'Быстрые экраны OriginOS / FuntouchOS доступны только на устройствах vivo / iQOO.' }
                }
                'ads_sys' {
                    $romLbl = if ($p.RomName) { $p.RomName } else { $p.Family }
                    if (-not $feat.Ads) { $enabled = $false; $suffix = ' [Не требуется]'; $hint = ('На прошивке ' + $romLbl + ' нет системных рекламных пакетов ColorOS/MIUI/vivo. Для остальных устройств используйте AdGuard DNS или Умную рекламорезку.') }
                }
            }
        }
        $b.Enabled = $enabled
        Set-GuiText -Control $b -RuText ($entry.BaseText + $suffix)
        if ($hint) { Set-UiTooltip -Control $b -Text $hint }
        if ($th) {
            if (-not $enabled) {
                $b.BackColor = $th.Panel; $b.ForeColor = $th.Muted; $b.FlatAppearance.BorderColor = $th.Border
            } elseif ($entry.Accent) {
                $b.BackColor = $th.Accent; $b.ForeColor = [Drawing.Color]::White; $b.FlatAppearance.BorderColor = $th.Accent
            } else {
                $b.BackColor = $th.Panel; $b.ForeColor = $th.Text; $b.FlatAppearance.BorderColor = $th.Border
            }
        }
        Resize-WrappedButton -Button $b -MinHeight 40
    }
    Gui-RelayoutAdaptiveGrids -Force
}

function Gui-Run {
    param([string]$Title, [scriptblock]$Action)
    if ($script:Gui.Busy) { return }
    $script:Gui.RunWarnCount = 0
    $script:Gui.RunErrCount = 0
    $hadErr = $false
    $th = $script:Gui.Theme
    if ($script:Gui.LogStatusBadge) {
        Set-GuiText -Control $script:Gui.LogStatusBadge -RuText 'Выполняется…'
        $script:Gui.LogStatusBadge.BackColor = $th.Info
    }
    Gui-Busy $true
    Gui-Status $Title
    try {
        & $Action
    } catch {
        $hadErr = $true
        Write-Ui ('Ошибка: ' + (Format-AdbError $_.Exception.Message)) 'bad'
        $null = Show-Msg (Format-AdbError $_.Exception.Message), 'Android Toolkit', 'OK', 'Error'
    } finally {
        Gui-Busy $false
        $th2 = $script:Gui.Theme
        if ($hadErr -or $script:Gui.RunErrCount -gt 0) {
            Gui-Status ('✗ Ошибка: ' + $Title)
            if ($script:Gui.LogStatusBadge) {
                Set-GuiText -Control $script:Gui.LogStatusBadge -RuText ('✗ Ошибка')
                $script:Gui.LogStatusBadge.BackColor = $th2.Bad
            }
        } elseif ($script:Gui.RunWarnCount -gt 0) {
            Gui-Status ('! Готово с предупреждениями: ' + $Title)
            if ($script:Gui.LogStatusBadge) {
                Set-GuiText -Control $script:Gui.LogStatusBadge -RuText ('! Есть предупреждения')
                $script:Gui.LogStatusBadge.BackColor = $th2.Warn
            }
        } else {
            Gui-Status ('✓ Готово: ' + $Title)
            if ($script:Gui.LogStatusBadge) {
                Set-GuiText -Control $script:Gui.LogStatusBadge -RuText ('✓ Готово')
                $script:Gui.LogStatusBadge.BackColor = $th2.Ok
            }
        }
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

function New-ComboWrap {
    param($Combo, $Margin = $null)
    $theme = $script:Gui.Theme
    $outer = New-Object System.Windows.Forms.Panel
    $outer.Padding = New-Object Windows.Forms.Padding(1)
    $outer.BackColor = $theme.Border
    $outer.Width = $Combo.Width
    $outer.Height = [Math]::Max((S 26), ($Combo.Height - 2))
    if ($Margin) { $outer.Margin = $Margin }
    Register-Themed -Control $outer -Role 'border'

    $clip = New-Object System.Windows.Forms.Panel
    $clip.Dock = 'Fill'
    $clip.BackColor = $theme.Panel
    Register-Themed -Control $clip -Role 'panel'
    $outer.Controls.Add($clip)

    $Combo.Location = New-Object Drawing.Point(-2, -2)
    $Combo.Width = $outer.Width + 2
    $clip.Controls.Add($Combo)
    return $outer
}

function New-GridColumn {
    param($Grid, [string]$Name, [string]$Header, [int]$Weight, [switch]$Check)
    $theme = $script:Gui.Theme
    if ($Check) {
        $col = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
        $col.Name = $Name
        $col.HeaderText = $Header
        $col.FillWeight = $Weight
        $col.Width = (S 34)
        $col.DefaultCellStyle.BackColor = $theme.Panel
        $col.DefaultCellStyle.ForeColor = $theme.Text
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
    $grid.Font = (New-UiFont -Size 9)
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersBorderStyle = 'Single'
    $grid.ColumnHeadersHeight = (S 32)
    $grid.ColumnHeadersHeightSizeMode = 'DisableResizing'
    $grid.ColumnHeadersDefaultCellStyle.BackColor = $theme.GridHeader
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = $theme.GridHeaderText
    $grid.ColumnHeadersDefaultCellStyle.Font = (New-UiFont -Size 9 -Style Bold)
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
    if ($script:Gui.Form -and $script:Gui.Form.IsDisposed) { return }
    $grid = $script:Gui.CleanGrid
    if (-not $grid -or $grid.IsDisposed -or $grid.Columns.Count -eq 0) { return }
    $filter = $script:Gui.CleanFilter.SelectedIndex
    $needle = ''
    if ($script:Gui.CleanSearch) { $needle = ([string]$script:Gui.CleanSearch.Text).Trim().ToLowerInvariant() }
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        $rows = @($script:ScanRows.Values | Sort-Object @{ Expression = { if ($_.Recommend -eq '1') { 0 } else { 1 } } }, Name)
        foreach ($r in $rows) {
            if ($filter -eq 0) {
                if ($r.Recommend -ne '1' -or -not $r.Optional -or $r.Keep -or $r.HardBlock) { continue }
                if (-not $r.Installed -or $r.Disabled) { continue }
            } elseif ($filter -eq 1) {
                if (-not ($r.Optional -or $r.Keep -or $r.HardBlock -or $r.Preload)) { continue }
            } elseif ($filter -eq 2) {
                if ($r.Installed -and -not $r.Disabled) { continue }
            }
            if ($needle) {
                $hay = (([string]$r.Name) + ' ' + ([string]$r.Package) + ' ' + ([string]$r.Note)).ToLowerInvariant()
                if (-not $hay.Contains($needle)) { continue }
            }
            $elig = @(Get-Eligibility -Row $r)
            $actionCode = ''
            $action = ''
            if ($elig.Count -gt 0) {
                $actionCode = Get-DefaultAction $r
                $action = Format-Action $actionCode
            }
            $noteText = [string]$r.Note
            if ($r.PSObject.Properties['Breaks'] -and $r.Breaks) { $noteText = $(if ($noteText) { "$noteText | $($r.Breaks)" } else { [string]$r.Breaks }) }
            if ($r.PSObject.Properties['Alt'] -and $r.Alt) { $noteText = $(if ($noteText) { "$noteText -> $($r.Alt)" } else { [string]$r.Alt }) }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, (Get-RowState $r), $action, $noteText)
            $grid.Rows[$idx].Tag = $r.Package
            $grid.Rows[$idx].Cells['Action'].Tag = $actionCode
            if ($elig.Count -eq 0) {
                $grid.Rows[$idx].Cells['Pick'].ReadOnly = $true
                $grid.Rows[$idx].DefaultCellStyle.ForeColor = $script:Gui.Theme.TextDim
            }
        }
        Set-GuiText -Control $script:Gui.CleanCount -RuText ('Строк: ' + $grid.Rows.Count)
    } finally {
        $grid.ResumeLayout()
    }
    Gui-UpdatePresetHints
    Apply-Language
}

function New-PresetComboItem {
    param([string]$Id, [string]$Text)
    $item = [pscustomobject]@{ Id = $Id; Text = $Text }
    $item | Add-Member -MemberType ScriptMethod -Name 'ToString' -Value { return $this.Text } -Force
    return $item
}

function Gui-GetSelectedPresetId {
    param($Combo)
    if (-not $Combo -or $Combo.SelectedIndex -lt 0) { return 'all' }
    $sel = $Combo.SelectedItem
    if ($sel -and $sel.PSObject.Properties['Id']) { return [string]$sel.Id }
    return 'all'
}

function Gui-UpdatePresetHints {
    if (-not $script:Gui) { return }
    $groups = if (Get-Command -Name 'Get-AppPresetGroups' -ErrorAction SilentlyContinue) { @(Get-AppPresetGroups) } else { @() }
    $gMap = @{}
    foreach ($g in $groups) { $gMap[$g.Id] = $g }

    if ($script:Gui.NotifyPreset -and $script:Gui.NotifyPresetHint) {
        $nid = Gui-GetSelectedPresetId -Combo $script:Gui.NotifyPreset
        if ($nid -ne 'all' -and $gMap.ContainsKey($nid)) {
            Set-GuiText -Control $script:Gui.NotifyPresetHint -RuText (Format-PresetRecommendation -Group $gMap[$nid] -Scope 'notify')
        } else {
            Set-GuiText -Control $script:Gui.NotifyPresetHint -RuText 'Совет: выберите шаблон (Мессенджеры, Банки РФ) — системным пакетам пуши не нужны'
        }
    }

    if ($script:Gui.BatteryPreset -and $script:Gui.BatteryPresetHint) {
        $bid = Gui-GetSelectedPresetId -Combo $script:Gui.BatteryPreset
        $canProfile = $false
        $profileMode = ''
        if ($bid -ne 'all' -and $gMap.ContainsKey($bid)) {
            $grp = $gMap[$bid]
            Set-GuiText -Control $script:Gui.BatteryPresetHint -RuText (Format-PresetRecommendation -Group $grp -Scope 'battery')
            if ($grp.BatteryRecommended -in @('unrestricted', 'restricted')) {
                $canProfile = ($script:Gui.BatteryGrid -and $script:Gui.BatteryGrid.Rows.Count -gt 0)
                $profileMode = $grp.BatteryRecommended
            }
        } else {
            Set-GuiText -Control $script:Gui.BatteryPresetHint -RuText 'Выберите группу или статус фона'
        }
        if ($script:Gui.BtnBatteryGroupProfile) {
            $script:Gui.BtnBatteryGroupProfile.Enabled = $canProfile
            if ($profileMode -eq 'unrestricted') {
                Set-GuiText -Control $script:Gui.BtnBatteryGroupProfile -RuText 'Профиль: Без ограничений'
            } elseif ($profileMode -eq 'restricted') {
                Set-GuiText -Control $script:Gui.BtnBatteryGroupProfile -RuText 'Профиль: Ограничить фон'
            } else {
                Set-GuiText -Control $script:Gui.BtnBatteryGroupProfile -RuText 'По профилю группы'
            }
        }
    }
}

function Gui-RefreshPresetCombos {
    if (-not $script:Gui) { return }
    if (-not (Get-Command -Name 'Get-AppPresetGroups' -ErrorAction SilentlyContinue)) { return }
    $groups = @(Get-AppPresetGroups)
    $notifyCands = @()
    $batteryCands = @()
    if ($script:ScanRows) {
        $notifyCands = @($script:ScanRows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) } | ForEach-Object { $_.Package })
        $batteryCands = @($script:ScanRows.Values | Where-Object { $_.Installed -and -not $_.Disabled } | ForEach-Object { $_.Package })
    }
    $notifyCounts = Get-PresetGroupCounts -CandidatePackages $notifyCands
    $batteryCounts = Get-PresetGroupCounts -CandidatePackages $batteryCands
    $allLabel = (T 'Все приложения')

    $script:Gui.UpdatingCombos = $true
    try {
        foreach ($pair in @(
            @{ Combo = $script:Gui.NotifyPreset; Counts = $notifyCounts },
            @{ Combo = $script:Gui.BatteryPreset; Counts = $batteryCounts }
        )) {
            $combo = $pair.Combo
            if (-not $combo -or $combo.IsDisposed) { continue }
            $prevId = Gui-GetSelectedPresetId -Combo $combo
            $counts = $pair.Counts
            $combo.BeginUpdate()
            try {
                $combo.Items.Clear()
                $combo.DisplayMember = 'Text'
                $allCnt = if ($counts.ContainsKey('all')) { [int]$counts['all'] } else { 0 }
                [void]$combo.Items.Add((New-PresetComboItem -Id 'all' -Text ($allLabel + ' (' + $allCnt + ')')))
                foreach ($g in $groups) {
                    $cnt = if ($counts.ContainsKey($g.Id)) { [int]$counts[$g.Id] } else { 0 }
                    [void]$combo.Items.Add((New-PresetComboItem -Id $g.Id -Text ($g.Title + ' (' + $cnt + ')')))
                }
                $targetIdx = 0
                for ($i = 0; $i -lt $combo.Items.Count; $i++) {
                    if ($combo.Items[$i].Id -eq $prevId) { $targetIdx = $i; break }
                }
                $combo.SelectedIndex = $targetIdx
            } finally {
                $combo.EndUpdate()
            }
        }
    } finally {
        $script:Gui.UpdatingCombos = $false
    }
    Gui-UpdatePresetHints
}

function Gui-FillNotify {
    if (-not $script:Gui -or -not $script:ScanRows) { return }
    if ($script:Gui.Form -and $script:Gui.Form.IsDisposed) { return }
    $grid = $script:Gui.NotifyGrid
    if (-not $grid -or $grid.IsDisposed -or $grid.Columns.Count -eq 0) { return }

    $presetId = Gui-GetSelectedPresetId -Combo $script:Gui.NotifyPreset
    $resolvedGroup = if ($presetId -ne 'all' -and (Get-Command -Name 'Resolve-AppPresetGroup' -ErrorAction SilentlyContinue)) {
        Resolve-AppPresetGroup -GroupId $presetId
    } else { $null }
    $statusFilter = if ($script:Gui.NotifyStatusFilter) { $script:Gui.NotifyStatusFilter.SelectedIndex } else { 0 }
    $sortMode = if ($script:Gui.NotifySort) { $script:Gui.NotifySort.SelectedIndex } else { 0 }
    $needle = if ($script:Gui.NotifySearch) { ([string]$script:Gui.NotifySearch.Text).Trim().ToLowerInvariant() } else { '' }

    $order = @{}
    for ($i = 0; $i -lt $script:ImportantPackages.Count; $i++) { $order[$script:ImportantPackages[$i]] = $i }
    $baseRows = @($script:ScanRows.Values | Where-Object { $_.Installed -and -not $_.Disabled -and ($null -ne $_.Grant -or $_.Launchable) })
    if ($sortMode -eq 1) {
        $rows = @($baseRows | Sort-Object @{ Expression = { if ($_.Cats) { $_.Cats.Count } else { -1 } }; Descending = $true }, Name)
    } elseif ($sortMode -eq 2) {
        $rows = @($baseRows | Sort-Object Name, Package)
    } else {
        $rows = @($baseRows | Sort-Object @{ Expression = { if ($order.ContainsKey($_.Package)) { $order[$_.Package] } else { 999 } } }, Name)
    }

    $presetMatchedTotal = 0
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        foreach ($r in $rows) {
            if ($resolvedGroup) {
                if (-not (Test-PackageMatchesPreset -Package $r.Package -Group $resolvedGroup)) { continue }
                $presetMatchedTotal++
            }
            $st = Get-AppNotificationStatus -Row $r
            if ($statusFilter -eq 1 -and $st -ne 'allowed') { continue }
            if ($statusFilter -eq 2 -and $st -ne 'denied') { continue }
            if ($needle) {
                $hay = (([string]$r.Name) + ' ' + ([string]$r.Package)).ToLowerInvariant()
                if (-not $hay.Contains($needle)) { continue }
            }
            $perm = switch ($st) {
                'allowed' { 'Разрешено' }
                'denied'  { 'Запрещено' }
                default   { 'нет данных' }
            }
            $ch = if ($r.Cats) { 'каналов: ' + $r.Cats.Count } else { 'каналов нет' }
            $idx = $grid.Rows.Add($false, $r.Name, $r.Package, $perm, $ch)
            $grid.Rows[$idx].Tag = $r.Package
            $grid.Rows[$idx].Cells['Channels'].Tag = $(if ($r.Cats) { [int]$r.Cats.Count } else { -1 })
        }
        if ($presetId -ne 'all' -and $presetMatchedTotal -eq 0) {
            Set-GuiText -Control $script:Gui.NotifyCount -RuText 'Строк: 0 (нет установленных из группы)'
        } else {
            Set-GuiText -Control $script:Gui.NotifyCount -RuText ('Строк: ' + $grid.Rows.Count)
        }
    } finally {
        $grid.ResumeLayout()
    }
    Gui-UpdatePresetHints
    Apply-Language
}

function Gui-FillBattery {
    if (-not $script:Gui -or -not $script:ScanRows) { return }
    if ($script:Gui.Form -and $script:Gui.Form.IsDisposed) { return }
    $grid = $script:Gui.BatteryGrid
    if (-not $grid -or $grid.IsDisposed -or $grid.Columns.Count -eq 0) { return }

    $presetId = Gui-GetSelectedPresetId -Combo $script:Gui.BatteryPreset
    $resolvedGroup = if ($presetId -ne 'all' -and (Get-Command -Name 'Resolve-AppPresetGroup' -ErrorAction SilentlyContinue)) {
        Resolve-AppPresetGroup -GroupId $presetId
    } else { $null }
    $filter = if ($script:Gui.BatteryFilter) { $script:Gui.BatteryFilter.SelectedIndex } else { 0 }
    $statusFilter = if ($script:Gui.BatteryStatusFilter) { $script:Gui.BatteryStatusFilter.SelectedIndex } else { 0 }
    $needle = if ($script:Gui.BatterySearch) { ([string]$script:Gui.BatterySearch.Text).Trim().ToLowerInvariant() } else { '' }
    $batState = $script:Gui.BatteryState
    if (-not $batState -and $script:Gui.IdleWhitelist) {
        $idleMap = @{}
        foreach ($ip in @($script:Gui.IdleWhitelist)) { if ($ip) { $idleMap[$ip] = $true } }
        $batState = [pscustomobject]@{ IdleAll = $idleMap; IdleUser = $idleMap; IdleSystem = @{}; RestrictedOps = @{}; StandbyBuckets = @{} }
    }

    $presetMatchedTotal = 0
    $usage = $script:Gui.BatteryUsage
    if (-not $usage) { $usage = @() }
    $hasUsageCol = $grid.Columns.Contains('Usage')
    $map = @{}
    $usageByPkg = @{}
    foreach ($u in $usage) {
        $map[$u.Package] = $u.Mah
        $usageByPkg[$u.Package] = $u
    }
    if ($filter -eq 2) {
        if ($null -eq $script:Gui.BgServices) {
            try { $script:Gui.BgServices = @(Get-RunningBgServices) } catch { $script:Gui.BgServices = @() }
        }
        $grid.SuspendLayout()
        try {
            $grid.Rows.Clear()
            foreach ($bg in @($script:Gui.BgServices)) {
                if ($resolvedGroup) {
                    if (-not (Test-PackageMatchesPreset -Package $bg.Package -Group $resolvedGroup)) { continue }
                    $presetMatchedTotal++
                }
                $st = Get-AppBatteryStatus -Package $bg.Package -BatteryState $batState
                if ($statusFilter -eq 1 -and $st.Status -ne 'allowed') { continue }
                if ($statusFilter -eq 2 -and $st.Status -ne 'restricted') { continue }
                if ($statusFilter -eq 3 -and $st.Status -ne 'optimized') { continue }
                if ($needle) {
                    $hay = (([string]$bg.Title) + ' ' + ([string]$bg.Package)).ToLowerInvariant()
                    if (-not $hay.Contains($needle)) { continue }
                }
                $kindTag = if ($bg.Is3rdParty) { (T 'Сервисов: ') + $bg.ServiceCount } else { (T 'Сист.: ') + $bg.ServiceCount }
                $modeText = (T $st.LabelRu) + ' · ' + $kindTag
                $desc = if ($bg.Sample) { $bg.Sample } else { (T 'Активен в памяти') }
                if ($hasUsageCol) {
                    $uEntry = $usageByPkg[$bg.Package]
                    $uCell = if ($uEntry) { Format-BatteryUsageCell $uEntry } else { (T 'в памяти') }
                    $idx = $grid.Rows.Add($false, $bg.Title, $bg.Package, ('{0:N1}' -f $bg.MemoryMb), $uCell, $modeText, $desc)
                    [int64]$uScore = if ($uEntry) { ($uEntry.FgMs * 100000) + $uEntry.CpuMs } else { [int64]0 }
                    $grid.Rows[$idx].Cells['Usage'].Tag = $uScore
                } else {
                    $idx = $grid.Rows.Add($false, $bg.Title, $bg.Package, ('{0:N1}' -f $bg.MemoryMb), $modeText, $desc)
                }
                $grid.Rows[$idx].Tag = $bg.Package
                $grid.Rows[$idx].Cells['Mah'].Tag = [double]$bg.MemoryMb
            }
            $sumSuf = ''
            if ($script:LastBatterySummary -and ($script:LastBatterySummary.OnBatteryMs -gt 0 -or $script:LastBatterySummary.ScreenOnMs -gt 0)) {
                if ($script:LastBatterySummary.OnBatteryMs -gt 0) { $sumSuf += (T ' · От зарядки: ') + (Format-BatteryDuration $script:LastBatterySummary.OnBatteryMs) }
                if ($script:LastBatterySummary.ScreenOnMs -gt 0) { $sumSuf += (T ' · Экран: ') + (Format-BatteryDuration $script:LastBatterySummary.ScreenOnMs) }
            }
            if ($presetId -ne 'all' -and $presetMatchedTotal -eq 0) {
                Set-GuiText -Control $script:Gui.BatteryCount -RuText ('Строк: 0 (нет установленных из группы)' + $sumSuf)
            } else {
                Set-GuiText -Control $script:Gui.BatteryCount -RuText ('Строк: ' + $grid.Rows.Count + $sumSuf)
            }
        } finally {
            $grid.ResumeLayout()
        }
        Gui-UpdatePresetHints
        Apply-Language
        return
    }

    $rows = @($script:ScanRows.Values | Where-Object { $_.Installed -and -not $_.Disabled } | Sort-Object @{ Expression = { if ($map.ContainsKey($_.Package)) { $map[$_.Package] } else { 0 } }; Descending = $true }, @{ Expression = { if ($usageByPkg.ContainsKey($_.Package)) { $usageByPkg[$_.Package].FgMs } else { 0 } }; Descending = $true }, Name)
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        foreach ($r in $rows) {
            if ($resolvedGroup) {
                if (-not (Test-PackageMatchesPreset -Package $r.Package -Group $resolvedGroup)) { continue }
                $presetMatchedTotal++
            }
            $uEntry = $usageByPkg[$r.Package]
            $mah = 0.0
            if ($map.ContainsKey($r.Package)) { $mah = [double]$map[$r.Package] }
            [int64]$fgMs = if ($uEntry -and $uEntry.PSObject.Properties['FgMs']) { [int64]$uEntry.FgMs } else { [int64]0 }
            [int64]$cpuMs = if ($uEntry -and $uEntry.PSObject.Properties['CpuMs']) { [int64]$uEntry.CpuMs } else { [int64]0 }
            if ($filter -eq 0 -and $mah -le 0 -and $fgMs -lt 1000) { continue }
            $st = Get-AppBatteryStatus -Package $r.Package -BatteryState $batState
            if ($statusFilter -eq 1 -and $st.Status -ne 'allowed') { continue }
            if ($statusFilter -eq 2 -and $st.Status -ne 'restricted') { continue }
            if ($statusFilter -eq 3 -and $st.Status -ne 'optimized') { continue }
            if ($needle) {
                $hay = (([string]$r.Name) + ' ' + ([string]$r.Package)).ToLowerInvariant()
                if (-not $hay.Contains($needle)) { continue }
            }
            if ($hasUsageCol) {
                $uCell = if ($uEntry -and $uEntry.PSObject.Properties['FgMs']) { Format-BatteryUsageCell $uEntry } else { '—' }
                $idx = $grid.Rows.Add($false, $r.Name, $r.Package, ('{0:N1}' -f $mah), $uCell, $st.LabelRu, $r.Note)
                $grid.Rows[$idx].Cells['Usage'].Tag = [int64](($fgMs * 100000) + $cpuMs)
            } else {
                $idx = $grid.Rows.Add($false, $r.Name, $r.Package, ('{0:N1}' -f $mah), $st.LabelRu, $r.Note)
            }
            $grid.Rows[$idx].Tag = $r.Package
            $grid.Rows[$idx].Cells['Mah'].Tag = $mah
        }
        $sumSuf = ''
        if ($script:LastBatterySummary -and ($script:LastBatterySummary.OnBatteryMs -gt 0 -or $script:LastBatterySummary.ScreenOnMs -gt 0)) {
            if ($script:LastBatterySummary.OnBatteryMs -gt 0) { $sumSuf += (T ' · От зарядки: ') + (Format-BatteryDuration $script:LastBatterySummary.OnBatteryMs) }
            if ($script:LastBatterySummary.ScreenOnMs -gt 0) { $sumSuf += (T ' · Экран: ') + (Format-BatteryDuration $script:LastBatterySummary.ScreenOnMs) }
        }
        if ($presetId -ne 'all' -and $presetMatchedTotal -eq 0) {
            Set-GuiText -Control $script:Gui.BatteryCount -RuText ('Строк: 0 (нет установленных из группы)' + $sumSuf)
        } else {
            Set-GuiText -Control $script:Gui.BatteryCount -RuText ('Строк: ' + $grid.Rows.Count + $sumSuf)
        }
    } finally {
        $grid.ResumeLayout()
    }
    Gui-UpdatePresetHints
    Apply-Language
}

function Append-RichJournalLine {
    param(
        [System.Windows.Forms.RichTextBox]$Box,
        [string]$Text,
        [System.Drawing.Color]$Color,
        [switch]$Bold
    )
    $start = $Box.TextLength
    $Box.AppendText($Text + "`r`n")
    $Box.Select($start, $Text.Length)
    $Box.SelectionColor = $Color
    if ($Bold) {
        $Box.SelectionFont = New-Object Drawing.Font($Box.Font, [Drawing.FontStyle]::Bold)
    } else {
        $Box.SelectionFont = $Box.Font
    }
    $Box.Select($Box.TextLength, 0)
}

function Gui-UpdateJournal {
    if (-not $script:Gui) { return }
    $box = $script:Gui.JournalBox
    $th = $script:Gui.Theme
    $entries = @()
    try { $entries = @(Get-JournalEntries) } catch { }
    $romLog = Join-Path $script:LogsDir 'romwatch.log'
    $romLines = @()
    if (Test-Path -LiteralPath $romLog) {
        $romLines = @(Get-Content -LiteralPath $romLog -Encoding UTF8 -Tail 50 -ErrorAction SilentlyContinue)
    }

    if ($box -is [System.Windows.Forms.RichTextBox] -and $th) {
        $box.SuspendLayout()
        try {
            $box.Clear()
            Append-RichJournalLine -Box $box -Text (T '=== История действий этого телефона ===') -Color $th.Accent -Bold
            if ($entries.Count -gt 0) {
                foreach ($j in ($entries | Select-Object -Last 200)) {
                    $line = ('{0}  {1,-10} {2,-10} {3}' -f $j.time, $j.event, $j.action, $j.package)
                    $c = $th.Text
                    if ($j.error) { $c = $th.Bad }
                    elseif ($j.event -in @('remove', 'disable', 'mute', 'restrict')) { $c = $th.Warn }
                    elseif ($j.event -in @('enable', 'unrestrict', 'restore', 'tweak', 'install')) { $c = $th.Ok }
                    Append-RichJournalLine -Box $box -Text $line -Color $c
                    if ($j.error) {
                        Append-RichJournalLine -Box $box -Text ('    [✗] ' + $j.error) -Color $th.Bad
                    }
                }
            } else {
                Append-RichJournalLine -Box $box -Text (T 'история пока пуста') -Color $th.TextDim
            }
            Append-RichJournalLine -Box $box -Text '' -Color $th.Text
            Append-RichJournalLine -Box $box -Text (T '=== Кастомные прошивки (ROM watch) ===') -Color $th.Accent -Bold
            if ($romLines.Count -gt 0) {
                foreach ($l in $romLines) {
                    $c = $th.Text
                    if ($l -match '\[new\]|FOUND|match') { $c = $th.Ok }
                    elseif ($l -match 'error|fail|\[!\]') { $c = $th.Bad }
                    elseif ($l -match 'check|none') { $c = $th.TextDim }
                    Append-RichJournalLine -Box $box -Text $l -Color $c
                }
            } else {
                Append-RichJournalLine -Box $box -Text (T 'проверки прошивок ещё не запускались') -Color $th.TextDim
            }
            $box.SelectionStart = $box.TextLength
            $box.ScrollToCaret()
        } finally {
            $box.ResumeLayout()
        }
        return
    }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('=== Журнал действий этого телефона ===')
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
    if ($romLines.Count -gt 0) {
        foreach ($l in $romLines) { [void]$sb.AppendLine($l) }
    } else {
        [void]$sb.AppendLine('romwatch.log пуст')
    }
    $box.Text = (T $sb.ToString())
}

function Append-RichOverviewKv {
    param(
        [System.Windows.Forms.RichTextBox]$Box,
        [string]$Key,
        [string]$Value,
        [System.Drawing.Color]$KeyColor,
        [System.Drawing.Color]$ValueColor
    )
    $kText = '  ' + $Key.PadRight(18) + ' '
    $s1 = $Box.TextLength
    $Box.AppendText($kText)
    $Box.Select($s1, $kText.Length)
    $Box.SelectionColor = $KeyColor
    $Box.SelectionFont = $Box.Font
    $s2 = $Box.TextLength
    $Box.AppendText($Value + "`r`n")
    $Box.Select($s2, $Value.Length)
    $Box.SelectionColor = $ValueColor
    $Box.SelectionFont = New-Object Drawing.Font($Box.Font, [Drawing.FontStyle]::Bold)
    $Box.Select($Box.TextLength, 0)
}

function Gui-FillOverview {
    if (-not $script:Gui) { return }
    $box = $script:Gui.OverviewBox
    if (-not $box -or $box.IsDisposed) { return }
    $th = $script:Gui.Theme
    $p = $script:DeviceProfile

    if ($box -is [System.Windows.Forms.RichTextBox] -and $th) {
        $box.SuspendLayout()
        try {
            $box.Clear()
            if (-not $p) {
                Append-RichJournalLine -Box $box -Text (T '◆ ДОБРО ПОЖАЛОВАТЬ') -Color $th.Accent -Bold
                Append-RichJournalLine -Box $box -Text (T '  Телефон ещё не проанализирован.') -Color $th.TextDim
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text
                Append-RichJournalLine -Box $box -Text (T '◆ БЫСТРЫЙ СТАРТ') -Color $th.Accent -Bold
                Append-RichJournalLine -Box $box -Text (T '  1. Подключите телефон с включённой отладкой по USB (или по Wi-Fi ADB).') -Color $th.Text
                Append-RichJournalLine -Box $box -Text (T '  2. Нажмите «Найти» и выберите телефон в списке.') -Color $th.Text
                Append-RichJournalLine -Box $box -Text (T '  3. Нажмите «Анализировать» — программа определит прошивку, пакеты и батарею.') -Color $th.Text
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text
                Append-RichJournalLine -Box $box -Text (T '◆ ЧТО БЕЗ ROOT, А ЧТО ТРЕБУЕТ ROOT / TEMP-ROOT') -Color $th.Accent -Bold
                Append-RichJournalLine -Box $box -Text (T '  • Без root (ADB): очистка лишнего софта (до защиты прошивки), умная рекламорезка, пуши и батарея сторонних программ, установка GCam и любых APK, ColorGoogle (Search -> Gemini до ребута), 165/185 Гц через 165 Armer на ColorOS (Каталог).') -Color $th.TextDim
                Append-RichJournalLine -Box $box -Text (T '  • С Temp-Root (если есть эксплойт под ядро, без анлока): отключение защищённых «state: default» CN-сервисов НАВСЕГДА после ребута, ограничение фона системных пакетов и сессионный Root-патч.') -Color $th.TextDim
                Append-RichJournalLine -Box $box -Text (T '  • Только постоянный Root: постоянные overlay и модули через перезагрузку, LSPosed (LuckyTool, ColorOS Mod, Status C17), смена поиска лаунчера на Chrome и кастомные ROM.') -Color $th.TextDim
            } else {
                Append-RichJournalLine -Box $box -Text (T '◆ УСТРОЙСТВО') -Color $th.Accent -Bold
                $supColor = if ($p.Level -eq 'tested') { $th.Ok } elseif ($p.Level -eq 'compatible') { $th.Info } else { $th.Warn }
                Append-RichOverviewKv -Box $box -Key (T 'Модель:') -Value ($p.Model + '  (' + $p.Device + ')') -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'Прошивка:') -Value (Format-DeviceProfile $p) -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'Сборка:') -Value $p.Build -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key 'Android:' -Value ($p.Android + '  (SDK ' + $p.Sdk + ')') -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'Регион:') -Value $(if ($p.Region) { $p.Region.ToUpperInvariant() } else { (T 'не определён') }) -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'Поддержка:') -Value ((T $p.LevelLabel) + ' — ' + (T $p.Detail)) -KeyColor $th.TextDim -ValueColor $supColor
                if ($p.Family -eq 'OnePlus' -and (Get-Command -Name 'Get-OnePlusArbStatus' -ErrorAction SilentlyContinue)) {
                    try {
                        $arb = Get-OnePlusArbStatus -Profile $p
                        if ($arb) {
                            $arbCol = if ($arb.ArbIndex -gt 0) { $th.Bad } elseif ($arb.SafeDowngrade -eq $true) { $th.Ok } else { $th.Warn }
                            Append-RichOverviewKv -Box $box -Key 'Anti-Rollback:' -Value (T $arb.StatusText) -KeyColor $th.TextDim -ValueColor $arbCol
                        }
                    } catch { }
                }
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text

                $feat = Get-FeatureSupport -Profile $p
                $on = New-Object System.Collections.Generic.List[string]
                $off = New-Object System.Collections.Generic.List[string]
                $names = [ordered]@{ Notifications = 'уведомления'; Battery = 'батарея'; PowerButton = 'кнопка питания'; SearchDots = 'поиск по точкам'; Ads = 'реклама'; Autostart = 'автозапуск' }
                foreach ($k in $names.Keys) {
                    if ($feat[$k]) { $on.Add((T $names[$k])) } else { $off.Add((T $names[$k])) }
                }
                Append-RichJournalLine -Box $box -Text (T '◆ ВОЗМОЖНОСТИ ПРОШИВКИ') -Color $th.Accent -Bold
                Append-RichOverviewKv -Box $box -Key (T 'Доступно:') -Value ('✓ ' + $(if ($on.Count -gt 0) { $on -join ', ' } else { (T 'только анализ и установка APK') })) -KeyColor $th.TextDim -ValueColor $th.Ok
                if ($off.Count -gt 0) {
                    Append-RichOverviewKv -Box $box -Key (T 'Недоступно:') -Value ('— ' + ($off -join ', ')) -KeyColor $th.TextDim -ValueColor $th.TextDim
                }
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text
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
                Append-RichJournalLine -Box $box -Text (T '◆ СТАТИСТИКА ПАКЕТОВ') -Color $th.Accent -Bold
                Append-RichOverviewKv -Box $box -Key (T 'Пакетов всего:') -Value ([string]$total) -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'В профиле:') -Value ([string]$inst) -KeyColor $th.TextDim -ValueColor $th.Text
                Append-RichOverviewKv -Box $box -Key (T 'Кандидаты:') -Value ([string]$opt) -KeyColor $th.TextDim -ValueColor $th.Info
                Append-RichOverviewKv -Box $box -Key (T 'Отключено:') -Value ([string]$dis) -KeyColor $th.TextDim -ValueColor $th.Warn
                Append-RichOverviewKv -Box $box -Key (T 'Защищено:') -Value ([string]$hard) -KeyColor $th.TextDim -ValueColor $th.TextDim
                Append-RichOverviewKv -Box $box -Key (T 'Убрано тулкитом:') -Value ([string]$removedByTool) -KeyColor $th.TextDim -ValueColor $th.Ok
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text
            }

            $warn = New-Object System.Collections.Generic.List[string]
            if ($script:UninstallRestricted) {
                $warn.Add('Android 17: системные пакеты можно только отключать, удаление требует root.')
            }
            if ($p -and $p.IsXiaomi) {
                $warn.Add('Xiaomi: для нажатий по экрану включите «Отладка по USB (настройки безопасности)», для установки APK — «Установка через USB».')
            }
            if ($p -and $p.IsVivo) {
                $warn.Add('vivo OriginOS: для надёжных пушей включите Автозапуск и Связанный запуск («Сервис» -> «vivo OriginOS: быстрые экраны»), выключите «Оптимизацию режима ожидания во сне» и запустите «CN Пуш-буст» (вкл. AOD).')
            }
            if ($p -and $p.Level -in @('unknown', 'custom')) {
                $warn.Add('Прошивка не распознана: очистка списком отключена, указывайте пакеты вручную (и соберите бандл Support для добавления поддержки).')
            }
            if ($script:SecondaryUsers -and $script:SecondaryUsers.Count -gt 0) {
                $warn.Add('Доп. профили / клоны (' + ($script:SecondaryUsers -join ', ') + '): очистка затрагивает только профиль владельца (user 0).')
            }
            if ($script:OtaChanged) {
                $warn.Add('Обнаружено обновление прошивки (' + $script:OtaChanged + '): проверьте возврат пакетов на вкладке «Сервис» -> «Проверка после OTA».')
            }
            if ($warn.Count -gt 0) {
                Append-RichJournalLine -Box $box -Text (T '◆ ВАЖНО') -Color $th.Warn -Bold
                foreach ($w in $warn) {
                    Append-RichJournalLine -Box $box -Text ('  [!] ' + (T $w)) -Color $th.Warn
                }
                Append-RichJournalLine -Box $box -Text '' -Color $th.Text
            }

            Append-RichJournalLine -Box $box -Text (T '◆ ПОДСКАЗКА') -Color $th.Accent -Bold
            Append-RichJournalLine -Box $box -Text (T '  • Перед применением всегда смотрите план на вкладке «Очистка».') -Color $th.TextDim
            Append-RichJournalLine -Box $box -Text (T '  • Любое действие можно откатить: вкладка «Откат» или restore -All.') -Color $th.TextDim
            Append-RichJournalLine -Box $box -Text (T '  • Сообщения «state: default» / «защищено прошивкой» — не поломка, а ограничение Android без root.') -Color $th.TextDim
            Append-RichJournalLine -Box $box -Text (T '  • Без root нельзя отключить защищённые «state: default» сервисы и ограничить фон системных служб; на ColorOS 165/185 Гц по приложениям открывает 165 Armer (Каталог), а GCam ставится обычным APK.') -Color $th.TextDim
            Append-RichJournalLine -Box $box -Text (T '  • Границу между вкладками и Живым журналом можно двигать мышью.') -Color $th.TextDim
            $box.SelectionStart = 0
            $box.ScrollToCaret()
        } finally {
            $box.ResumeLayout()
        }
        return
    }
}

function Gui-FillRestore {
    if (-not $script:Gui) { return }
    if ($script:Gui.Form -and $script:Gui.Form.IsDisposed) { return }
    $grid = $script:Gui.RestoreGrid
    if (-not $grid -or $grid.IsDisposed -or $grid.Columns.Count -eq 0) { return }
    $grid.SuspendLayout()
    try {
        $grid.Rows.Clear()
        $points = @()
        try { $points = @(Get-RestorePoints) } catch { }
        foreach ($pt in $points) {
            [void]$grid.Rows.Add($pt.Id, $pt.Time, $pt.Reason, $pt.Packages)
        }
        Set-GuiText -Control $script:Gui.RestoreCount -RuText ('Точек: ' + $grid.Rows.Count)
    } finally {
        $grid.ResumeLayout()
    }
    Gui-UpdatePresetHints
    Apply-Language
}

function Gui-ServiceGroup {
    param([string]$Title, [object[]]$Buttons)
    $theme = $script:Gui.Theme
    $group = New-Object System.Windows.Forms.GroupBox
    $group.Text = $Title
    $group.AutoSize = $false
    $group.Padding = New-Object Windows.Forms.Padding(0)
    $group.Margin = New-Object Windows.Forms.Padding(0)
    $group.BackColor = $theme.Panel
    $group.ForeColor = $theme.Text
    $group.Add_Paint({
        param($sender, $e)
        try {
            $th = $script:Gui.Theme
            if (-not $th) { return }
            $g = $e.Graphics
            $g.Clear($th.Panel)
            $titleText = [string]$sender.Text
            $textSize = [Windows.Forms.TextRenderer]::MeasureText($g, $titleText, $sender.Font)
            $topY = [int]([Math]::Max(6, $textSize.Height / 2))
            $rect = New-Object Drawing.Rectangle(0, $topY, ($sender.Width - 1), [Math]::Max(1, $sender.Height - $topY - 1))
            $pen = New-Object Drawing.Pen($th.Border, 1)
            $g.DrawRectangle($pen, $rect)
            $pen.Dispose()
            $maxTitleW = [Math]::Max(20, ($sender.Width - (S 20)))
            $titleW = [Math]::Min(($textSize.Width + (S 4)), $maxTitleW)
            $titleRect = New-Object Drawing.Rectangle((S 8), 0, $titleW, $textSize.Height)
            $bgBrush = New-Object Drawing.SolidBrush($th.Panel)
            $g.FillRectangle($bgBrush, $titleRect)
            $bgBrush.Dispose()
            $drawRect = New-Object Drawing.Rectangle((S 10), 0, [Math]::Max(10, ($maxTitleW - (S 2))), $textSize.Height)
            $flags = [Windows.Forms.TextFormatFlags]::NoPrefix -bor [Windows.Forms.TextFormatFlags]::EndEllipsis -bor [Windows.Forms.TextFormatFlags]::SingleLine
            [Windows.Forms.TextRenderer]::DrawText($g, $titleText, $sender.Font, $drawRect, $th.Text, $flags)
        } catch { }
    })
    $body = New-Object System.Windows.Forms.Panel
    $body.BackColor = $theme.Panel
    $btnList = @($Buttons)
    foreach ($b in $btnList) {
        $body.Controls.Add($b)
        $script:Gui.Buttons.Add($b)
    }
    $group.Controls.Add($body)
    $group.Tag = [pscustomobject]@{
        Body    = $body
        Buttons = $btnList
    }
    Register-Themed -Control $group -Role 'group'
    Register-Themed -Control $body -Role 'panel'
    return $group
}

function Resize-WrappedButton {
    param([System.Windows.Forms.Button]$Button, [int]$MinHeight = 40, [System.Drawing.Graphics]$Graphics = $null)
    if (-not $Button) { return }
    $ownG = $false
    $g = $Graphics
    try {
        $availW = [Math]::Max(80, ($Button.Width - $Button.Padding.Horizontal - (S 12)))
        if (-not $g) {
            $g = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
            $ownG = $true
        }
        $sz = $g.MeasureString([string]$Button.Text, $Button.Font, $availW)
        $needH = [Math]::Max((S $MinHeight), ([int][Math]::Ceiling($sz.Height) + $Button.Padding.Vertical + (S 22)))
        if ($Button.Height -ne $needH) { $Button.Height = $needH }
    } catch { } finally {
        if ($ownG -and $g) { try { $g.Dispose() } catch { } }
    }
}

function New-ServiceButton {
    param([string]$Text, [scriptblock]$Click, [switch]$Accent, [switch]$Disabled, [string]$Hint = '', [string]$CapKey = '')
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.UseMnemonic = $false
    $b.UseCompatibleTextRendering = $true
    $b.Tag = 'wrapbtn'
    $b.Width = (S 290)
    $b.Padding = New-Object Windows.Forms.Padding((S 10), (S 5), (S 10), (S 5))
    $b.Font = (New-UiFont -Size 9)
    $b.TextAlign = 'MiddleLeft'
    $b.FlatStyle = 'Flat'
    $b.Cursor = [Windows.Forms.Cursors]::Hand
    Resize-WrappedButton -Button $b -MinHeight 40
    if ($Click) { $b.Add_Click($Click) }
    if ($Hint -and (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue)) {
        Set-UiTooltip -Control $b -Text $Hint
    }
    if ($CapKey -and $script:Gui -and $null -ne $script:Gui.CapButtons) {
        $script:Gui.CapButtons.Add([pscustomobject]@{
            Button   = $b
            CapKey   = $CapKey
            BaseText = $Text
            BaseHint = $Hint
            Accent   = [bool]$Accent
        })
    }
    if ($Disabled) {
        $b.Tag = 'off'
        $b.Enabled = $false
    }
    Register-Themed -Control $b -Role $(if ($Accent) { 'accent' } else { 'button' })
    return $b
}

function Update-AdaptiveGroupLayout {
    param($State, [switch]$Force)
    if (-not $State -or $State.InLayout) { return }
    if (-not $State.Scroll -or $State.Scroll.IsDisposed -or -not $State.Canvas -or $State.Canvas.IsDisposed) { return }
    if ($State.Page -and -not $State.Page.Visible) {
        $State.Dirty = $true
        return
    }
    $availW = if ($State.ClipPanel -and -not $State.ClipPanel.IsDisposed -and $State.ClipPanel.ClientSize.Width -gt 0) {
        $State.ClipPanel.ClientSize.Width
    } else {
        $State.Scroll.ClientSize.Width
    }
    if ($availW -lt (S 120)) {
        $State.Dirty = $true
        return
    }
    if ((-not $Force) -and (-not $State.Dirty) -and ([Math]::Abs($availW - $State.LastWidth) -lt 2)) { return }

    $State.InLayout = $true
    try {
        $padL = S 2
        $padR = S 6
        $padT = S 2
        $padB = S 12
        $gapX = S 12
        $gapY = S 12
        $minColW = S $State.MinColWidth
        $groupPadX = S 10
        $groupPadB = S 10
        $btnGap = S 6

        $innerW = [Math]::Max((S 220), ($availW - $padL - $padR))
        $groups = @($State.Groups)
        if ($groups.Count -eq 0) { return }
        $cols = [int][Math]::Floor(($innerW + $gapX) / ($minColW + $gapX))
        $cols = [Math]::Max(1, [Math]::Min($State.MaxCols, [Math]::Min($groups.Count, $cols)))
        $colW = [int][Math]::Floor(($innerW - ($cols - 1) * $gapX) / $cols)
        $btnW = [Math]::Max((S 120), ($colW - ($groupPadX * 2)))

        $oldScrollY = [Math]::Max(0, -$State.Scroll.AutoScrollPosition.Y)
        $measureG = $null
        $State.Scroll.SuspendLayout()
        $State.Canvas.SuspendLayout()
        try {
            $measureG = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
            $colY = New-Object 'int[]' $cols
            for ($c = 0; $c -lt $cols; $c++) { $colY[$c] = $padT }

            foreach ($grp in $groups) {
                $bestCol = 0
                for ($c = 1; $c -lt $cols; $c++) {
                    if ($colY[$c] -lt $colY[$bestCol]) { $bestCol = $c }
                }

                $titleSz = [Windows.Forms.TextRenderer]::MeasureText($measureG, [string]$grp.Text, $grp.Font)
                $topOffset = [Math]::Max((S 22), ($titleSz.Height + (S 6)))

                $meta = $grp.Tag
                $body = $meta.Body
                $btns = @($meta.Buttons)
                $by = 0
                $body.SuspendLayout()
                try {
                    foreach ($b in $btns) {
                        if (-not $b -or $b.IsDisposed) { continue }
                        $b.Width = $btnW
                        Resize-WrappedButton -Button $b -MinHeight 40 -Graphics $measureG
                        $b.SetBounds(0, $by, $btnW, $b.Height)
                        $by += $b.Height + $btnGap
                    }
                } finally {
                    $body.ResumeLayout($false)
                }
                $bodyH = [Math]::Max(0, ($by - $btnGap))
                $body.SetBounds($groupPadX, $topOffset, $btnW, $bodyH)

                $grpH = $topOffset + $bodyH + $groupPadB
                $gx = $padL + ($bestCol * ($colW + $gapX))
                $gy = $colY[$bestCol]
                $grp.SetBounds($gx, $gy, $colW, $grpH)
                $grp.Invalidate()
                $colY[$bestCol] = $gy + $grpH + $gapY
            }

            $maxColY = 0
            for ($c = 0; $c -lt $cols; $c++) {
                if ($colY[$c] -gt $maxColY) { $maxColY = $colY[$c] }
            }
            $maxY = [Math]::Max((S 60), ($maxColY - $gapY + $padB))
            $viewH = [Math]::Max(1, $State.Scroll.ClientSize.Height)
            $newScrollY = [Math]::Min($oldScrollY, [Math]::Max(0, ($maxY - $viewH)))

            $State.Scroll.AutoScrollPosition = New-Object Drawing.Point(0, 0)
            $State.Canvas.SetBounds(0, 0, $availW, $maxY)
            $State.Scroll.AutoScrollMinSize = New-Object Drawing.Size(0, $maxY)
            if ($newScrollY -gt 0) {
                $State.Scroll.AutoScrollPosition = New-Object Drawing.Point(0, $newScrollY)
            }
            $State.LastWidth = $availW
            $State.Dirty = $false
        } finally {
            if ($measureG) { try { $measureG.Dispose() } catch { } }
            $State.Canvas.ResumeLayout($false)
            $State.Scroll.ResumeLayout($true)
        }
    } finally {
        $State.InLayout = $false
    }
    if ($State.Overlay) { try { $State.Overlay.Sync() } catch { } }
}

function New-AdaptiveGroupHost {
    param($Page, [object[]]$Groups, [int]$MinColWidth = 290, [int]$MaxCols = 4)
    $theme = $script:Gui.Theme
    $scroll = New-Object System.Windows.Forms.Panel
    $scroll.AutoScroll = $false
    $scroll.HorizontalScroll.Maximum = 0
    $scroll.HorizontalScroll.Enabled = $false
    $scroll.HorizontalScroll.Visible = $false
    $scroll.AutoScroll = $true
    $scroll.BackColor = $theme.Back

    $canvas = New-Object System.Windows.Forms.Panel
    $canvas.AutoSize = $false
    $canvas.Location = New-Object Drawing.Point(0, 0)
    $canvas.BackColor = $theme.Back
    $grpList = @($Groups)
    foreach ($g in $grpList) {
        $canvas.Controls.Add($g)
    }
    $scroll.Controls.Add($canvas)

    $hostWrap = New-DarkScrollHost -Control $scroll -Theme $theme -BackRole 'back'
    Register-Themed -Control $scroll -Role 'back'
    Register-Themed -Control $canvas -Role 'back'

    $state = [pscustomobject]@{
        Page        = $Page
        Scroll      = $scroll
        ClipPanel   = $scroll.Parent
        Canvas      = $canvas
        Overlay     = $(if ($hostWrap -ne $scroll) { $hostWrap.Tag } else { $null })
        Groups      = $grpList
        MinColWidth = $MinColWidth
        MaxCols     = $MaxCols
        LastWidth   = -1
        Dirty       = $true
        InLayout    = $false
    }
    if ($script:Gui -and $null -ne $script:Gui.AdaptiveGrids) {
        $script:Gui.AdaptiveGrids.Add($state)
    }
    $watch = if ($state.ClipPanel) { $state.ClipPanel } else { $scroll }
    $watch.Add_SizeChanged({ Update-AdaptiveGroupLayout -State $state }.GetNewClosure())
    return $hostWrap
}

function Gui-RelayoutAdaptiveGrids {
    param([switch]$Force)
    if (-not $script:Gui -or -not $script:Gui.AdaptiveGrids) { return }
    foreach ($st in $script:Gui.AdaptiveGrids) {
        Update-AdaptiveGroupLayout -State $st -Force:$Force
    }
}

function Gui-RefreshLogColors {
    if (-not $script:Gui -or -not $script:Gui.LogBox -or -not $script:Gui.LogEntries) { return }
    $box = $script:Gui.LogBox
    $th = $script:Gui.Theme
    if (-not ($box -is [Windows.Forms.RichTextBox]) -or -not $th) { return }
    $box.SuspendLayout()
    try {
        $box.Clear()
        foreach ($item in $script:Gui.LogEntries) {
            $color = switch ($item.Kind) {
                'ok'   { $th.Ok }
                'warn' { $th.Warn }
                'bad'  { $th.Bad }
                'head' { $th.Accent }
                default { $th.Text }
            }
            $s = $box.TextLength
            $box.AppendText($item.Line + "`r`n")
            $box.Select($s, $item.Line.Length)
            $box.SelectionColor = $color
            $box.SelectionFont = if ($item.Kind -eq 'head') { (New-UiFont -Size $box.Font.Size -Style Bold -Mono) } else { $box.Font }
        }
        $box.Select($box.TextLength, 0)
        $box.ScrollToCaret()
    } finally {
        $box.ResumeLayout()
    }
}

function Gui-ToggleTheme {
    $next = if ($script:Gui.Theme.Name -eq 'dark') { 'light' } else { 'dark' }
    Set-UiSetting -Name 'theme' -Value $next
    Apply-Theme (Get-Theme $next)
    Gui-ShowProfile $script:DeviceProfile
    Gui-FillOverview
    Gui-FillCleanup
    Gui-FillNotify
    Gui-FillBattery
    Gui-FillRestore
    Gui-RefreshLogColors
    Gui-UpdateJournal
}

function Gui-ToggleLanguage {
    $next = if ((Get-Lang) -eq 'en') { 'ru' } else { 'en' }
    Set-Lang $next
    if ($script:Gui.LangButton) {
        $script:Gui.LangButton.Text = if ($next -eq 'en') { 'RU' } else { 'EN' }
    }
    Apply-Language
    Gui-RefreshPresetCombos
    Gui-ShowProfile $script:DeviceProfile
    Gui-FillCleanup
    Gui-FillNotify
    Gui-FillBattery
    Gui-FillRestore
    Gui-FillOverview
    Gui-UpdateJournal
    Gui-Status 'Готово'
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
    Enable-AppDarkMode -Dark ($theme.Name -eq 'dark')

    $script:GuiActive = $true
    $script:Gui = @{
        Busy          = $false
        Buttons       = New-Object System.Collections.Generic.List[object]
        CapButtons    = New-Object System.Collections.Generic.List[object]
        Themed        = New-Object System.Collections.Generic.List[object]
        ComboPainters = New-Object System.Collections.Generic.List[object]
        ScrollOverlays = New-Object System.Collections.Generic.List[object]
        LogEntries     = New-Object System.Collections.Generic.List[object]
        TabButtons    = New-Object System.Collections.Generic.List[object]
        TabPages      = New-Object System.Collections.Generic.List[object]
        AdaptiveGrids = New-Object System.Collections.Generic.List[object]
        ActiveTab      = 0
        Devices        = @()
        BatteryUsage   = @()
        BatteryState   = $null
        UpdatingCombos = $false
        Theme          = $theme
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Android CN-to-Global Toolkit ' + $script:Version + ' · ColorOS · OxygenOS · HyperOS · Android'
    $form.StartPosition = 'CenterScreen'
    $form.Size = New-Object Drawing.Size((S 1380), (S 860))
    $form.MinimumSize = New-Object Drawing.Size((S 1140), (S 720))
    if ($env:OP16_GUI_TEST -and $env:OP16_GUI_SIZE -match '^(\d+)x(\d+)$') {
        $form.Size = New-Object Drawing.Size([int]$Matches[1], [int]$Matches[2])
    }
    $form.Font = (New-UiFont -Size 9)
    $form.BackColor = $theme.Back
    $form.ForeColor = $theme.Text
    try {
        $icoFile = Join-Path $script:Root 'assets\app.ico'
        if (Test-Path -LiteralPath $icoFile) { $form.Icon = New-Object Drawing.Icon($icoFile) }
    } catch { }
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
    Register-Themed -Control $headerLayout -Role 'header'
    $headerLayout.ColumnCount = 4
    $headerLayout.RowCount = 1
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 110))))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 130))))
    [void]$headerLayout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 120))))
    $header.Controls.Add($headerLayout)

    $headerText = New-Object System.Windows.Forms.TableLayoutPanel
    $headerText.Dock = 'Fill'
    $headerText.Margin = New-Object Windows.Forms.Padding(0)
    Register-Themed -Control $headerText -Role 'header'
    $headerText.ColumnCount = 1
    $headerText.RowCount = 2
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 38))))
    [void]$headerText.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $headerLayout.Controls.Add($headerText, 0, 0)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'Android CN-to-Global Toolkit'
    $title.UseMnemonic = $false
    $title.Font = (New-UiFont -Size 15.5 -Style Bold)
    $title.ForeColor = $theme.HeaderText
    $title.Dock = 'Fill'
    $title.TextAlign = 'BottomLeft'
    $title.Margin = New-Object Windows.Forms.Padding((S 22), (S 2), 0, 0)
    $headerText.Controls.Add($title, 0, 0)
    Register-Themed -Control $title -Role 'title'

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = 'Универсальная настройка ColorOS, OxygenOS, Realme UI, HyperOS, MIUI и Android без root'
    $subtitle.UseMnemonic = $false
    $subtitle.AutoEllipsis = $true
    $subtitle.Font = (New-UiFont -Size 9)
    $subtitle.ForeColor = $theme.HeaderSub
    $subtitle.Dock = 'Fill'
    $subtitle.TextAlign = 'TopLeft'
    $subtitle.Margin = New-Object Windows.Forms.Padding((S 24), (S 2), (S 8), 0)
    $headerText.Controls.Add($subtitle, 0, 1)
    Register-Themed -Control $subtitle -Role 'subtitle'

    $btnLang = New-Object System.Windows.Forms.Button
    $btnLang.Text = if ((Get-Lang) -eq 'en') { 'RU' } else { 'EN' }
    $btnLang.Width = (S 100)
    $btnLang.Height = (S 28)
    $btnLang.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 6), 0)
    $btnLang.FlatStyle = 'Flat'
    $btnLang.UseVisualStyleBackColor = $false
    $btnLang.BackColor = $theme.Header
    $btnLang.ForeColor = $theme.HeaderText
    $btnLang.FlatAppearance.BorderColor = $theme.HeaderSub
    $btnLang.FlatAppearance.MouseOverBackColor = $theme.Accent
    $btnLang.Add_Click({ Gui-ToggleLanguage })
    $headerLayout.Controls.Add($btnLang, 1, 0)
    $script:Gui.Buttons.Add($btnLang)
    $script:Gui.LangButton = $btnLang
    Register-Themed -Control $btnLang -Role 'headerButton'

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
    $headerLayout.Controls.Add($btnTheme, 2, 0)
    $script:Gui.Buttons.Add($btnTheme)
    Register-Themed -Control $btnTheme -Role 'headerButton'

    $ver = New-Object System.Windows.Forms.Label
    $ver.Text = 'v' + $script:Version
    $ver.Font = (New-UiFont -Size 9)
    $ver.ForeColor = $theme.HeaderSub
    $ver.Dock = 'Fill'
    $ver.TextAlign = 'MiddleRight'
    $ver.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 20), 0)
    $headerLayout.Controls.Add($ver, 3, 0)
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
    $deviceBox.Width = (S 245)
    $deviceBox.Add_SelectedIndexChanged({ Sync-SelectedDeviceFromBox })
    $flow.Controls.Add((New-ComboWrap -Combo $deviceBox -Margin (New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0))))
    $script:Gui.DeviceBox = $deviceBox

    $btnFind = New-Object System.Windows.Forms.Button
    $btnFind.Text = 'Найти'
    $btnFind.Width = (S 76)
    $btnFind.Height = (S 28)
    $btnFind.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0)
    $btnFind.FlatStyle = 'Flat'
    $btnFind.Cursor = [Windows.Forms.Cursors]::Hand
    $btnFind.Add_Click({ Gui-Find })
    Set-UiTooltip -Control $btnFind -Text '[Безопасно] Ищет телефон по USB или Wi-Fi ADB и сразу подсказывает, если висит запрос «Разрешить отладку по USB» или не выбран режим USB («Передача файлов», на ColorOS 17 — «USB-модем»).'
    $flow.Controls.Add($btnFind)
    $script:Gui.Buttons.Add($btnFind)
    Register-Themed -Control $btnFind -Role 'button'

    $btnScan = New-Object System.Windows.Forms.Button
    $btnScan.Text = 'Анализировать'
    $btnScan.Width = (S 118)
    $btnScan.Height = (S 28)
    $btnScan.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0)
    $btnScan.FlatStyle = 'Flat'
    $btnScan.Cursor = [Windows.Forms.Cursors]::Hand
    $btnScan.Add_Click({ Gui-Scan })
    Set-UiTooltip -Control $btnScan -Text '[Безопасно · только чтение] Определяет модель, прошивку, регион (CN/Global), индекс ARB, root (su) и собирает список программ без каких-либо изменений на телефоне.'
    $flow.Controls.Add($btnScan)
    $script:Gui.Buttons.Add($btnScan)
    Register-Themed -Control $btnScan -Role 'accent'

    $btnHelp = New-Object System.Windows.Forms.Button
    $btnHelp.Text = 'Справка'
    $btnHelp.Width = (S 80)
    $btnHelp.Height = (S 28)
    $btnHelp.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 6), 0)
    $btnHelp.FlatStyle = 'Flat'
    $btnHelp.Cursor = [Windows.Forms.Cursors]::Hand
    $btnHelp.Add_Click({
        $text = (T '1. Скачайте ZIP со страницы Releases -> Assets (зелёная кнопка Code и Source code не нужны).') + "`r`n" +
                (T '2. Распакуйте архив и запустите AndroidToolkit.exe (или Start.cmd); при первом запуске согласитесь скачать ADB.') + "`r`n" +
                (T '3. На телефоне: Настройки -> Об устройстве -> Версия (7 нажатий) -> Для разработчиков -> включить «Отладка по USB». Рядом с ПК выберите режим USB: «Передача файлов» (на ColorOS 17 — «USB-модем»).') + "`r`n" +
                (T '4. Подключите кабель, разблокируйте телефон и подтвердите запрос «Разрешить отладку по USB» (галочка «Всегда разрешать»).') + "`r`n" +
                (T '5. В окне программы на ПК: «Найти» -> выбрать телефон -> «Анализировать».') + "`r`n" +
                (T '6. Нажмите «С чего начать (мастер)» — он проведёт по шагам: точка отката -> очистка -> глобализация -> базовые приложения -> уведомления.') + "`r`n" +
                (T '7. Сначала настройте чистый телефон программой, и только потом входите в аккаунты и переносите данные.') + "`r`n" +
                (T '8. Если что-то не так — вкладка «Откат» вернёт изменения. Кнопка «Вики» (вкладка «0. С нуля») — подробные инструкции простым языком.') + "`r`n`r`n" +
                (T 'Программа меняет настройки телефона на ваш страх и риск. Подробности — README.md и docs\.')
        $null = Show-Msg $text, (T 'Краткая инструкция: с чего начать'), 'OK', 'Information'
    })
    Set-UiTooltip -Control $btnHelp -Text '[Безопасно] Короткая памятка: что скачать, как подключить телефон, что нажимать в окне на ПК и как откатить изменения.'
    $flow.Controls.Add($btnHelp)
    $script:Gui.Buttons.Add($btnHelp)
    Register-Themed -Control $btnHelp -Role 'button'

    $btnWiki = New-Object System.Windows.Forms.Button
    $btnWiki.Text = 'Вики'
    $btnWiki.Width = (S 70)
    $btnWiki.Height = (S 28)
    $btnWiki.Margin = New-Object Windows.Forms.Padding(0, (S 2), (S 8), 0)
    $btnWiki.FlatStyle = 'Flat'
    $btnWiki.Cursor = [Windows.Forms.Cursors]::Hand
    $btnWiki.Add_Click({ Gui-WikiDialog })
    Set-UiTooltip -Control $btnWiki -Text '[Для новичков] Инструкции простым языком: вкладка «0. С нуля» (что скачать, как подключить телефон), словарь без сложных терминов (без root vs Root, Shizuku, Zygisk, ARB) и локальное обновление ColorOS.'
    $flow.Controls.Add($btnWiki)
    $script:Gui.Buttons.Add($btnWiki)
    Register-Themed -Control $btnWiki -Role 'button'

    $badge = New-Object System.Windows.Forms.Label
    $badge.Text = 'Не проверено'
    $badge.AutoSize = $false
    $badge.Size = New-Object Drawing.Size((S 132), (S 24))
    $badge.TextAlign = 'MiddleCenter'
    $badge.Font = (New-UiFont -Size 8 -Style Bold)
    $badge.BackColor = $theme.Muted
    $badge.ForeColor = [Drawing.Color]::White
    $badge.Margin = New-Object Windows.Forms.Padding((S 2), (S 4), (S 10), 0)
    Set-UiTooltip -Control $badge -Text '[Статус проверки] Показывает уровень совместимости устройства после нажатия «Анализировать».'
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

    $mainSplit = New-Object System.Windows.Forms.SplitContainer
    $mainSplit.Dock = 'Fill'
    $mainSplit.Orientation = 'Vertical'
    $mainSplit.SplitterWidth = (S 6)
    $mainSplit.Panel1.Padding = New-Object Windows.Forms.Padding(0)
    $mainSplit.Panel2.Padding = New-Object Windows.Forms.Padding(0)
    $root.Controls.Add($mainSplit, 0, 2)
    $script:Gui.MainSplit = $mainSplit
    Register-Themed -Control $mainSplit -Role 'splitter'

    $tabWrap = New-Object System.Windows.Forms.Panel
    $tabWrap.Dock = 'Fill'
    $tabWrap.BackColor = $theme.Back
    $mainSplit.Panel1.Controls.Add($tabWrap)
    Register-Themed -Control $tabWrap -Role 'back'

    $tabHost = New-Object System.Windows.Forms.Panel
    $tabHost.Dock = 'Fill'
    $tabHost.BackColor = $theme.Back
    $tabWrap.Controls.Add($tabHost)
    Register-Themed -Control $tabHost -Role 'back'

    $tabDivider = New-Object System.Windows.Forms.Panel
    $tabDivider.Dock = 'Top'
    $tabDivider.Height = 1
    $tabDivider.BackColor = $theme.Border
    $tabWrap.Controls.Add($tabDivider)
    Register-Themed -Control $tabDivider -Role 'border'

    $tabBar = New-Object System.Windows.Forms.FlowLayoutPanel
    $tabBar.Dock = 'Top'
    $tabBar.Height = (S 36)
    $tabBar.WrapContents = $false
    $tabBar.Padding = New-Object Windows.Forms.Padding((S 8), (S 4), (S 8), (S 3))
    $tabBar.BackColor = $theme.Back
    $tabWrap.Controls.Add($tabBar)
    Register-Themed -Control $tabBar -Role 'back'

    function Add-GuiTab {
        param([string]$Title)
        $idx = $script:Gui.TabPages.Count
        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = $Title
        $btn.AutoSize = $true
        $btn.MinimumSize = New-Object Drawing.Size((S 78), (S 28))
        $btn.Height = (S 28)
        $btn.Padding = New-Object Windows.Forms.Padding((S 10), 0, (S 10), 0)
        $btn.Margin = New-Object Windows.Forms.Padding(0, 0, (S 4), 0)
        $btn.FlatStyle = 'Flat'
        $btn.Cursor = [Windows.Forms.Cursors]::Hand
        $tabIndex = $idx
        $btn.Add_Click({ Select-GuiTab $tabIndex }.GetNewClosure())
        $tabBar.Controls.Add($btn)
        $script:Gui.TabButtons.Add($btn)
        Register-Themed -Control $btn -Role 'tabButton'

        $page = New-Object System.Windows.Forms.Panel
        $page.Dock = 'Fill'
        $page.Padding = New-Object Windows.Forms.Padding((S 8))
        $page.Visible = ($idx -eq 0)
        $tabHost.Controls.Add($page)
        $script:Gui.TabPages.Add($page)
        Register-Themed -Control $page -Role 'tab'
        return $page
    }

    $tabsCompat = [pscustomobject]@{ TabPages = $script:Gui.TabPages }
    $tabsCompat | Add-Member -MemberType ScriptProperty -Name SelectedIndex -Value {
        return $script:Gui.ActiveTab
    } -SecondValue {
        param($val)
        Select-GuiTab ([int]$val)
    }
    $script:Gui.Tabs = $tabsCompat

    # --- Обзор ---
    $pageOverview = Add-GuiTab -Title 'Обзор'
    $layOverview = New-Object System.Windows.Forms.TableLayoutPanel
    $layOverview.Dock = 'Fill'
    $layOverview.ColumnCount = 1
    $layOverview.RowCount = 2
    [void]$layOverview.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 38))))
    [void]$layOverview.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageOverview.Controls.Add($layOverview)

    $barOverviewQuick = New-Object System.Windows.Forms.FlowLayoutPanel
    $barOverviewQuick.Dock = 'Fill'
    $barOverviewQuick.WrapContents = $false
    $layOverview.Controls.Add($barOverviewQuick, 0, 0)

    foreach ($qBtn in @(
        @{ Text = 'С чего начать (мастер)'; W = 175; Accent = $true; Hint = '[Для новичков · без root] Пошагово ведёт по настройке нового CN-телефона: подключение -> точка восстановления -> очистка -> глобализация -> базовые приложения -> уведомления.'; Click = { Gui-SetupWizardDialog } },
        @{ Text = 'Перенос телефона';       W = 148; Accent = $false; Hint = '[Без root или с Root] Переносит приложения (.apk / split / OBB) со старого телефона на новый с защитой от дублей.'; Click = { Gui-TransferDialog } },
        @{ Text = 'Магазин приложений';     W = 158; Accent = $false; Hint = '[Безопасно] Каталог 65+ проверенных программ (FOSS, VPN, Google, OTA Pulse, ColorGoogle) + поиск по F-Droid, IzzyOnDroid и GitHub.'; Click = { Gui-CatalogDialog } },
        @{ Text = 'Ввод с ПК / Скрин';      W = 142; Accent = $false; Hint = '[Однократно] Позволяет вставлять пароли/ссылки с клавиатуры ПК прямо в телефон и сохранять PNG-скриншот экрана.'; Click = { Gui-RemoteInputDialog } },
        @{ Text = 'Обновления';             W = 112; Accent = $false; Hint = '[Безопасно · проверка] Проверяет наличие новой версии тулкита на GitHub Releases.'; Click = {
            Gui-Run 'Проверка обновлений' {
                $info = Invoke-UpdateCheckCli
                if ($info.HasUpdate) {
                    $ans = Show-Msg ((T 'Доступна новая версия: ') + $info.LatestVersion + "`r`n" + (T 'Открыть страницу релиза для скачивания?')), (T 'Обновление'), 'YesNo', 'Information'
                    if ($ans -eq 'Yes' -and $info.Url) { Start-Process -FilePath $info.Url }
                } else {
                    $null = Show-Msg ((T 'У вас уже установлена последняя версия: ') + $info.CurrentVersion), (T 'Обновление'), 'OK', 'Information'
                }
            }
        } }
    )) {
        $qb = New-Object System.Windows.Forms.Button
        $qb.Text = $qBtn.Text
        $qb.Width = (S $qBtn.W)
        $qb.Height = (S 28)
        $qb.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
        $qb.FlatStyle = 'Flat'
        $qb.Cursor = [Windows.Forms.Cursors]::Hand
        $qb.UseMnemonic = $false
        $qb.UseCompatibleTextRendering = $true
        if ($qBtn.Hint) { Set-UiTooltip -Control $qb -Text $qBtn.Hint }
        $qb.Add_Click($qBtn.Click)
        $barOverviewQuick.Controls.Add($qb)
        $script:Gui.Buttons.Add($qb)
        Register-Themed -Control $qb -Role $(if ($qBtn.Accent) { 'accent' } else { 'button' })
    }

    $overviewBox = New-Object System.Windows.Forms.RichTextBox
    $overviewBox.ReadOnly = $true
    $overviewBox.DetectUrls = $true
    $overviewBox.WordWrap = $true
    $overviewBox.BorderStyle = 'None'
    $overviewBox.ScrollBars = 'Vertical'
    $overviewBox.Font = (New-UiFont -Size 9.5 -Mono)
    $overviewBox.Add_LinkClicked({ param($s, $e) try { if ($e.LinkText) { Start-Process -FilePath $e.LinkText } } catch { } })
    $layOverview.Controls.Add((New-BorderWrap -Control $overviewBox -InnerPadding (S 8)), 0, 1)
    $script:Gui.OverviewBox = $overviewBox
    Register-Themed -Control $overviewBox -Role 'richbox'

    # --- Очистка ---
    $pageClean = Add-GuiTab -Title 'Очистка'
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
    $cleanFilter.Add_SelectedIndexChanged({ Gui-FillCleanup })
    $barCleanTop.Controls.Add((New-ComboWrap -Combo $cleanFilter -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0))))
    $script:Gui.CleanFilter = $cleanFilter

    $lblSearch = New-Object System.Windows.Forms.Label
    $lblSearch.Text = 'Поиск:'
    $lblSearch.AutoSize = $true
    $lblSearch.Margin = New-Object Windows.Forms.Padding((S 4), (S 9), (S 4), 0)
    $barCleanTop.Controls.Add($lblSearch)
    Register-Themed -Control $lblSearch -Role 'label'

    $cleanSearch = New-Object System.Windows.Forms.TextBox
    $cleanSearch.Add_TextChanged({ Gui-FillCleanup })
    $cleanSearchWrap = New-BorderWrap -Control $cleanSearch -InnerPadding (S 3) -Width (S 154) -Height (S 26) -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0))
    $barCleanTop.Controls.Add($cleanSearchWrap)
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
            $action = $row.Cells['Action'].Tag
            if (-not $action -or $action -eq 'Restore') { continue }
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

    $btnPresets = New-Object System.Windows.Forms.Button
    $btnPresets.Text = 'Пресеты (профили)'
    $btnPresets.Width = (S 145)
    $btnPresets.Height = (S 26)
    $btnPresets.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), 0)
    $btnPresets.FlatStyle = 'Flat'
    $btnPresets.Add_Click({ Gui-PresetDialog })
    $barCleanBottom.Controls.Add($btnPresets)
    $script:Gui.Buttons.Add($btnPresets)
    Register-Themed -Control $btnPresets -Role 'button'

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
    $layClean.Controls.Add((New-BorderWrap -Control $cleanGrid), 0, 1)
    $script:Gui.CleanGrid = $cleanGrid

    # --- Уведомления ---
    $pageNotify = Add-GuiTab -Title 'Уведомления'
    $layNotify = New-Object System.Windows.Forms.TableLayoutPanel
    $layNotify.Dock = 'Fill'
    $layNotify.ColumnCount = 1
    $layNotify.RowCount = 2
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$layNotify.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageNotify.Controls.Add($layNotify)

    $barNotifyWrap = New-Object System.Windows.Forms.TableLayoutPanel
    $barNotifyWrap.Dock = 'Fill'
    $barNotifyWrap.AutoSize = $true
    $barNotifyWrap.ColumnCount = 1
    $barNotifyWrap.RowCount = 2
    [void]$barNotifyWrap.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$barNotifyWrap.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    $layNotify.Controls.Add($barNotifyWrap, 0, 0)

    $barNotifyTop = New-Object System.Windows.Forms.FlowLayoutPanel
    $barNotifyTop.Dock = 'Fill'
    $barNotifyTop.AutoSize = $true
    $barNotifyTop.WrapContents = $true
    $barNotifyWrap.Controls.Add($barNotifyTop, 0, 0)

    $barNotifyBottom = New-Object System.Windows.Forms.FlowLayoutPanel
    $barNotifyBottom.Dock = 'Fill'
    $barNotifyBottom.AutoSize = $true
    $barNotifyBottom.WrapContents = $true
    $barNotifyWrap.Controls.Add($barNotifyBottom, 0, 1)

    $notifyPreset = New-Object System.Windows.Forms.ComboBox
    $notifyPreset.DropDownStyle = 'DropDownList'
    $notifyPreset.Width = (S 230)
    $notifyPreset.DropDownWidth = (S 300)
    $notifyPreset.Add_SelectedIndexChanged({
        if ($script:Gui.UpdatingCombos) { return }
        Gui-UpdatePresetHints
        Gui-FillNotify
    })
    $barNotifyTop.Controls.Add((New-ComboWrap -Combo $notifyPreset -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.NotifyPreset = $notifyPreset

    $notifyStatusFilter = New-Object System.Windows.Forms.ComboBox
    $notifyStatusFilter.DropDownStyle = 'DropDownList'
    $notifyStatusFilter.Width = (S 130)
    [void]$notifyStatusFilter.Items.AddRange(@('Все', 'Разрешено', 'Запрещено'))
    $notifyStatusFilter.SelectedIndex = 0
    $notifyStatusFilter.Add_SelectedIndexChanged({ Gui-FillNotify })
    $barNotifyTop.Controls.Add((New-ComboWrap -Combo $notifyStatusFilter -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.NotifyStatusFilter = $notifyStatusFilter

    $notifySort = New-Object System.Windows.Forms.ComboBox
    $notifySort.DropDownStyle = 'DropDownList'
    $notifySort.Width = (S 165)
    [void]$notifySort.Items.AddRange(@('По важности', 'По числу каналов', 'По имени'))
    $notifySort.SelectedIndex = 0
    $notifySort.Add_SelectedIndexChanged({ Gui-FillNotify })
    $barNotifyTop.Controls.Add((New-ComboWrap -Combo $notifySort -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.NotifySort = $notifySort

    $lblNotifySearch = New-Object System.Windows.Forms.Label
    $lblNotifySearch.Text = 'Поиск:'
    $lblNotifySearch.AutoSize = $true
    $lblNotifySearch.Margin = New-Object Windows.Forms.Padding((S 2), (S 9), (S 4), (S 4))
    $barNotifyTop.Controls.Add($lblNotifySearch)
    Register-Themed -Control $lblNotifySearch -Role 'label'

    $notifySearch = New-Object System.Windows.Forms.TextBox
    $notifySearch.Add_TextChanged({ Gui-FillNotify })
    $notifySearchWrap = New-BorderWrap -Control $notifySearch -InnerPadding (S 3) -Width (S 145) -Height (S 26) -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))
    $barNotifyTop.Controls.Add($notifySearchWrap)
    $script:Gui.NotifySearch = $notifySearch

    $notifyCount = New-Object System.Windows.Forms.Label
    $notifyCount.AutoSize = $true
    $notifyCount.Text = 'Строк: 0'
    $notifyCount.Margin = New-Object Windows.Forms.Padding((S 6), (S 9), 0, (S 4))
    $barNotifyTop.Controls.Add($notifyCount)
    $script:Gui.NotifyCount = $notifyCount
    Register-Themed -Control $notifyCount -Role 'dim'

    $btnNotifyAll = New-Object System.Windows.Forms.Button
    $btnNotifyAll.Text = 'Выбрать все'
    $btnNotifyAll.Width = (S 105)
    $btnNotifyAll.Height = (S 26)
    $btnNotifyAll.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnNotifyAll.FlatStyle = 'Flat'
    $btnNotifyAll.Add_Click({
        foreach ($row in $script:Gui.NotifyGrid.Rows) { $row.Cells['Pick'].Value = $true }
    })
    $barNotifyBottom.Controls.Add($btnNotifyAll)
    $script:Gui.Buttons.Add($btnNotifyAll)
    Register-Themed -Control $btnNotifyAll -Role 'button'

    $btnNotifyNone = New-Object System.Windows.Forms.Button
    $btnNotifyNone.Text = 'Снять все'
    $btnNotifyNone.Width = (S 90)
    $btnNotifyNone.Height = (S 26)
    $btnNotifyNone.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnNotifyNone.FlatStyle = 'Flat'
    $btnNotifyNone.Add_Click({
        foreach ($row in $script:Gui.NotifyGrid.Rows) { $row.Cells['Pick'].Value = $false }
    })
    $barNotifyBottom.Controls.Add($btnNotifyNone)
    $script:Gui.Buttons.Add($btnNotifyNone)
    Register-Themed -Control $btnNotifyNone -Role 'button'

    $btnEnableNotify = New-Object System.Windows.Forms.Button
    $btnEnableNotify.Text = 'Включить выбранные'
    $btnEnableNotify.Width = (S 150)
    $btnEnableNotify.Height = (S 26)
    $btnEnableNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnEnableNotify.FlatStyle = 'Flat'
    $btnEnableNotify.Add_Click({ Gui-ApplyNotify -Mute:$false })
    $barNotifyBottom.Controls.Add($btnEnableNotify)
    $script:Gui.Buttons.Add($btnEnableNotify)
    Register-Themed -Control $btnEnableNotify -Role 'accent'

    $btnMuteNotify = New-Object System.Windows.Forms.Button
    $btnMuteNotify.Text = 'Выключить выбранные'
    $btnMuteNotify.Width = (S 160)
    $btnMuteNotify.Height = (S 26)
    $btnMuteNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnMuteNotify.FlatStyle = 'Flat'
    $btnMuteNotify.Add_Click({ Gui-ApplyNotify -Mute:$true })
    $barNotifyBottom.Controls.Add($btnMuteNotify)
    $script:Gui.Buttons.Add($btnMuteNotify)
    Register-Themed -Control $btnMuteNotify -Role 'button'

    $btnRefreshNotify = New-Object System.Windows.Forms.Button
    $btnRefreshNotify.Text = 'Обновить'
    $btnRefreshNotify.Width = (S 90)
    $btnRefreshNotify.Height = (S 26)
    $btnRefreshNotify.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnRefreshNotify.FlatStyle = 'Flat'
    $btnRefreshNotify.Add_Click({ Gui-RefreshNotifications })
    $barNotifyBottom.Controls.Add($btnRefreshNotify)
    $script:Gui.Buttons.Add($btnRefreshNotify)
    Register-Themed -Control $btnRefreshNotify -Role 'button'

    $notifyPresetHint = New-Object System.Windows.Forms.Label
    $notifyPresetHint.AutoSize = $true
    $notifyPresetHint.Text = 'Совет: выберите шаблон (Мессенджеры, Банки РФ) — системным пакетам пуши не нужны'
    $notifyPresetHint.Margin = New-Object Windows.Forms.Padding((S 6), (S 9), 0, (S 4))
    $barNotifyBottom.Controls.Add($notifyPresetHint)
    $script:Gui.NotifyPresetHint = $notifyPresetHint
    Register-Themed -Control $notifyPresetHint -Role 'dim'

    $notifyGrid = New-Grid
    New-GridColumn -Grid $notifyGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $notifyGrid -Name 'Name' -Header 'Приложение' -Weight 34
    New-GridColumn -Grid $notifyGrid -Name 'Package' -Header 'Пакет' -Weight 30
    New-GridColumn -Grid $notifyGrid -Name 'Perm' -Header 'Разрешение' -Weight 12
    New-GridColumn -Grid $notifyGrid -Name 'Channels' -Header 'Каналы' -Weight 14
    $notifyGrid.Add_SortCompare({
        param($sender, $e)
        if ($e.Column.Name -eq 'Channels') {
            $n1 = -1; $n2 = -1
            if ($sender.Rows[$e.RowIndex1].Cells['Channels'].Tag -ne $null) { $n1 = [int]$sender.Rows[$e.RowIndex1].Cells['Channels'].Tag }
            if ($sender.Rows[$e.RowIndex2].Cells['Channels'].Tag -ne $null) { $n2 = [int]$sender.Rows[$e.RowIndex2].Cells['Channels'].Tag }
            $e.SortResult = $n1.CompareTo($n2)
            $e.Handled = $true
        }
    })
    $layNotify.Controls.Add((New-BorderWrap -Control $notifyGrid), 0, 1)
    $script:Gui.NotifyGrid = $notifyGrid
    if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
        Set-UiTooltip -Control $notifyPreset -Text '[Безопасно · фильтр] Тематический шаблон приложений (РФ и популярные сервисы) со счётчиком установленных программ.'
        Set-UiTooltip -Control $notifyStatusFilter -Text '[Безопасно · фильтр] Отбирает приложения по текущему статусу уведомлений: Все, Разрешено или Запрещено.'
        Set-UiTooltip -Control $notifySort -Text '[Безопасно] Сортировка списка: важные первыми, по количеству каналов уведомлений или по алфавиту.'
        Set-UiTooltip -Control $notifySearch -Text '[Безопасно · фильтр] Быстрый поиск по названию приложения или имени пакета.'
        Set-UiTooltip -Control $btnNotifyAll -Text '[Безопасно] Отмечает все строки, видимые с учётом текущих фильтров.'
        Set-UiTooltip -Control $btnNotifyNone -Text '[Безопасно] Снимает отметку со всех строк в таблице уведомлений.'
    }

    # --- Батарея ---
    $pageBattery = Add-GuiTab -Title 'Батарея'
    $layBattery = New-Object System.Windows.Forms.TableLayoutPanel
    $layBattery.Dock = 'Fill'
    $layBattery.ColumnCount = 1
    $layBattery.RowCount = 2
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$layBattery.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageBattery.Controls.Add($layBattery)

    $barBatteryWrap = New-Object System.Windows.Forms.TableLayoutPanel
    $barBatteryWrap.Dock = 'Fill'
    $barBatteryWrap.AutoSize = $true
    $barBatteryWrap.ColumnCount = 1
    $barBatteryWrap.RowCount = 2
    [void]$barBatteryWrap.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$barBatteryWrap.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    $layBattery.Controls.Add($barBatteryWrap, 0, 0)

    $barBatteryTop = New-Object System.Windows.Forms.FlowLayoutPanel
    $barBatteryTop.Dock = 'Fill'
    $barBatteryTop.AutoSize = $true
    $barBatteryTop.WrapContents = $true
    $barBatteryWrap.Controls.Add($barBatteryTop, 0, 0)

    $barBattery = New-Object System.Windows.Forms.FlowLayoutPanel
    $barBattery.Dock = 'Fill'
    $barBattery.AutoSize = $true
    $barBattery.WrapContents = $true
    $barBatteryWrap.Controls.Add($barBattery, 0, 1)

    $batteryPreset = New-Object System.Windows.Forms.ComboBox
    $batteryPreset.DropDownStyle = 'DropDownList'
    $batteryPreset.Width = (S 230)
    $batteryPreset.DropDownWidth = (S 300)
    $batteryPreset.Add_SelectedIndexChanged({
        if ($script:Gui.UpdatingCombos) { return }
        $pidSel = Gui-GetSelectedPresetId -Combo $script:Gui.BatteryPreset
        if ($pidSel -ne 'all' -and $script:Gui.BatteryFilter -and $script:Gui.BatteryFilter.SelectedIndex -eq 0) {
            $script:Gui.UpdatingCombos = $true
            try { $script:Gui.BatteryFilter.SelectedIndex = 1 } finally { $script:Gui.UpdatingCombos = $false }
        }
        Gui-UpdatePresetHints
        Gui-FillBattery
    })
    $barBatteryTop.Controls.Add((New-ComboWrap -Combo $batteryPreset -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.BatteryPreset = $batteryPreset

    $batteryFilter = New-Object System.Windows.Forms.ComboBox
    $batteryFilter.DropDownStyle = 'DropDownList'
    $batteryFilter.Width = (S 185)
    [void]$batteryFilter.Items.AddRange(@('С расходом', 'Все', 'Активные в фоне (живой)'))
    $batteryFilter.SelectedIndex = 0
    $batteryFilter.Add_SelectedIndexChanged({
        if ($script:Gui.UpdatingCombos) { return }
        Gui-FillBattery
    })
    $barBatteryTop.Controls.Add((New-ComboWrap -Combo $batteryFilter -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.BatteryFilter = $batteryFilter

    $batteryStatusFilter = New-Object System.Windows.Forms.ComboBox
    $batteryStatusFilter.DropDownStyle = 'DropDownList'
    $batteryStatusFilter.Width = (S 155)
    [void]$batteryStatusFilter.Items.AddRange(@('Все', 'Разрешено', 'Запрещено', 'Оптимизировано'))
    $batteryStatusFilter.SelectedIndex = 0
    $batteryStatusFilter.Add_SelectedIndexChanged({ Gui-FillBattery })
    $barBatteryTop.Controls.Add((New-ComboWrap -Combo $batteryStatusFilter -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))))
    $script:Gui.BatteryStatusFilter = $batteryStatusFilter

    $lblBatterySearch = New-Object System.Windows.Forms.Label
    $lblBatterySearch.Text = 'Поиск:'
    $lblBatterySearch.AutoSize = $true
    $lblBatterySearch.Margin = New-Object Windows.Forms.Padding((S 2), (S 9), (S 4), (S 4))
    $barBatteryTop.Controls.Add($lblBatterySearch)
    Register-Themed -Control $lblBatterySearch -Role 'label'

    $batterySearch = New-Object System.Windows.Forms.TextBox
    $batterySearch.Add_TextChanged({ Gui-FillBattery })
    $batterySearchWrap = New-BorderWrap -Control $batterySearch -InnerPadding (S 3) -Width (S 145) -Height (S 26) -Margin (New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4)))
    $barBatteryTop.Controls.Add($batterySearchWrap)
    $script:Gui.BatterySearch = $batterySearch

    $batteryCount = New-Object System.Windows.Forms.Label
    $batteryCount.AutoSize = $true
    $batteryCount.Text = 'Строк: 0'
    $batteryCount.Margin = New-Object Windows.Forms.Padding((S 6), (S 9), 0, (S 4))
    $barBatteryTop.Controls.Add($batteryCount)
    $script:Gui.BatteryCount = $batteryCount
    Register-Themed -Control $batteryCount -Role 'dim'

    $btnBatAll = New-Object System.Windows.Forms.Button
    $btnBatAll.Text = 'Выбрать все'
    $btnBatAll.Width = (S 105)
    $btnBatAll.Height = (S 26)
    $btnBatAll.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnBatAll.FlatStyle = 'Flat'
    $btnBatAll.Add_Click({
        foreach ($row in $script:Gui.BatteryGrid.Rows) { $row.Cells['Pick'].Value = $true }
    })
    $barBattery.Controls.Add($btnBatAll)
    $script:Gui.Buttons.Add($btnBatAll)
    Register-Themed -Control $btnBatAll -Role 'button'

    $btnBatNone = New-Object System.Windows.Forms.Button
    $btnBatNone.Text = 'Снять все'
    $btnBatNone.Width = (S 90)
    $btnBatNone.Height = (S 26)
    $btnBatNone.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnBatNone.FlatStyle = 'Flat'
    $btnBatNone.Add_Click({
        foreach ($row in $script:Gui.BatteryGrid.Rows) { $row.Cells['Pick'].Value = $false }
    })
    $barBattery.Controls.Add($btnBatNone)
    $script:Gui.Buttons.Add($btnBatNone)
    Register-Themed -Control $btnBatNone -Role 'button'

    $btnBatProfile = New-Object System.Windows.Forms.Button
    $btnBatProfile.Text = 'По профилю группы'
    $btnBatProfile.Width = (S 175)
    $btnBatProfile.Height = (S 26)
    $btnBatProfile.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnBatProfile.FlatStyle = 'Flat'
    $btnBatProfile.Enabled = $false
    $btnBatProfile.Add_Click({
        $bid = Gui-GetSelectedPresetId -Combo $script:Gui.BatteryPreset
        $grp = Get-AppPresetGroupById -GroupId $bid
        if (-not $grp -or $grp.BatteryRecommended -notin @('unrestricted', 'restricted')) { return }
        $mode = if ($grp.BatteryRecommended -eq 'unrestricted') { 'unrestrict' } else { 'restrict' }
        $picked = 0
        foreach ($row in $script:Gui.BatteryGrid.Rows) {
            $pkg = [string]$row.Tag
            if ($mode -eq 'restrict' -and (Test-IsBatteryProtectedPackage -Package $pkg -Row $(if ($script:ScanRows) { $script:ScanRows[$pkg] } else { $null }))) {
                $row.Cells['Pick'].Value = $false
                continue
            }
            $row.Cells['Pick'].Value = $true
            $picked++
        }
        if ($picked -gt 0) { Gui-ApplyBattery -Mode $mode }
    })
    $barBattery.Controls.Add($btnBatProfile)
    $script:Gui.Buttons.Add($btnBatProfile)
    $script:Gui.BtnBatteryGroupProfile = $btnBatProfile
    Register-Themed -Control $btnBatProfile -Role 'button'

    $btnRestrictBat = New-Object System.Windows.Forms.Button
    $btnRestrictBat.Text = 'Ограничить фон'
    $btnRestrictBat.Width = (S 120)
    $btnRestrictBat.Height = (S 26)
    $btnRestrictBat.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnRestrictBat.FlatStyle = 'Flat'
    $btnRestrictBat.Add_Click({ Gui-ApplyBattery -Mode 'restrict' })
    $barBattery.Controls.Add($btnRestrictBat)
    $script:Gui.Buttons.Add($btnRestrictBat)
    Register-Themed -Control $btnRestrictBat -Role 'accent'

    $btnUnrestricted = New-Object System.Windows.Forms.Button
    $btnUnrestricted.Text = 'Без ограничений'
    $btnUnrestricted.Width = (S 125)
    $btnUnrestricted.Height = (S 26)
    $btnUnrestricted.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnUnrestricted.FlatStyle = 'Flat'
    $btnUnrestricted.Add_Click({ Gui-ApplyBattery -Mode 'unrestrict' })
    $barBattery.Controls.Add($btnUnrestricted)
    $script:Gui.Buttons.Add($btnUnrestricted)
    Register-Themed -Control $btnUnrestricted -Role 'button'

    $btnStopBat = New-Object System.Windows.Forms.Button
    $btnStopBat.Text = 'Остановить'
    $btnStopBat.Width = (S 95)
    $btnStopBat.Height = (S 26)
    $btnStopBat.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnStopBat.FlatStyle = 'Flat'
    $btnStopBat.Add_Click({ Gui-ApplyBattery -Mode 'stop' })
    $barBattery.Controls.Add($btnStopBat)
    $script:Gui.Buttons.Add($btnStopBat)
    Register-Themed -Control $btnStopBat -Role 'button'

    $btnDisableBat = New-Object System.Windows.Forms.Button
    $btnDisableBat.Text = 'Отключить'
    $btnDisableBat.Width = (S 95)
    $btnDisableBat.Height = (S 26)
    $btnDisableBat.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnDisableBat.FlatStyle = 'Flat'
    $btnDisableBat.Add_Click({ Gui-ApplyBattery -Mode 'disable' })
    $barBattery.Controls.Add($btnDisableBat)
    $script:Gui.Buttons.Add($btnDisableBat)
    Register-Themed -Control $btnDisableBat -Role 'button'

    $btnUsage = New-Object System.Windows.Forms.Button
    $btnUsage.Text = 'Обновить'
    $btnUsage.Width = (S 90)
    $btnUsage.Height = (S 26)
    $btnUsage.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnUsage.FlatStyle = 'Flat'
    $btnUsage.Add_Click({ Gui-RefreshBattery })
    $barBattery.Controls.Add($btnUsage)
    $script:Gui.Buttons.Add($btnUsage)
    Register-Themed -Control $btnUsage -Role 'button'

    $btnBatOptimize = New-Object System.Windows.Forms.Button
    $btnBatOptimize.Text = 'Экономия и советы'
    $btnBatOptimize.Width = (S 145)
    $btnBatOptimize.Height = (S 26)
    $btnBatOptimize.Margin = New-Object Windows.Forms.Padding(0, (S 3), (S 6), (S 4))
    $btnBatOptimize.FlatStyle = 'Flat'
    $btnBatOptimize.Add_Click({ Gui-BatteryOptimizeDialog })
    $barBattery.Controls.Add($btnBatOptimize)
    $script:Gui.Buttons.Add($btnBatOptimize)
    Register-Themed -Control $btnBatOptimize -Role 'accent'

    $batteryPresetHint = New-Object System.Windows.Forms.Label
    $batteryPresetHint.AutoSize = $true
    $batteryPresetHint.Text = 'Выберите группу или статус фона'
    $batteryPresetHint.Margin = New-Object Windows.Forms.Padding((S 6), (S 9), 0, (S 4))
    $barBattery.Controls.Add($batteryPresetHint)
    $script:Gui.BatteryPresetHint = $batteryPresetHint
    Register-Themed -Control $batteryPresetHint -Role 'dim'

    $batteryGrid = New-Grid
    New-GridColumn -Grid $batteryGrid -Name 'Pick' -Header '' -Weight 5 -Check
    New-GridColumn -Grid $batteryGrid -Name 'Name' -Header 'Приложение' -Weight 26
    New-GridColumn -Grid $batteryGrid -Name 'Package' -Header 'Пакет' -Weight 23
    New-GridColumn -Grid $batteryGrid -Name 'Mah' -Header 'mAh' -Weight 8
    New-GridColumn -Grid $batteryGrid -Name 'Usage' -Header 'Время' -Weight 12
    New-GridColumn -Grid $batteryGrid -Name 'Mode' -Header 'Фон' -Weight 12
    New-GridColumn -Grid $batteryGrid -Name 'Note' -Header 'Примечание' -Weight 14
    $batteryGrid.Add_SortCompare({
        param($sender, $e)
        if ($e.Column.Name -eq 'Mah') {
            $m1 = 0.0; $m2 = 0.0
            if ($sender.Rows[$e.RowIndex1].Cells['Mah'].Tag -ne $null) { $m1 = [double]$sender.Rows[$e.RowIndex1].Cells['Mah'].Tag }
            if ($sender.Rows[$e.RowIndex2].Cells['Mah'].Tag -ne $null) { $m2 = [double]$sender.Rows[$e.RowIndex2].Cells['Mah'].Tag }
            $e.SortResult = $m1.CompareTo($m2)
            $e.Handled = $true
        } elseif ($e.Column.Name -eq 'Usage') {
            [int64]$u1 = 0; [int64]$u2 = 0
            if ($sender.Rows[$e.RowIndex1].Cells['Usage'].Tag -ne $null) { $u1 = [int64]$sender.Rows[$e.RowIndex1].Cells['Usage'].Tag }
            if ($sender.Rows[$e.RowIndex2].Cells['Usage'].Tag -ne $null) { $u2 = [int64]$sender.Rows[$e.RowIndex2].Cells['Usage'].Tag }
            $e.SortResult = $u1.CompareTo($u2)
            $e.Handled = $true
        }
    })
    $layBattery.Controls.Add((New-BorderWrap -Control $batteryGrid), 0, 1)
    $script:Gui.BatteryGrid = $batteryGrid
    if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
        Set-UiTooltip -Control $batteryPreset -Text '[Безопасно · фильтр] Тематический шаблон приложений (РФ и популярные сервисы) со счётчиком установленных программ.'
        Set-UiTooltip -Control $batteryStatusFilter -Text '[Безопасно · фильтр] Фильтр по реальному состоянию фона: Разрешено (Doze whitelist), Запрещено (appops ignore / restricted bucket) или Оптимизировано.'
        Set-UiTooltip -Control $batterySearch -Text '[Безопасно · фильтр] Быстрый поиск по названию приложения или имени пакета.'
        Set-UiTooltip -Control $btnBatAll -Text '[Безопасно] Отмечает все строки, видимые с учётом текущих фильтров.'
        Set-UiTooltip -Control $btnBatNone -Text '[Безопасно] Снимает отметку со всех строк в таблице батареи.'
        Set-UiTooltip -Control $btnBatProfile -Text '[Без root · с откатом] Отмечает видимые приложения группы и применяет рекомендуемый профиль («Без ограничений» для критичных, «Ограничить фон» для второстепенных, пропуская защищённые пакеты).'
        Set-UiTooltip -Control $btnBatOptimize -Text '[Без root · с откатом] Живой аудит расхода (Wi-Fi/BLE-поиск, мобильные данные на Wi-Fi, Adaptive Battery, заморозка кэша, LTPO, таймаут, Doze whitelist), советы под вашу прошивку и обратимое применение.'
    }

    # --- Откат ---
    $pageRestore = Add-GuiTab -Title 'Откат'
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
    $layRestore.Controls.Add((New-BorderWrap -Control $restoreGrid), 0, 1)
    $script:Gui.RestoreGrid = $restoreGrid

    # --- Сервис (адаптивная сетка с переносом 1 / 2 / 3+ колонок при изменении ширины окна) ---
    $pageService = Add-GuiTab -Title 'Сервис'

    $gGlobalize = Gui-ServiceGroup -Title 'Глобализация и антиреклама (без root)' -Buttons @(
        (New-ServiceButton 'Чеклист твиков глобализации (12 пунктов)' { Gui-GlobalizeChecklistDialog } -Accent -Hint 'Живой статус 12 твиков: показывает что уже применено, что не требуется на вашей прошивке, и срок действия каждого твика. [Постоянно / без root]'),
        (New-ServiceButton 'Умная рекламорезка (сохранить Магазин/Браузер)' { Gui-SmartAdsDialog } -Accent -Hint 'Выключает системные рекламные флаги, ad-SDK, промо-каналы уведомлений и тумблеры (ColorOS, HyperOS, vivo, Honor, Samsung), НЕ снося Магазин и Браузер. [Постоянно, проверить после OTA]'),
        (New-ServiceButton 'Полная глобализация ColorOS / OriginOS (без root)' {
            $ans = Show-Msg 'Применить безопасную глобализацию оболочки (экран «-1», NFC, Link to Windows, реклама, и для ColorOS — проверка APK, поиск по точкам, кнопка питания)? Ненужные шаги пропустятся автоматически. Создаётся точка восстановления.', 'Глобализация оболочки', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Глобализация' { Invoke-GlobalizePreset -Apply; Gui-FillRestore; Gui-UpdateJournal } }
        } -CapKey 'oem_global' -Hint 'Запускает пакет безопасной глобализации ColorOS/OxygenOS и vivo OriginOS: левый экран, NFC (вкл. vivo Pay), LinkWin, реклама, GMS Doze (gms/vending) и (для ColorOS) проверка APK / поиск по точкам / кнопка питания. [Постоянно]'),
        (New-ServiceButton 'Глобальные стоковые аналоги 1:1 (без CN)' {
            $ans = Show-Msg 'Установить глобальные стоковые аналоги 1:1 без китайского языка (для ColorOS: Калькулятор, Часы, Погода, Файлы, Диктофон, Компас, Панель, Заметки + Chrome/Календарь; для Xiaomi/vivo: Google/FOSS-замены и Chrome)? Более новые версии на телефоне не затираются.', 'Глобальные аналоги 1:1', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Глобальные аналоги 1:1' { Invoke-GlobalStockReplace -Apply; Gui-Scan; Gui-FillRestore; Gui-UpdateJournal } }
        } -Accent -Hint 'На ColorOS 16/17 ставит 1:1 глобальные версии OxygenOS/ColorOS из Global Pack (обновления -r с тем же ключом проходят без root), а также Chrome/Календарь; для HyperOS и OriginOS ставит глобальные аналоги и отключает CN-браузер. [Постоянно / без root]'),
        (New-ServiceButton 'Обои: Wallpaper Engine + замена CN' {
            $ans = Show-Msg 'Установить Wallpaper Engine (живые обои с ПК по Wi-Fi и локальные видео/GIF) и отключить китайский Theme Store и Pictorial-ленту? Обои меняются в самом приложении и в «Обои и стиль».', 'Обои', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Обои' { Invoke-WallpaperPack -Apply; Gui-Scan; Gui-FillRestore; Gui-UpdateJournal } }
        } -Hint 'Ставит официальный Wallpaper Engine для Android и автоматически отключает CN Theme Store и Pictorial. ColorfulEngine и системный выбор обоев остаются. [Постоянно / без root]'),
        (New-ServiceButton 'Левый экран: китайский / Shelf / убрать' {
            $pick = 'off'
            if ((Show-Msg 'Оставить китайский левый экран (Экран -1 / Breeno Feed)? Да = оставить китайский, Нет = убрать/заменить.' 'Левый экран' 'YesNo' 'Question') -eq 'Yes') {
                $pick = 'cn'
            } elseif ((Show-Msg 'Поставить глобальный OnePlus Shelf вместо китайского? Для этого нужен Temp-Root (китайская версия новее глобальной). Да = Shelf, Нет = просто убрать.' 'Левый экран' 'YesNo' 'Question') -eq 'Yes') {
                $pick = 'global'
            }
            Gui-Run 'Левый экран' { Invoke-ShelfCli -Mode $pick -Apply; Gui-Scan; Gui-FillRestore }
        } -Hint 'Режим левого экрана: оставить китайский, заменить на глобальный OnePlus Shelf (AssistantScreen, требует root из-за VERSION_DOWNGRADE) или убрать совсем. [Постоянно]'),
        (New-ServiceButton 'Поиск при свайпе вниз: Global / Google / off' {
            $pick = 'off'
            if ((Show-Msg 'Поставить глобальный GlobalSearch вместо китайского поиска? Да = поставить (тулкит сам проверит, останется ли кнопка «Поиск»), Нет = выбрать Google/выключить.' 'Поиск' 'YesNo' 'Question') -eq 'Yes') {
                $pick = 'global'
            } elseif ((Show-Msg 'Поставить Google вместо китайского поиска? Да = Google, Нет = выключить поиск совсем (кнопка «Поиск» исчезнет).' 'Поиск' 'YesNo' 'Question') -eq 'Yes') {
                $pick = 'google'
            }
            Gui-Run 'Поиск' { Invoke-GlobalSearchCli -Mode $pick -Apply; Gui-Scan; Gui-FillRestore }
        } -Hint 'Кнопка «Поиск» и свайп вниз: китайский HeyTap GlobalSearch меняется на глобальный или Google. Если у глобального пакета нет кнопки, тулкит не станет ломать рабочий стол. [Постоянно]'),
        (New-ServiceButton 'Что китайское ещё осталось' {
            Gui-Run 'Остатки' { Invoke-LeftoversCli | Write-Host; Gui-UpdateJournal }
        } -Hint 'Показывает активные китайские пакеты, где пользователь их видит и чем заменить. Список замен — config\cn-alternatives.json.'),
        (New-ServiceButton 'Источники APK' {
            Gui-Run 'Источники APK' { Show-ApkSources | Write-Host }
        } -Hint 'Показывает цепочку источников APK (своя папка, кэш, Global Pack, F-Droid, GitHub). Работает офлайн при наличии локальных APK.'),
        (New-ServiceButton 'Отключить рекламные пакеты (ads -Apply)' { Gui-Run 'Реклама' { Invoke-Ads -Apply; Gui-FillRestore } } -CapKey 'ads_sys' -Hint 'Отключает рекламные пакеты и флаги ColorOS, HyperOS / MIUI, vivo (OriginOS / FuntouchOS) и Samsung с точкой восстановления. Для остальных оболочек используйте Умную рекламорезку или AdGuard DNS. [Постоянно]'),
        (New-ServiceButton 'Твики экрана, герцовки, анимаций и сети' { Gui-DisplayTweaksDialog } -Hint 'Определяет частоты из dumpsys display, открывает 165 Armer в каталоге (165/185 Гц без root для OnePlus/ColorOS), ускоряет анимации до 0.5x, убирает экран -1 и включает Wi-Fi ADB TCP/5555.'),
        (New-ServiceButton 'Включить GMS и проверить Play Маркет' { Gui-Run 'GMS' { Enable-Gms } } -Hint 'Включает Google Mobile Services (oplus_gms_enable=1), добавляет GMS/Play Store/Android Auto в белый список Doze и проверяет наличие Play Маркета. [Постоянно]')
    )

    $gApk = Gui-ServiceGroup -Title 'Программы, APK и Shizuku (без root)' -Buttons @(
        (New-ServiceButton 'Каталог приложений (FOSS / Izzy / GCam / Global)' { Gui-CatalogDialog } -Accent -Hint 'Магазин v6: 64+ проверенных программ + живой поиск по F-Droid, IzzyOnDroid (~1 400 APK), GitHub Releases, GCam Hub, APKMirror и Global Pack (288 APK).'),
        (New-ServiceButton 'Нативный установщик APK (Fake Cross Profile Test RU) [ЭКСПЕРИМЕНТ]' { Gui-CatalogDialog -InitialTag 'installer' } -Hint 'В каталоге открывается Fake Cross Profile Test RU — форк с русским языком и исправленной тёмной темой. Та же тестовая подпись и имя пакета, что у оригинала, поэтому ставится поверх него. Переключает установку APK на нативный Android-установщик — без рекламы, сканирования и китайских проверок. Установить -> перезагрузить телефон. ВНИМАНИЕ: может необратимо изменить систему; на части прошивок ломает цвет полоски жестов (чёрная/белая) и вендорские настройки — удаление + ребут возвращают. Не входит в рекомендованные. Белое окно «App installed / App updated» — это системный экран ColorOS, а не приложение; APK ставьте через кнопку установки тулкита.'),
        (New-ServiceButton 'Shizuku: скачать и запустить по ADB  [До ребута]' { Gui-ShizukuDialog } -Accent -Hint 'Скачивает актуальный Shizuku с GitHub, ставит на телефон и запускает ADB-демон без root для Canta и системных утилит. ДЕЙСТВУЕТ ДО ПЕРЕЗАГРУЗКИ телефона — после ребута нажмите запуск снова.'),
        (New-ServiceButton 'Morphe Desktop (патчер APK на ПК, Java 21+)' { Gui-Run 'Morphe Desktop' { Invoke-AppsCli -Ids @('morphe_desktop') } } -Hint 'Скачивает morphe-desktop-all.jar с GitHub. Если Java 21+ отсутствует, предлагает автоустановку Eclipse Temurin JRE 21 (.msi) или открывает сайт загрузки.'),
        (New-ServiceButton 'Установить .apk / .apks / .apkm / .xapk (Анализ -> Установка)' { Gui-ApkAnalyzerDialog } -Hint 'Выбирает .apk / .apks / .apkm / .xapk, проверяет права/подпись/версию и устанавливает с автообходом Streamed Install. Даже при предупреждениях установку не блокирует. Ставит через pm/adb install — системное окно «App installed / App updated» не показывается.'),
        (New-ServiceButton 'Установить APK/бандлы из папки apks\' { Gui-Run 'Установка APK' { Install-Apks } } -Hint 'Пакетно устанавливает все .apk / .apks / .apkm / .xapk файлы из папки apks\ внутри тулкита.'),
        (New-ServiceButton 'Неиспользуемые приложения (Last Used)' { Gui-UnusedAppsDialog } -Hint 'Читает статистику запусков (dumpsys usagestats) и сортирует «Никогда не открывалось» и самые старые программы сверху для безопасного удаления/отключения с бэкапом APK.')
    )

    $gFirmwares = Gui-ServiceGroup -Title 'Прошивки, разблокировка и Root' -Buttons @(
        (New-ServiceButton 'Проверить прошивки и кастомные ROM (Unlock -> ROM)' { Gui-RomGuideDialog } -Accent -Hint 'Показывает найденные кастомные прошивки (LineageOS, crDroid, GitHub ROMs), статус загрузчика/ARB и пошаговый маршрут: Этап 1 Unlock -> Этап 2 Прошивка.'),
        (New-ServiceButton 'Разблокировка загрузчика, ARB и гайды Root' { Gui-UnlockPrepDialog } -Hint 'Проверяет реальные флаги загрузчика (flash.locked, oem_unlock, Knox 0x0/0x1), индекс ARB OnePlus (oparb.pages.dev), службы Deep Testing и поиск на XDA по модели.'),
        (New-ServiceButton 'Получить Root / Temp-Root (гайды)' { Gui-RootGuideDialog } -Hint 'Открывает официальные гайды KernelSU, KernelSU Next, APatch, Magisk, Shizuku и поиск по вашей модели на XDA / 4PDA.'),
        (New-ServiceButton 'Промпт для ИИ (Unlock / Root / ROM)' { Invoke-GuiAiPromptCopy } -Hint 'В один клик собирает телеметрию подключённого телефона (модель, регион, ядро, флаги загрузчика, Knox, ARB) и копирует готовый промпт для ИИ.'),
        (New-ServiceButton 'История телефона и ROM watch (Показать / Скрыть)' { Gui-ToggleHistoryPane } -Hint 'Открывает или закрывает панель истории действий телефона и кастомных прошивок (ROM watch) под живым логом команд.')
    )

    $gOemFeatures = Gui-ServiceGroup -Title 'Оболочки, перенос и роли Android' -Buttons @(
        (New-ServiceButton 'С чего начать: мастер первого запуска' { Gui-SetupWizardDialog } -Hint '[Для новичков · без root] Пошаговый сценарий для телефона из коробки: подключение и точка восстановления -> очистка -> безопасная глобализация -> базовые приложения -> мессенджеры.'),
        (New-ServiceButton 'Перенос с телефона на телефон (APK / данные)' { Gui-TransferDialog } -Hint 'Метод 1 (без root): перенос сторонних APK, Split-APK и OBB с защитой от дублей. Метод 2 (с root su на обоих телефонах): перенос данных /data/data (также вынесен на вкладку Root).'),
        (New-ServiceButton 'HyperOS / MIUI / OriginOS: открыть экран автозапуска' { Gui-Run 'Автозапуск' { Invoke-Autostart } } -CapKey 'xiaomi' -Hint 'Для Xiaomi (HyperOS / MIUI) и vivo / iQOO (OriginOS / FuntouchOS): открывает экран «Автозапуск», чтобы мессенджеры и будильники не убивались в фоне. [Постоянно после включения на экране]'),
        (New-ServiceButton 'ColorOS: поиск по точкам и Breeno с кнопки' {
            Gui-Run 'Твики ColorOS' { Enable-Search; Disable-PowerAssistant; Gui-FillRestore }
        } -CapKey 'coloros_dots' -Hint '[Без root · с откатом] Только для ColorOS CN: возвращает поиск по точкам рабочего стола и отвязывает Breeno от кнопки питания. [Постоянно]'),
        (New-ServiceButton 'ColorOS CN: Search рабочего стола -> Gemini / Google' { Gui-ColorGoogleDialog } -CapKey 'coloros_cn_search' -Hint '[Без root · до перезагрузки] Для ColorOS 16/17 CN (OnePlus / OPPO / realme CN): кнопка Search рабочего стола начинает открывать Gemini или Google вместо китайского поиска HeyTap (joeyandu/ColorGoogle).'),
        (New-ServiceButton 'Левая кнопка Плюс: Скрин / Google / Gemini' {
            $ans = Show-Msg "Запустить обработчик левой кнопки Плюс (OnePlus Plus Key)?`r`n`r`n• Короткое нажатие -> Скриншот`r`n• Двойное нажатие -> Google (ИИ)`r`n• Длинное удержание -> Gemini (com.google.android.apps.bard)`r`n`r`nПро Circle to Search на CN-прошивке:`r`n• Без постоянного root + LSPosed он не работает: в CN ColorOS 17 нет contextual_search.`r`n• MiCTS — только триггер, а не сам поиск; версия 2.6 требует Xposed.`r`n• Поэтому в этой версии удержание запускает Gemini. Гайд по Circle — отдельная кнопка.`r`n`r`nДа = Запустить (до перезагрузки), Нет = Остановить / вернуть." 'Plus Key' 'YesNoCancel' 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Plus Key' { Invoke-PlusKeyCli -Action 'start' } }
            elseif ($ans -eq 'No') { Gui-Run 'Plus Key' { Invoke-PlusKeyCli -Action 'stop' } }
        } -CapKey 'coloros_cn_search' -Hint '[Без root · до перезагрузки] Слушает левую кнопку Плюс (BTN_TRIGGER_HAPPY32) через ADB getevent с нулевой нагрузкой: 1x Скриншот, 2x Google, удержание -> Gemini. Circle на CN требует постоянного root + LSPosed. Проверка: «Plus Key: диагностика (Gemini / Google / экран)».'),
        (New-ServiceButton 'Plus Key: диагностика (Gemini / Google / экран)' {
            Gui-Run 'Диагностика Plus Key' { Invoke-PlusKeyCli -Action 'status' }
        } -CapKey 'coloros_cn_search' -Hint '[Проверка] Показывает, установлен ли Gemini, назначен ли Google ассистентом и включён ли доступ к экрану. Для Circle нужен постоянный root + LSPosed — без них удержание запускает Gemini.'),
        (New-ServiceButton 'Plus Key: что умеет Circle на CN (гайд)' {
            $g = "Circle to Search на китайской прошивке — как есть на самом деле:`r`n`r`n1) Системного Circle в CN ColorOS 17 нет: нет пакета contextual_search, google_assistant_supported=false.`r`n`r`n2) MiCTS — это ТРИГГЕР, а не сам поиск. Он просит Google открыть Circle.`r`n   • Нужен Google ассистентом по умолчанию`r`n   • Нужен «Доступ к данным экрана» для Google`r`n   • MiCTS нельзя замораживать (вайтлист батареи)`r`n`r`n3) MiCTS 2.4 и старше работают как обычное приложение через VIS (Android 9-16).`r`n   MiCTS 2.6 — уже Xposed-модуль: без LSPosed покажет «Нет доступа к сервису xposed».`r`n`r`n4) Если Google отключил Circle для модели, в logcat будет:`r`n   Omni invocation failed: not enabled`r`n   Лечится только LSPosed (Device spoof для Google) или флагом GMS-Flags 45631784.`r`n   На OnePlus 16 постоянного root нет — эти варианты недоступны.`r`n`r`n5) Что реально работает без root: Google по кнопке. Circle — как повезёт."
            Show-Msg $g 'Circle to Search: все варианты' 'OK' 'Information' | Out-Null
        } -CapKey 'coloros_cn_search' -Hint '[Гайд] Честный разбор: где Circle работает, где нет, что нужно включить и почему на Android 17 часто не срабатывает.'),
        (New-ServiceButton 'Plus Key: запуск без ПК (persist)' {
            Gui-Run 'Plus Key' { Invoke-PlusKeyCli -Action 'persist' }
        } -CapKey 'coloros_cn_search' -Hint '[Без root] Кладёт start.sh и README в /sdcard/PlusKey и готовит запуск без компьютера: после ребута rish -c "sh /sdcard/PlusKey/start.sh" (Shizuku) или MacroDroid по Device Boot.'),
        (New-ServiceButton 'Plus Key: метод MacroDroid (переживает ребут)' {
            Gui-Run 'Plus Key' { Invoke-PlusKeyCli -Action 'prep' -Mode 'macrodroid' }
        } -CapKey 'coloros_cn_search' -Hint '[MacroDroid · переживает перезагрузку] Проверяет MacroDroid и READ_LOGS (выдаёт через root, если Temp-Root активен) и кладёт пошаговую инструкцию в /sdcard/PlusKey/MacroDroid.txt. Демон после ребута не нужен.'),
        (New-ServiceButton 'Роли Google (Звонилка / SMS / Chrome) и Circle' {
            Gui-Run 'Google' { Invoke-GoogleRoles; Show-CircleInfo }
        } -Hint '[Без root · с откатом] Назначает приложения Google по умолчанию (cmd role), добавляет Google Поиск (googlequicksearchbox) в Doze whitelist для Circle to Search и даёт гайд Key Mapper + MiCTS. [Постоянно]'),
        (New-ServiceButton 'CN Пуш-буст (ColorOS / HyperOS / OriginOS)' { Gui-CnPushBoostDialog } -Hint '[Без root · для пушей] Снимает заморозку кеша и фон для GMS/мессенджеров (взамен CrossProfileTestApp), добавляет AOD-список для OriginOS и показывает чеклист. [Постоянно, проверить после OTA]'),
        (New-ServiceButton 'vivo OriginOS: быстрые экраны настроек' { Gui-VivoQuickScreensDialog } -CapKey 'vivo_only' -Hint 'Быстрый переход на экраны vivo OriginOS: Автозапуск, Режим ожидания во сне, NFC-оплата, Приложения по умолчанию, AOD и разрешение SetEdit. [Только vivo / iQOO]')
    )

    $gNetLocale = Gui-ServiceGroup -Title 'Сеть, часы и ввод с ПК' -Buttons @(
        (New-ServiceButton 'Часы и фитнес (Huawei / vivo / Xiaomi / Wear OS / Garmin)' { Gui-Run 'Часы' { Show-WearInfo } } -Hint 'Проверяет установленные приложения умных часов и даёт рекомендации по снятию ограничений фона и уведомлений, чтобы часы не отваливались. [Инфо]'),
        (New-ServiceButton 'Проверить локали приложений (Android 13+)' { Gui-Run 'Язык приложений' { Invoke-LocaleCli } } -Hint 'Показывает и позволяет задавать индивидуальный язык интерфейса для отдельных приложений (cmd locale, Android 13+ / SDK 33+). [Постоянно]'),
        (New-ServiceButton 'Показать сеть и AdGuard Private DNS' {
            $ans = Show-Msg 'Включить AdGuard Private DNS (dns.adguard-dns.com) для блокировки рекламы без root?', 'Private DNS', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Сеть' { Invoke-NetCli -Dns 'dns.adguard-dns.com' -NoScan -Apply; Gui-FillRestore } }
            else { Gui-Run 'Сеть' { Invoke-NetCli } }
        } -Hint 'Настраивает системный Private DNS на dns.adguard-dns.com (блокировка рекламы в приложениях и браузере без root и VPN) с точкой отката. [Постоянно, пока не измените в Настройках]'),
        (New-ServiceButton 'Подключить по Wi-Fi (ADB pair)  [До ребута]' { Gui-PairDialog } -Hint 'Сопряжение и подключение к ADB по Wi-Fi без кабеля (Android 11+). Сессия сбрасывается после перезагрузки телефона. [До перезагрузки]'),
        (New-ServiceButton 'Ввод текста с ПК и скриншот экрана' { Gui-RemoteInputDialog } -Hint 'Позволяет быстро печатать пароли, ссылки и команды с клавиатуры ПК прямо в активное поле на телефоне и делать PNG-скриншот экрана в папку отчётов. [Однократно]')
    )

        $gReport = Gui-ServiceGroup -Title 'Поддержка и диагностика' -Buttons @(
        (New-ServiceButton 'Что-то не так? Отчёт в один клик' { Gui-Run 'Отчёт в один клик' { Invoke-QuickShare } } -Accent -Hint 'Одна кнопка для новичка: собирает обезличенный Support ZIP, открывает готовый issue на GitHub с моделью и прошивкой и выделяет файл в проводнике. Если в data\support-upload.json задан URL — ещё и отправляет архив туда. Ничего не удаляет и не меняет на телефоне.'),
        (New-ServiceButton 'Собрать Support ZIP (для GitHub issue)' { Gui-Run 'Диагностика' { [void](New-SupportBundle) } } -Accent -Hint 'Собирает обезличенный ZIP-бандл (пропы прошивки, списки пакетов, журналы без личных данных) для добавления поддержки новой модели на GitHub.'),
        (New-ServiceButton 'Создать текстовый отчёт (report)' { Gui-Run 'Отчёт' { [void](New-Report) } } -Hint 'Формирует читаемый текстовый отчёт об устройстве и пакетах для вставки на 4PDA / XDA.'),
        (New-ServiceButton 'Быстрый бэкап DCIM / Фото на ПК (ADB)' { Gui-MediaBackupDialog } -Hint 'Копирует фото, видео и документы (DCIM, Pictures, Documents, Download) с телефона на ПК по кабелю, пропуская уже сохранённые совпадения («дозаливка»).'),
        (New-ServiceButton 'Аудит разрешений / Проверка после OTA' { Gui-Run 'Аудит и OTA' { Invoke-PermsCli; Invoke-PostOtaCli } } -Hint 'Показывает выданные опасные разрешения (камера, микрофон, геолокация, SMS) и проверяет, не восстановило ли обновление системы (OTA) ранее убранные пакеты.'),
        (New-ServiceButton 'Пресеты очистки и батареи (profiles)' { Gui-PresetDialog } -Hint 'Экспорт и импорт ваших списков удаления и настроек в JSON-файлы (profiles\*.json) для быстрого переноса или отката.'),
        (New-ServiceButton 'Проверить обновления тулкита (GitHub)' {
            Gui-Run 'Обновление' {
                $info = Invoke-UpdateCheckCli
                if ($info.HasUpdate) {
                    $ans = Show-Msg ((T 'Доступна новая версия: ') + $info.LatestVersion + "`r`n" + (T 'Открыть страницу релиза для скачивания?')), (T 'Обновление'), 'YesNo', 'Information'
                    if ($ans -eq 'Yes' -and $info.Url) { Start-Process -FilePath $info.Url }
                } else {
                    $null = Show-Msg ((T 'У вас уже установлена последняя версия: ') + $info.CurrentVersion), (T 'Обновление'), 'OK', 'Information'
                }
            }
        } -Hint 'Проверяет последний релиз Android-CN-To-Global-Toolkit на GitHub и сравнивает с текущей версией.'),
        (New-ServiceButton 'Открыть папку журнала / отчётов' { Start-Process -FilePath $script:ReportsDir } -Hint 'Открывает папку reports\ с текстовыми отчётами и скриншотами. Support ZIP сохраняется отдельно — на Рабочий стол.')
    )

    $serviceHost = New-AdaptiveGroupHost -Page $pageService -Groups @($gGlobalize, $gApk, $gFirmwares, $gOemFeatures, $gNetLocale, $gReport) -MinColWidth 290 -MaxCols 4
    $pageService.Controls.Add($serviceHost)

    # --- Вкладка Root (всё, что требует root (su), а также загрузчик / гайды) ---
    $pageRoot = Add-GuiTab -Title 'Root'
    $rootLay = New-Object System.Windows.Forms.TableLayoutPanel
    $rootLay.Dock = 'Fill'
    $rootLay.ColumnCount = 1
    $rootLay.RowCount = 3
    [void]$rootLay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$rootLay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$rootLay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $pageRoot.Controls.Add($rootLay)

    $rootBannerWrap = New-Object System.Windows.Forms.Panel
    $rootBannerWrap.Dock = 'Fill'
    $rootBannerWrap.AutoSize = $true
    $rootBannerWrap.Padding = New-Object Windows.Forms.Padding((S 10), (S 6), (S 10), (S 6))
    $rootBannerWrap.Margin = New-Object Windows.Forms.Padding(0, 0, 0, (S 6))
    $rootBannerWrap.BackColor = $theme.Panel
    Register-Themed -Control $rootBannerWrap -Role 'panel'
    $rootBanner = New-Object System.Windows.Forms.Label
    $rootBanner.Dock = 'Top'
    $rootBanner.AutoSize = $true
    $rootBanner.UseMnemonic = $false
    $rootBanner.ForeColor = $theme.TextDim
    $rootBannerWrap.Add_SizeChanged({
        try {
            $w = [Math]::Max(240, ($rootBannerWrap.ClientSize.Width - (S 20)))
            $rootBanner.MaximumSize = New-Object Drawing.Size($w, 0)
        } catch { }
    })
    Set-GuiText -Control $rootBanner -RuText 'Важно для новичков: 90% очистки, уведомлений и глобализации работают БЕЗ root (на соседних вкладках). Вверху — универсальные проверки под любой бренд (загрузчик, ARB, гайды Root / Temp-Root и ИИ-поиск под ваше ядро), а в правом столбце — инструменты для устройств с Root (su).'
    $rootBannerWrap.Controls.Add($rootBanner)
    $script:Gui.RootBanner = $rootBanner
    $rootLay.Controls.Add($rootBannerWrap, 0, 0)

    $rootQuickStrip = New-Object System.Windows.Forms.FlowLayoutPanel
    $rootQuickStrip.Dock = 'Fill'
    $rootQuickStrip.AutoSize = $true
    $rootQuickStrip.WrapContents = $true
    $rootQuickStrip.Padding = New-Object Windows.Forms.Padding(0, (S 2), 0, (S 6))
    $rootQuickStrip.BackColor = $theme.Back
    Register-Themed -Control $rootQuickStrip -Role 'back'
    foreach ($rq in @(
        @{ Text = 'Разблокировка + ARB'; W = 160; Acc = $true; Hint = '[Безопасно · ничего не меняет] Проверяет, заблокирован ли загрузчик, условия разблокировки для вашего бренда (без неё постоянный root не поставить) и индекс ARB у OnePlus.'; Click = { Gui-UnlockPrepDialog } },
        @{ Text = 'Гайды Root / Temp-Root'; W = 180; Acc = $true; Hint = '[Универсально · инфо + ссылки] Объясняет Shizuku (без root), Temp-Root (на совместимых ядрах без анлока и без аккаунта производителя) и постоянный Root + ссылки под ваше устройство.'; Click = { Gui-RootGuideDialog } },
        @{ Text = 'Прошивки: Unlock -> ROM'; W = 180; Acc = $false; Hint = '[Безопасно · только справка] Ищет кастомные прошивки под вашу модель и показывает 2-шаговый маршрут (Этап 1: Unlock -> Этап 2: Установка ROM).'; Click = { Gui-RomGuideDialog } },
        @{ Text = 'Локальное OTA + серая кнопка'; W = 195; Acc = $false; Hint = '[Инструкция] Пошагово: как установить официальный .zip прошивки через «Обновление ПО -> Установить на устройство» и оживить серую кнопку.'; Click = { Gui-LocalOtaGuideDialog } },
        @{ Text = 'ИИ-промпт: Unlock и ROM'; W = 185; Acc = $false; Hint = '[Безопасно] Копирует в буфер промпт строго про разблокировку загрузчика, ARB, EDL и переход на Global/Custom ROM (без смешивания с Temp-Root).'; Click = { Invoke-GuiAiPromptCopy } },
        @{ Text = 'ИИ-промпт: Root / Temp-Root'; W = 200; Acc = $true; Hint = '[Безопасно] Копирует отдельный промпт с точной версией вашего ядра и патча — ИИ найдёт актуальный Temp-Root (типа Shark-en) или метод root под вашу сборку.'; Click = { Invoke-GuiAiRootPromptCopy } }
    )) {
        $rqb = New-Object System.Windows.Forms.Button
        $rqb.Text = $rq.Text
        $rqb.UseMnemonic = $false; $rqb.UseCompatibleTextRendering = $true
        $rqb.Width = (S $rq.W); $rqb.Height = (S 30)
        $rqb.Margin = New-Object Windows.Forms.Padding(0, 0, (S 6), (S 4))
        $rqb.FlatStyle = 'Flat'; $rqb.Cursor = [Windows.Forms.Cursors]::Hand
        $rqb.Add_Click($rq.Click)
        if ($rq.Hint) { Set-UiTooltip -Control $rqb -Text $rq.Hint }
        $rootQuickStrip.Controls.Add($rqb)
        $script:Gui.Buttons.Add($rqb)
        Register-Themed -Control $rqb -Role $(if ($rq.Acc) { 'accent' } else { 'button' })
    }
    $rootLay.Controls.Add($rootQuickStrip, 0, 1)

    # Важно: блок Разблокировки и Гайдов ставим ПЕРВЫМ, чтобы на любом экране/DPI он был виден сразу без прокрутки вправо.
    $gRootPrep = Gui-ServiceGroup -Title 'Загрузчик, ARB, получение Root и прошивка' -Buttons @(
        (New-ServiceButton 'Подготовка к разблокировке + ARB (все бренды)' { Gui-UnlockPrepDialog } -Accent -Hint '[Без root · проверка] Проверяет состояние загрузчика, индекс ARB для OnePlus (oparb.pages.dev), Knox для Samsung, правила Xiaomi/vivo/Honor/Pixel и 12 служб Deep Testing.'),
        (New-ServiceButton 'Прошивки: Этап 1 Unlock -> Этап 2 Установка ROM' { Gui-RomGuideDialog } -Accent -Hint '[Без root · справка] Проверяет разблокировку загрузчика именно для вашей модели и даёт 2-шаговый маршрут: Unlock -> Установка кастомной прошивки.'),
        (New-ServiceButton 'Локальное обновление ColorOS (.zip) + фикс серой кнопки' { Gui-LocalOtaGuideDialog } -Hint '[Без root · пошаговая памятка] Инструкция установки скачанного .zip через «Обновление ПО -> Установить на устройство» и оживления неактивной (серой) кнопки через отключение сети + сброс данных Обновления ПО.'),
        (New-ServiceButton 'Получить Root / Temp-Root (гайды GitHub + XDA + Zygisk)' { Gui-RootGuideDialog } -Hint '[Ссылки + пояснения] Показывает совместимость ядра (GKI) и официальные гайды: Shizuku (без root), KernelSU/APatch/Magisk, ReZygisk и KriZygisk (ставить строго ОДИН!).'),
        (New-ServiceButton 'Проверить совместимость ядра (GKI) и Deep Testing' { Gui-Run 'Root и Deep Testing' { Show-RootInfo; Invoke-DeepTestingPrep } } -Hint '[Без root · только диагностика] Проверяет версию ядра GKI (android12–17), состояние bootloader и активность 12 служб OPPO/HeyTap для Deep Testing.'),
        (New-ServiceButton 'Вернуть 12 служб Deep Testing (OPPO / OnePlus)' { Gui-Run 'Deep Testing' { Invoke-DeepTestingPrep -Apply; Gui-FillRestore } } -Hint '[Без root · с откатом] Включает обратно отключённые службы OPPO/HeyTap (аккаунт, OTA, Deep Testing), чтобы подать заявку на разблокировку загрузчика. [Постоянно]'),
        (New-ServiceButton 'Найти кастомные прошивки сейчас (ROM Watch)' { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @(); Gui-UpdateJournal } } -Hint '[Без root · поиск онлайн] Проверяет GitHub, LineageOS Wiki и crDroid на наличие кастомных прошивок под модель и кодовое имя устройства.'),
        (New-ServiceButton 'Автопроверка ROM: Вкл / Список найденных' {
            $ans = Show-Msg 'Включить ежедневную фоновую проверку новых прошивок (Windows Планировщик в 12:00)? Нажмите «Нет», чтобы показать уже найденные записи.', 'ROM Watch', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @('-Register'); Gui-UpdateJournal } }
            else { Gui-Run 'ROM watch' { Invoke-RomWatch -Arguments @('-List') } }
        } -Hint 'Настраивает фоновое задание Планировщика Windows для уведомлений о новых кастомных ROM (единственная опциональная запись в систему) или показывает сохранённый список.')
    )

    $gRootMods = Gui-ServiceGroup -Title 'Root-модификации системы (требуется su)' -Buttons @(
        (New-ServiceButton 'Конструктор Root-патча (Magisk / KernelSU / APatch)' { Gui-RootPatchDialog } -Accent -CapKey 'root' -Hint 'Собирает и (при наличии su) прошивает ZIP-модуль: Global GMS Unlock, Wear OS фикс, Google Discover слева (REGION_NAME=IN), Global Doze, Extended Desktop Mode, VoLTE/VoWiFi. Нарушает Play Integrity. [Только Root · Постоянно]'),
        (New-ServiceButton 'Удалить Overlay / Google Discover bind-mount' { Gui-Run 'Удалить Overlay' { Invoke-RootOverlayRemove } } -CapKey 'root_coloros' -Hint 'Только ColorOS + Root (su): безопасно размонтирует системные bind-mount XML (/my_region, /my_product), не удаляя сам модуль. [Только Root · До перезагрузки, если модуль остался]'),
        (New-ServiceButton 'Qualcomm EFS: бэкап и разлок LTE/5G бэндов' { Gui-Run 'Qualcomm EFS' { [void](Invoke-QualcommEfsBandsCheck -BackupOnly) } } -CapKey 'root_qcom' -Hint 'Только чипсеты Qualcomm + Root (su): проверяет ограничения carrier policyman XML и делает резервную копию на ПК перед любыми правками модема. [Только Root]'),
        (New-ServiceButton 'Статус Root-патча и Soft Reboot (zygote)' {
            Gui-Run 'Root-патч' { Show-RootPatchStatus }
            $ans = Show-Msg 'Выполнить Soft Reboot (setprop ctl.restart zygote)? Требуется root (su). Нажмите Нет, чтобы просто посмотреть статус.', 'Soft Reboot', 'YesNo', 'Question'
            if ($ans -eq 'Yes') { Gui-Run 'Soft Reboot' { Invoke-SoftReboot -Mode 'soft' } }
        } -CapKey 'root' -Hint 'Проверяет активный модуль глобализации и при подтверждении перезапускает графическую оболочку Android (Soft Reboot без полной перезагрузки). [Только Root · Однократно]'),
        (New-ServiceButton 'Перенос с /data/data (Метод 2: Root на обоих тел.)' { Gui-TransferDialog } -CapKey 'root' -Hint 'Открывает мастер переноса для Метода 2 (полный перенос данных и кэша программ из /data/data). Требует root (su) и на старом, и на новом телефоне!'),
        (New-ServiceButton 'LSPosed-модули в Каталоге (нужен Zygisk + LSPosed)' { Gui-CatalogDialog } -Hint 'В Каталоге открывается группа LSPosed-модулей (ColorOSNotifyIcon, Sumi, MIUINativeNotifyIcon, C17 Statusbar, HyperIsland) — для их работы нужен Root + Zygisk + LSPosed.')
    )

    $rootHost = New-AdaptiveGroupHost -Page $pageRoot -Groups @($gRootPrep, $gRootMods) -MinColWidth 290 -MaxCols 2
    $rootLay.Controls.Add($rootHost, 0, 2)

    # --- Постоянный журнал справа (История / ROM watch сворачивается и закрывается) ---
    $rightPane = New-Object System.Windows.Forms.TableLayoutPanel
    $rightPane.Dock = 'Fill'
    $rightPane.Padding = New-Object Windows.Forms.Padding((S 6), 0, (S 6), 0)
    $rightPane.ColumnCount = 1
    $rightPane.RowCount = 5
    [void]$rightPane.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 36))))
    [void]$rightPane.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 20))))
    [void]$rightPane.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$rightPane.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, 0)))
    [void]$rightPane.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 0)))
    $mainSplit.Panel2.Controls.Add($rightPane)
    Register-Themed -Control $rightPane -Role 'back'
    $script:Gui.RightPane = $rightPane
    $script:Gui.HistoryOpen = $false

    function Gui-ToggleHistoryPane {
        param([Nullable[bool]]$Show = $null)
        if (-not $script:Gui -or -not $script:Gui.RightPane) { return }
        $open = if ($null -ne $Show) { [bool]$Show } else { -not [bool]$script:Gui.HistoryOpen }
        $script:Gui.HistoryOpen = $open
        $rp = $script:Gui.RightPane
        if ($open) {
            $rp.RowStyles[2].Height = 62
            $rp.RowStyles[3].Height = (S 24)
            $rp.RowStyles[4].Height = 38
            if ($script:Gui.HistHeaderBar) { $script:Gui.HistHeaderBar.Visible = $true }
            if ($script:Gui.JournalWrap) { $script:Gui.JournalWrap.Visible = $true }
            Gui-UpdateJournal
        } else {
            $rp.RowStyles[2].Height = 100
            $rp.RowStyles[3].Height = 0
            $rp.RowStyles[4].Height = 0
            if ($script:Gui.HistHeaderBar) { $script:Gui.HistHeaderBar.Visible = $false }
            if ($script:Gui.JournalWrap) { $script:Gui.JournalWrap.Visible = $false }
        }
        if ($script:Gui.HistoryBtn) {
            Set-GuiText -Control $script:Gui.HistoryBtn -RuText $(if ($open) { 'Скрыть' } else { 'История' })
        }
    }

    $barRight = New-Object System.Windows.Forms.TableLayoutPanel
    $barRight.Dock = 'Fill'
    $barRight.ColumnCount = 2
    $barRight.RowCount = 1
    [void]$barRight.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$barRight.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::AutoSize)))
    $rightPane.Controls.Add($barRight, 0, 0)
    Register-Themed -Control $barRight -Role 'back'

    $rightLeft = New-Object System.Windows.Forms.FlowLayoutPanel
    $rightLeft.Dock = 'Fill'
    $rightLeft.WrapContents = $false
    $barRight.Controls.Add($rightLeft, 0, 0)

    $lblJournalTitle = New-Object System.Windows.Forms.Label
    $lblJournalTitle.Text = 'Живой журнал'
    $lblJournalTitle.AutoSize = $true
    $lblJournalTitle.Font = (New-UiFont -Size 9 -Style Bold)
    $lblJournalTitle.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 4), 0)
    $rightLeft.Controls.Add($lblJournalTitle)
    Register-Themed -Control $lblJournalTitle -Role 'label'

    $logStatusBadge = New-Object System.Windows.Forms.Label
    $logStatusBadge.Text = 'Ожидание'
    $logStatusBadge.UseMnemonic = $false
    $logStatusBadge.AutoSize = $false
    $logStatusBadge.AutoEllipsis = $true
    $logStatusBadge.Size = New-Object Drawing.Size((S 132), (S 22))
    $logStatusBadge.TextAlign = 'MiddleCenter'
    $logStatusBadge.Font = (New-UiFont -Size 7.5 -Style Bold)
    $logStatusBadge.Margin = New-Object Windows.Forms.Padding(0, (S 6), 0, 0)
    $logStatusBadge.ForeColor = [Drawing.Color]::White
    $logStatusBadge.BackColor = $theme.Muted
    $rightLeft.Controls.Add($logStatusBadge)
    $script:Gui.LogStatusBadge = $logStatusBadge
    Register-Themed -Control $logStatusBadge -Role 'badge'

    $rightBtns = New-Object System.Windows.Forms.FlowLayoutPanel
    $rightBtns.AutoSize = $true
    $rightBtns.Dock = 'Fill'
    $rightBtns.WrapContents = $false
    $rightBtns.FlowDirection = 'RightToLeft'
    $barRight.Controls.Add($rightBtns, 1, 0)

    $btnLogs = New-Object System.Windows.Forms.Button
    $btnLogs.Text = 'Папка'
    $btnLogs.Width = (S 56)
    $btnLogs.Height = (S 24)
    $btnLogs.Margin = New-Object Windows.Forms.Padding((S 2), (S 5), 0, 0)
    $btnLogs.FlatStyle = 'Flat'
    $btnLogs.Add_Click({ Start-Process -FilePath $script:LogsDir })
    $rightBtns.Controls.Add($btnLogs)
    $script:Gui.Buttons.Add($btnLogs)
    Register-Themed -Control $btnLogs -Role 'button'

    $btnJournal = New-Object System.Windows.Forms.Button
    $btnJournal.Text = 'История'
    $btnJournal.Width = (S 66)
    $btnJournal.Height = (S 24)
    $btnJournal.Margin = New-Object Windows.Forms.Padding((S 2), (S 5), 0, 0)
    $btnJournal.FlatStyle = 'Flat'
    $btnJournal.Add_Click({ Gui-ToggleHistoryPane })
    $rightBtns.Controls.Add($btnJournal)
    $script:Gui.Buttons.Add($btnJournal)
    $script:Gui.HistoryBtn = $btnJournal
    Register-Themed -Control $btnJournal -Role 'button'

    $btnClearLog = New-Object System.Windows.Forms.Button
    $btnClearLog.Text = 'Очистить'
    $btnClearLog.Width = (S 70)
    $btnClearLog.Height = (S 24)
    $btnClearLog.Margin = New-Object Windows.Forms.Padding(0, (S 5), 0, 0)
    $btnClearLog.FlatStyle = 'Flat'
    $btnClearLog.Add_Click({
        if ($script:Gui.LogEntries) { $script:Gui.LogEntries.Clear() }
        if ($script:Gui.LogBox) { $script:Gui.LogBox.Clear() }
        if ($script:Gui.LogStatusBadge) {
            Set-GuiText -Control $script:Gui.LogStatusBadge -RuText 'Ожидание'
            $script:Gui.LogStatusBadge.BackColor = $script:Gui.Theme.Muted
        }
    })
    $rightBtns.Controls.Add($btnClearLog)
    $script:Gui.Buttons.Add($btnClearLog)
    Register-Themed -Control $btnClearLog -Role 'button'

    $lblLive = New-Object System.Windows.Forms.Label
    $lblLive.Text = 'Вывод команд (живой поток):'
    $lblLive.AutoSize = $true
    $lblLive.Margin = New-Object Windows.Forms.Padding(0, (S 2), 0, 0)
    $rightPane.Controls.Add($lblLive, 0, 1)
    Register-Themed -Control $lblLive -Role 'dim'

    $logBox = New-Object System.Windows.Forms.RichTextBox
    $logBox.ReadOnly = $true
    $logBox.DetectUrls = $true
    $logBox.WordWrap = $true
    $logBox.BorderStyle = 'None'
    $logBox.ScrollBars = 'Vertical'
    $logBox.Font = (New-UiFont -Size 9 -Mono)
    $logBox.Add_LinkClicked({ param($s, $e) try { if ($e.LinkText) { Start-Process -FilePath $e.LinkText } } catch { } })
    $rightPane.Controls.Add((New-BorderWrap -Control $logBox -InnerPadding (S 4)), 0, 2)
    $script:Gui.LogBox = $logBox
    Register-Themed -Control $logBox -Role 'richbox'

    $histHeaderBar = New-Object System.Windows.Forms.TableLayoutPanel
    $histHeaderBar.Dock = 'Fill'
    $histHeaderBar.ColumnCount = 2
    $histHeaderBar.RowCount = 1
    [void]$histHeaderBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$histHeaderBar.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::AutoSize)))
    $histHeaderBar.Visible = $false
    $rightPane.Controls.Add($histHeaderBar, 0, 3)
    Register-Themed -Control $histHeaderBar -Role 'back'
    $script:Gui.HistHeaderBar = $histHeaderBar

    $lblHist = New-Object System.Windows.Forms.Label
    $lblHist.Text = 'История телефона и ROM watch:'
    $lblHist.Dock = 'Fill'
    $lblHist.TextAlign = 'MiddleLeft'
    $histHeaderBar.Controls.Add($lblHist, 0, 0)
    Register-Themed -Control $lblHist -Role 'dim'

    $btnCloseHist = New-Object System.Windows.Forms.Button
    $btnCloseHist.Text = '✕ Закрыть'
    $btnCloseHist.Width = (S 76)
    $btnCloseHist.Height = (S 20)
    $btnCloseHist.FlatStyle = 'Flat'
    $btnCloseHist.Margin = New-Object Windows.Forms.Padding(0, (S 2), 0, 0)
    $btnCloseHist.Add_Click({ Gui-ToggleHistoryPane -Show $false })
    $histHeaderBar.Controls.Add($btnCloseHist, 1, 0)
    $script:Gui.Buttons.Add($btnCloseHist)
    Register-Themed -Control $btnCloseHist -Role 'button'

    $journalBox = New-Object System.Windows.Forms.RichTextBox
    $journalBox.ReadOnly = $true
    $journalBox.DetectUrls = $true
    $journalBox.WordWrap = $true
    $journalBox.BorderStyle = 'None'
    $journalBox.ScrollBars = 'Vertical'
    $journalBox.Font = (New-UiFont -Size 8.5 -Mono)
    $journalBox.Add_LinkClicked({ param($s, $e) try { if ($e.LinkText) { Start-Process -FilePath $e.LinkText } } catch { } })
    $journalWrap = New-BorderWrap -Control $journalBox -InnerPadding (S 4)
    $journalWrap.Visible = $false
    $rightPane.Controls.Add($journalWrap, 0, 4)
    $script:Gui.JournalWrap = $journalWrap
    $script:Gui.JournalBox = $journalBox
    Register-Themed -Control $journalBox -Role 'richbox'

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

    $progressHost = New-Object System.Windows.Forms.Panel
    $progressHost.Dock = 'Fill'
    $progressHost.Margin = New-Object Windows.Forms.Padding(0, (S 12), (S 14), (S 12))
    $progressHost.BackColor = $theme.PanelAlt
    $bottom.Controls.Add($progressHost, 1, 0)
    $script:Gui.ProgressHost = $progressHost
    Register-Themed -Control $progressHost -Role 'progress'

    $progress = New-Object System.Windows.Forms.Panel
    $progress.Height = (S 4)
    $progress.Width = (S 70)
    $progress.Left = 0
    $progress.Top = (S 4)
    $progress.BackColor = $theme.Accent
    $progress.Visible = $false
    $progressHost.Controls.Add($progress)
    $script:Gui.Progress = $progress
    $script:Gui.ProgressPos = 0
    Register-Themed -Control $progress -Role 'progressBar'

    $form.Add_Shown({
        try {
            $ms = $script:Gui.MainSplit
            if ($ms -and $ms.Width -ge (S 900)) {
                $ms.Panel1MinSize = (S 520)
                $ms.Panel2MinSize = (S 280)
                $splitDist = [int]($ms.Width * 0.64)
                if ($env:OP16_GUI_TEST -and $env:OP16_GUI_SPLIT) {
                    $sp = [string]$env:OP16_GUI_SPLIT
                    if ($sp -match '^0?\.\d+$') { $splitDist = [int]($ms.Width * [double]$sp) }
                    elseif ($sp -match '^\d+$') { $splitDist = [int]$sp }
                    $splitDist = [Math]::Max($ms.Panel1MinSize, [Math]::Min(($ms.Width - $ms.Panel2MinSize - $ms.SplitterWidth), $splitDist))
                }
                $ms.SplitterDistance = $splitDist
            }
        } catch { }
        Gui-UpdateJournal
        Gui-FillOverview
        Gui-FillRestore
        Gui-Find
        if (-not $env:OP16_GUI_TEST) {
            try {
                $script:GuiUpdateTimer = New-Object System.Windows.Forms.Timer
                $script:GuiUpdateTimer.Interval = 1200
                $script:GuiUpdateTimer.Add_Tick({
                    $script:GuiUpdateTimer.Stop()
                    try {
                        $n = Get-UpdateNotice
                        if ($n -and $n.HasUpdate) {
                            Gui-Status ('Версия ' + $n.CurrentVersion + ' устарела: актуальная ' + $n.LatestVersion + ' — toolkit.cmd update -Download')
                        }
                    } catch { }
                })
                $script:GuiUpdateTimer.Start()
            } catch { }
        }
        if ($env:OP16_GUI_AUTORUN) { Gui-Scan }
        if ($env:OP16_GUI_TAB) {
            try { $script:Gui.Tabs.SelectedIndex = [int]$env:OP16_GUI_TAB } catch { }
        }
        Gui-RelayoutAdaptiveGrids -Force
        if ($null -ne $script:Gui.ScrollOverlays) {
            foreach ($ov in $script:Gui.ScrollOverlays) { try { $ov.Sync() } catch { } }
        }
        if ($script:GuiTestTimer) { $script:GuiTestTimer.Start() }
    })
    $form.Add_FormClosed({
        $script:GuiActive = $false
        if ($script:Gui.ProgressTimer) { try { $script:Gui.ProgressTimer.Stop() } catch { } }
        if ($script:GuiUpdateTimer) { try { $script:GuiUpdateTimer.Stop() } catch { } }
    })

    if ($env:OP16_GUI_TEST) {
        $script:GuiTestTimer = New-Object System.Windows.Forms.Timer
        $script:GuiTestTimer.Interval = 500
        if ($env:OP16_GUI_TEST_MS) { $script:GuiTestTimer.Interval = [int]$env:OP16_GUI_TEST_MS }
        $script:GuiTestTimer.Add_Tick({
            $script:GuiTestTimer.Stop()
            if ($env:OP16_GUI_SHOT) {
                try {
                    $f = $script:Gui.Form
                    $f.Refresh()
                    [Windows.Forms.Application]::DoEvents()
                    $bmp = New-Object Drawing.Bitmap($f.Width, $f.Height)
                    $usedPw = $false
                    if ('Op16Dwm' -as [type]) {
                        try {
                            $g = [Drawing.Graphics]::FromImage($bmp)
                            $hdc = $g.GetHdc()
                            $usedPw = [Op16Dwm]::PrintWindow($f.Handle, $hdc, 2)
                            $g.ReleaseHdc($hdc)
                            $g.Dispose()
                        } catch { $usedPw = $false }
                    }
                    if (-not $usedPw) {
                        $f.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $f.Width, $f.Height)))
                    }
                    $dir = Split-Path -Parent $env:OP16_GUI_SHOT
                    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
                    $bmp.Save($env:OP16_GUI_SHOT, [Drawing.Imaging.ImageFormat]::Png)
                    $bmp.Dispose()
                } catch { }
            }
            try { $script:Gui.Form.Close() } catch { }
        })
    }

    Register-ThemedTree $form
    Apply-Theme $theme
    Apply-Language
    Gui-RefreshPresetCombos

    [void][Windows.Forms.Application]::Run($form)
    $script:GuiActive = $false
    try { $form.Dispose() } catch { }
}

function Gui-CatalogDialog {
    param([int]$InitialCategory = 0, [string]$InitialTag = '')
    $th = $script:Gui.Theme
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = (T 'Каталог приложений (FOSS, Global и Root — с GitHub)')
    $dlg.StartPosition = 'CenterParent'
    $dlg.Size = New-Object Drawing.Size((S 980), (S 650))
    $dlg.MinimumSize = New-Object Drawing.Size((S 760), (S 480))
    $dlg.BackColor = $th.Back
    $dlg.ForeColor = $th.Text
    $dlg.Font = (New-UiFont -Size 9)
    try { Set-DarkTitleBar -Form $dlg -Dark ($th.Name -eq 'dark') } catch { }
    try { if ($script:Gui.Form.Icon) { $dlg.Icon = $script:Gui.Form.Icon } } catch { }

    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'
    $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1
    $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    $dlg.Controls.Add($lay)

    $top = New-Object System.Windows.Forms.FlowLayoutPanel
    $top.Dock = 'Fill'
    $top.AutoSize = $true
    $top.WrapContents = $true
    $top.Padding = New-Object Windows.Forms.Padding(0, 0, 0, (S 4))
    $lay.Controls.Add($top, 0, 0)

    $lblFind = New-Object System.Windows.Forms.Label
    $lblFind.Text = (T 'Поиск:')
    $lblFind.UseMnemonic = $false
    $lblFind.AutoSize = $true
    $lblFind.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 4), 0)
    $top.Controls.Add($lblFind)

    $txtSearch = New-Object System.Windows.Forms.TextBox
    $txtSearch.Width = (S 155)
    $txtSearch.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 6), 0)
    $txtSearch.BackColor = $th.Panel
    $txtSearch.ForeColor = $th.Text
    $txtSearch.BorderStyle = 'FixedSingle'
    $top.Controls.Add($txtSearch)

    $btnOnlineSearch = New-Object System.Windows.Forms.Button
    $btnOnlineSearch.Text = (T 'Найти в сети')
    $btnOnlineSearch.UseMnemonic = $false; $btnOnlineSearch.UseCompatibleTextRendering = $true
    $btnOnlineSearch.Width = (S 110); $btnOnlineSearch.Height = (S 26)
    $btnOnlineSearch.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 6), 0)
    $btnOnlineSearch.FlatStyle = 'Flat'; $btnOnlineSearch.BackColor = $th.Accent; $btnOnlineSearch.ForeColor = [Drawing.Color]::White; $btnOnlineSearch.FlatAppearance.BorderColor = $th.Accent
    $top.Controls.Add($btnOnlineSearch)

    $groups = @(Get-CatalogGroups)
    $cmbCat = New-Object System.Windows.Forms.ComboBox
    $cmbCat.DropDownStyle = 'DropDownList'
    $cmbCat.Width = (S 195)
    $cmbCat.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 8), 0)
    $cmbCat.FlatStyle = 'Flat'
    $cmbCat.BackColor = $th.Panel
    $cmbCat.ForeColor = $th.Text
    $lang = if (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) { Get-Lang } else { 'ru' }
    $groupIds = New-Object System.Collections.Generic.List[string]
    [void]$cmbCat.Items.Add((T 'Все папки (основные)')); $groupIds.Add('')
    foreach ($g in $groups) {
        $gTitle = if ($lang -eq 'en' -and $g.title_en) { [string]$g.title_en } else { [string]$g.title }
        [void]$cmbCat.Items.Add($gTitle); $groupIds.Add([string]$g.id)
    }
    $cmbCat.SelectedIndex = 0
    if ($InitialCategory -eq 1 -and ($groupIds.IndexOf('stores') -ge 0)) { $cmbCat.SelectedIndex = $groupIds.IndexOf('stores') }
    elseif ($InitialCategory -eq 2 -and ($groupIds.IndexOf('global') -ge 0)) { $cmbCat.SelectedIndex = $groupIds.IndexOf('global') }
    elseif ($InitialCategory -eq 3 -and ($groupIds.IndexOf('root') -ge 0)) { $cmbCat.SelectedIndex = $groupIds.IndexOf('root') }
    $top.Controls.Add($cmbCat)

    $chkDisableCn = New-Object System.Windows.Forms.CheckBox
    $chkDisableCn.Text = (T 'Откл. CN')
    $chkDisableCn.UseMnemonic = $false
    $chkDisableCn.AutoSize = $true
    $chkDisableCn.Checked = $false
    $chkDisableCn.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 6), 0)
    $top.Controls.Add($chkDisableCn)

    $btnLoadIcons = New-Object System.Windows.Forms.Button
    $btnLoadIcons.Text = (T 'Иконки')
    $btnLoadIcons.UseMnemonic = $false; $btnLoadIcons.UseCompatibleTextRendering = $true
    $btnLoadIcons.Width = (S 76); $btnLoadIcons.Height = (S 26)
    $btnLoadIcons.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 6), 0)
    $btnLoadIcons.FlatStyle = 'Flat'; $btnLoadIcons.BackColor = $th.Panel; $btnLoadIcons.ForeColor = $th.Text; $btnLoadIcons.FlatAppearance.BorderColor = $th.Border
    $top.Controls.Add($btnLoadIcons)

    $btnRefreshIdx = New-Object System.Windows.Forms.Button
    $btnRefreshIdx.Text = (T 'Global Pack (288)')
    $btnRefreshIdx.UseMnemonic = $false; $btnRefreshIdx.UseCompatibleTextRendering = $true
    $btnRefreshIdx.Width = (S 138); $btnRefreshIdx.Height = (S 26)
    $btnRefreshIdx.Margin = New-Object Windows.Forms.Padding(0, (S 4), 0, 0)
    $btnRefreshIdx.FlatStyle = 'Flat'; $btnRefreshIdx.BackColor = $th.Panel; $btnRefreshIdx.ForeColor = $th.Text; $btnRefreshIdx.FlatAppearance.BorderColor = $th.Border
    $top.Controls.Add($btnRefreshIdx)
    if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
        Set-UiTooltip -Control $chkDisableCn -Text 'Если включено: после установки Global/Google-программы (GBoard, Chrome и т.д.) отключает её китайский аналог (Sogou IME, HeyTap Browser).'
        Set-UiTooltip -Control $btnOnlineSearch -Text 'Параллельный поиск по F-Droid, индексу IzzyOnDroid (~1 400 APK) и GitHub Releases (сортировка по релевантности и звёздам).'
        Set-UiTooltip -Control $btnLoadIcons -Text 'Многопоточно догружает настоящие PNG-иконки приложений в локальный кэш data\icons.'
        Set-UiTooltip -Control $btnRefreshIdx -Text 'Скачивает полный индекс 288 системных Global APK (GMS, звонилка, сервисы ColorOS) от ColorOS-Globalizer.'
    }

    # Панель кликабельных #хештегов
    $tagBar = New-Object System.Windows.Forms.FlowLayoutPanel
    $tagBar.Dock = 'Fill'
    $tagBar.AutoSize = $true
    $tagBar.WrapContents = $true
    $tagBar.Padding = New-Object Windows.Forms.Padding(0, (S 2), 0, (S 4))
    $lay.Controls.Add($tagBar, 0, 1)

    $script:CatActiveTag = $InitialTag
    $script:CatOnlineItems = $null
    $script:CatStopIcons = $false
    $script:CatLoadingIcons = $false
    $tagDefs = @(
        @{ Key = ''; Label = '#все' },
        @{ Key = 'vpn'; Label = '#vpn' },
        @{ Key = 'store'; Label = '#магазины' },
        @{ Key = 'browser'; Label = '#браузер' },
        @{ Key = 'youtube'; Label = '#youtube' },
        @{ Key = 'music'; Label = '#музыка' },
        @{ Key = 'camera'; Label = '#камера' },
        @{ Key = 'files'; Label = '#файлы' },
        @{ Key = 'passwords'; Label = '#пароли' },
        @{ Key = 'keyboard'; Label = '#клавиатура' },
        @{ Key = 'shizuku'; Label = '#shizuku' },
        @{ Key = 'installer'; Label = '#установщик' },
        @{ Key = 'adblock'; Label = '#adblock' },
        @{ Key = 'global'; Label = '#global' },
        @{ Key = 'root'; Label = '#root' }
    )
    $tagButtons = New-Object System.Collections.Generic.List[object]

    $grid = New-Object System.Windows.Forms.DataGridView
    $grid.Dock = 'Fill'
    $grid.AllowUserToAddRows = $false
    $grid.AllowUserToDeleteRows = $false
    $grid.RowHeadersVisible = $false
    $grid.AutoSizeColumnsMode = 'Fill'
    $grid.SelectionMode = 'FullRowSelect'
    $grid.BorderStyle = 'None'
    $grid.RowTemplate.Height = (S 32)
    $grid.BackgroundColor = $th.Panel
    $grid.ForeColor = $th.Text
    $grid.GridColor = $th.GridLine
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersBorderStyle = 'Single'
    $grid.ColumnHeadersDefaultCellStyle.BackColor = $th.GridHeader
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = $th.GridHeaderText
    $grid.DefaultCellStyle.BackColor = $th.Panel
    $grid.DefaultCellStyle.ForeColor = $th.Text
    $grid.DefaultCellStyle.SelectionBackColor = $th.Selection
    $grid.DefaultCellStyle.SelectionForeColor = $th.SelectionText
    $grid.Add_HandleCreated({
        param($s, $e)
        $d = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
        Set-DarkControlTheme -Control $s -Dark $d -Mode 'Explorer'
    })
    $grid.Add_ControlAdded({
        param($s, $e)
        if ($e.Control -and $e.Control.GetType().Name -in @('VScrollBar', 'HScrollBar', 'ScrollBar')) {
            $d = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
            Set-DarkControlTheme -Control $e.Control -Dark $d -Mode 'Explorer'
        }
    })
    $grid.Add_CurrentCellDirtyStateChanged({ param($s, $e) if ($s.IsCurrentCellDirty) { $s.CommitEdit([Windows.Forms.DataGridViewDataErrorContexts]::Commit) } })

    $cPick = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
    $cPick.Name = 'Pick'; $cPick.HeaderText = ''; $cPick.FillWeight = 4; $cPick.DefaultCellStyle.BackColor = $th.Panel; $cPick.DefaultCellStyle.ForeColor = $th.Text
    [void]$grid.Columns.Add($cPick)

    $cIcon = New-Object System.Windows.Forms.DataGridViewImageColumn
    $cIcon.Name = 'Icon'; $cIcon.HeaderText = ''; $cIcon.FillWeight = 5; $cIcon.ImageLayout = 'Zoom'; $cIcon.ReadOnly = $true
    [void]$grid.Columns.Add($cIcon)

    foreach ($colDef in @(@('Title', 'Приложение', 26), @('Tags', 'Источник / Теги', 15), @('Cn', 'Заменяет CN / Пакет', 16), @('Note', 'Описание', 34))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $c.Name = $colDef[0]; $c.HeaderText = (T $colDef[1]); $c.FillWeight = $colDef[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }

    $wrapGrid = New-Object System.Windows.Forms.Panel
    $wrapGrid.Dock = 'Fill'
    $wrapGrid.Padding = New-Object Windows.Forms.Padding(1)
    $wrapGrid.BackColor = $th.Border
    $wrapGrid.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrapGrid, 0, 2)

    $script:CatCountLabel = $null
    $script:CatProgress = $null
    $fillCatalog = {
        $selIdx = $cmbCat.SelectedIndex
        $grpFilter = if ($selIdx -ge 0 -and $selIdx -lt $groupIds.Count) { $groupIds[$selIdx] } else { '' }
        $q = ($txtSearch.Text).Trim().ToLowerInvariant()
        $tKey = [string]$script:CatActiveTag
        $isOnline = ($null -ne $script:CatOnlineItems)
        $sourceList = if ($isOnline) { @($script:CatOnlineItems) } else { @(Get-AppCatalog) }

        $grid.SuspendLayout()
        try {
            $grid.Rows.Clear()
            foreach ($it in $sourceList) {
                $grp = [string]$it.group
                if (-not $isOnline) {
                    if (-not $grpFilter -and -not $q -and -not $tKey -and [string]$it.category -eq 'global_pack') { continue }
                    if ($grpFilter -and $grp -ne $grpFilter) { continue }
                    $tagsArr = @($it.tags | ForEach-Object { [string]$_ })
                    if ($tKey) {
                        $tagMatch = $false
                        foreach ($tg in $tagsArr) { if ($tg -eq $tKey -or $tg -like ('*' + $tKey + '*')) { $tagMatch = $true; break } }
                        if (-not $tagMatch -and $grp -ne $tKey -and [string]$it.category -ne $tKey) { continue }
                    }
                    $titleTxt = Get-CatalogText -Item $it -Field 'title'
                    $noteTxt = Get-CatalogText -Item $it -Field 'note'
                    $showTags = if ($lang -eq 'en') { @($tagsArr | Where-Object { $_ -notmatch '\p{IsCyrillic}' }) } else { $tagsArr }
                    $tagsLine = ($showTags | ForEach-Object { '#' + $_ }) -join ' '
                    if ($q) {
                        $hay = ($titleTxt + ' ' + [string]$it.package + ' ' + [string]$it.id + ' ' + $noteTxt + ' ' + $tagsLine).ToLowerInvariant()
                        if ($hay -notlike ('*' + $q + '*')) { continue }
                    }
                    $cnCol = [string]$it.cn_pkg
                } else {
                    $titleTxt = [string]$it.title
                    $noteTxt = [string]$it.note
                    $tagsLine = '[' + [string]$it.group + '] ' + (([string]$it.source_type) -replace '_api|_web|_release', '')
                    $cnCol = if ($it.package) { [string]$it.package } else { [string]$it.repo }
                }
                $bmp = Get-CatalogAppIcon -Item $it -Size 24
                $idx = $grid.Rows.Add($false, $bmp, $titleTxt, $tagsLine, $cnCol, $noteTxt)
                $grid.Rows[$idx].Tag = $it
            }
            if ($script:CatCountLabel) {
                if ($isOnline) {
                    $script:CatCountLabel.Text = (T 'Онлайн-поиск (F-Droid / IzzyOnDroid / GitHub): ') + $grid.Rows.Count
                } else {
                    $script:CatCountLabel.Text = (T 'Показано: ') + $grid.Rows.Count
                }
            }
        } finally {
            $grid.ResumeLayout()
        }
    }

    foreach ($td in $tagDefs) {
        $tb = New-Object System.Windows.Forms.Button
        $tb.Text = (T $td.Label)
        $tb.Tag = $td.Key
        $tb.AutoSize = $true
        $tb.MinimumSize = New-Object Drawing.Size((S 46), (S 24))
        $tb.Height = (S 24)
        $tb.Padding = New-Object Windows.Forms.Padding((S 6), 0, (S 6), 0)
        $tb.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 4), 0)
        $tb.FlatStyle = 'Flat'
        $tb.UseMnemonic = $false
        $tb.Font = (New-UiFont -Size 8)
        $tb.Add_Click({
            param($s, $e)
            $script:CatOnlineItems = $null
            $script:CatActiveTag = [string]$s.Tag
            foreach ($b in $tagButtons) {
                $act = ([string]$b.Tag -eq $script:CatActiveTag)
                $b.BackColor = if ($act) { $th.Accent } else { $th.Panel }
                $b.ForeColor = if ($act) { [Drawing.Color]::White } else { $th.Text }
            }
            & $fillCatalog
        })
        $actInit = ($td.Key -eq $script:CatActiveTag)
        $tb.BackColor = if ($actInit) { $th.Accent } else { $th.Panel }
        $tb.ForeColor = if ($actInit) { [Drawing.Color]::White } else { $th.Text }
        $tb.FlatAppearance.BorderColor = $th.Border
        [void]$tagButtons.Add($tb)
        $tagBar.Controls.Add($tb)
    }

    $cmbCat.Add_SelectedIndexChanged({ $script:CatOnlineItems = $null; & $fillCatalog })
    $txtSearch.Add_TextChanged({ if ($null -ne $script:CatOnlineItems) { $script:CatOnlineItems = $null }; & $fillCatalog })

    $btnOnlineSearch.Add_Click({
        $q = ($txtSearch.Text).Trim()
        if (-not $q) {
            $null = Show-Msg (T 'Введите запрос в поле «Поиск:» (например: telegram, browser, vpn, sber, notes) и нажмите «Найти в сети».'), (T 'Онлайн-поиск'), 'OK', 'Information'
            return
        }
        $btnOnlineSearch.Enabled = $false
        if ($script:CatProgress) { $script:CatProgress.Style = 'Marquee'; $script:CatProgress.Visible = $true }
        if ($script:CatCountLabel) { $script:CatCountLabel.Text = (T 'Ищу в F-Droid, IzzyOnDroid и GitHub...') }
        [Windows.Forms.Application]::DoEvents()
        try {
            $script:CatOnlineItems = @(Search-OnlineAppStores -Query $q -Source 'all')
            if ($script:CatOnlineItems.Count -gt 0 -and (Get-Command -Name 'Invoke-CatalogIconsParallel' -ErrorAction SilentlyContinue)) {
                [void](Invoke-CatalogIconsParallel -Items $script:CatOnlineItems -MaxWorkers 8)
            }
            & $fillCatalog
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Онлайн-поиск'), 'OK', 'Warning'
        } finally {
            if ($script:CatProgress) { $script:CatProgress.Visible = $false; $script:CatProgress.Style = 'Continuous' }
            $btnOnlineSearch.Enabled = $true
        }
    })

    $btnLoadIcons.Add_Click({
        if ($script:CatLoadingIcons) {
            $script:CatStopIcons = $true
            return
        }
        $targets = @($grid.Rows | Where-Object { $_.Tag -and $_.Tag.icon_url })
        if ($targets.Count -eq 0) {
            $null = Show-Msg (T 'В текущем списке нет элементов с внешними URL иконок.'), (T 'Иконки'), 'OK', 'Information'
            return
        }
        $script:CatLoadingIcons = $true
        $script:CatStopIcons = $false
        $btnLoadIcons.Text = (T 'Стоп')
        if ($script:CatProgress) {
            $script:CatProgress.Style = 'Continuous'
            $script:CatProgress.Minimum = 0
            $script:CatProgress.Maximum = $targets.Count
            $script:CatProgress.Value = 0
            $script:CatProgress.Visible = $true
        }
        try {
            $done = 0
            $chunkSize = 10
            for ($off = 0; $off -lt $targets.Count; $off += $chunkSize) {
                if ($script:CatStopIcons -or $dlg.IsDisposed) { break }
                $end = [Math]::Min($targets.Count - 1, $off + $chunkSize - 1)
                $slice = @($targets[$off..$end])
                $sliceItems = @($slice | ForEach-Object { $_.Tag })
                if (Get-Command -Name 'Invoke-CatalogIconsParallel' -ErrorAction SilentlyContinue) {
                    [void](Invoke-CatalogIconsParallel -Items $sliceItems -MaxWorkers 6)
                }
                foreach ($r in $slice) {
                    if ($dlg.IsDisposed) { break }
                    try {
                        $bmp = Get-CatalogAppIcon -Item $r.Tag -AllowDownload:($true) -Size 24
                        if ($bmp -and -not $dlg.IsDisposed) { $r.Cells['Icon'].Value = $bmp }
                    } catch { }
                    $done++
                }
                if ($script:CatProgress -and -not $dlg.IsDisposed) { $script:CatProgress.Value = [Math]::Min($done, $targets.Count) }
                if ($script:CatCountLabel -and -not $dlg.IsDisposed) { $script:CatCountLabel.Text = (T 'Загрузка иконок: ') + $done + ' / ' + $targets.Count }
                [Windows.Forms.Application]::DoEvents()
            }
            if ($script:CatCountLabel -and -not $dlg.IsDisposed) {
                $script:CatCountLabel.Text = (T 'Иконки обновлены: ') + $done + ' / ' + $targets.Count
            }
        } finally {
            $script:CatLoadingIcons = $false
            if (-not $dlg.IsDisposed) {
                $btnLoadIcons.Text = (T 'Иконки')
                if ($script:CatProgress) { $script:CatProgress.Visible = $false }
            }
        }
    })

    $btnRefreshIdx.Add_Click({
        try {
            Update-GlobalPackIndex
            $script:CatOnlineItems = $null
            $groupsNew = @(Get-CatalogGroups)
            $cmbCat.Items.Clear(); $groupIds.Clear()
            [void]$cmbCat.Items.Add((T 'Все папки (основные)')); $groupIds.Add('')
            foreach ($g in $groupsNew) {
                $gTitle = if ($lang -eq 'en' -and $g.title_en) { [string]$g.title_en } else { [string]$g.title }
                [void]$cmbCat.Items.Add($gTitle); $groupIds.Add([string]$g.id)
            }
            $gpIdx = $groupIds.IndexOf('global_pack')
            if ($gpIdx -ge 0) { $cmbCat.SelectedIndex = $gpIdx } else { $cmbCat.SelectedIndex = 0 }
            & $fillCatalog
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Каталог'), 'OK', 'Warning'
        }
    })

    $bot = New-Object System.Windows.Forms.TableLayoutPanel
    $bot.Dock = 'Fill'; $bot.ColumnCount = 3; $bot.RowCount = 1; $bot.Padding = New-Object Windows.Forms.Padding(0, (S 4), 0, 0)
    [void]$bot.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 175))))
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 385))))
    $lay.Controls.Add($bot, 0, 3)

    $lblStat = New-Object System.Windows.Forms.Label
    $lblStat.Dock = 'Fill'; $lblStat.UseMnemonic = $false; $lblStat.TextAlign = 'MiddleLeft'; $lblStat.ForeColor = $th.Muted
    $script:CatCountLabel = $lblStat
    $bot.Controls.Add($lblStat, 0, 0)

    $prgIcons = New-Object System.Windows.Forms.ProgressBar
    $prgIcons.Width = (S 165); $prgIcons.Height = (S 14)
    $prgIcons.Margin = New-Object Windows.Forms.Padding(0, (S 10), (S 8), 0)
    $prgIcons.Visible = $false
    $script:CatProgress = $prgIcons
    $bot.Controls.Add($prgIcons, 1, 0)

    $botBtns = New-Object System.Windows.Forms.FlowLayoutPanel
    $botBtns.Dock = 'Fill'; $botBtns.WrapContents = $false; $botBtns.FlowDirection = 'RightToLeft'
    $bot.Controls.Add($botBtns, 2, 0)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = (T 'Закрыть')
    $btnClose.UseMnemonic = $false; $btnClose.UseCompatibleTextRendering = $true
    $btnClose.Width = (S 100); $btnClose.Height = (S 28)
    $btnClose.Margin = New-Object Windows.Forms.Padding((S 6), (S 2), 0, 0)
    $btnClose.FlatStyle = 'Flat'; $btnClose.BackColor = $th.Panel; $btnClose.ForeColor = $th.Text; $btnClose.FlatAppearance.BorderColor = $th.Border
    $btnClose.DialogResult = 'Cancel'
    $botBtns.Controls.Add($btnClose)

    $btnInst = New-Object System.Windows.Forms.Button
    $btnInst.Text = (T 'Скачать и установить выбранное')
    $btnInst.UseMnemonic = $false; $btnInst.UseCompatibleTextRendering = $true
    $btnInst.Width = (S 265); $btnInst.Height = (S 28)
    $btnInst.Margin = New-Object Windows.Forms.Padding(0, (S 2), 0, 0)
    $btnInst.FlatStyle = 'Flat'; $btnInst.BackColor = $th.Accent; $btnInst.ForeColor = [Drawing.Color]::White; $btnInst.FlatAppearance.BorderColor = $th.Accent
    $btnInst.DialogResult = 'OK'
    $botBtns.Controls.Add($btnInst)

    & $fillCatalog

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $picked = New-Object System.Collections.Generic.List[object]
        foreach ($r in $grid.Rows) {
            if ($r.Cells['Pick'].Value -eq $true -and $r.Tag) { $picked.Add($r.Tag) }
        }
        if ($picked.Count -gt 0) {
            $hasRootTool = @($picked | Where-Object { $_.category -eq 'root_tool' }).Count -gt 0
            if ($hasRootTool) {
                $warnAns = Show-Msg (T 'Выбраны root/LSPosed инструменты. На устройстве без root они не будут работать. Продолжить?'), (T 'Root-инструменты'), 'YesNo', 'Warning'
                if ($warnAns -ne 'Yes') { $dlg.Dispose(); return }
            }
            $disableCn = $chkDisableCn.Checked
            $webItems = @($picked | Where-Object { $_.source_type -eq 'web_guide' })
            $instItems = @($picked | Where-Object { $_.source_type -ne 'web_guide' })
            if ($webItems.Count -gt 0) {
                foreach ($wi in $webItems) {
                    if ($wi.url) {
                        try { Start-Process -FilePath ([string]$wi.url) } catch { }
                        Write-Ui ((T 'Открыт ресурс: ') + [string]$wi.title + ' -> ' + [string]$wi.url) 'info'
                    }
                }
            }
            if ($instItems.Count -gt 0) {
                $catMap = @{}
                foreach ($ci in (Get-AppCatalog)) { $catMap[[string]$ci.id] = $ci }
                $hasNonLocal = @($instItems | Where-Object { -not $catMap.ContainsKey([string]$_.id) }).Count -gt 0
                Gui-Run 'Установка из каталога' {
                    if ($hasNonLocal) {
                        Ensure-Device
                        foreach ($oi in $instItems) {
                            try {
                                $fPath = Get-CatalogFile -Item $oi
                                $instRes = Install-LocalApkFile -ApkPath $fPath -AllowAlreadyNewer
                                if ($instRes -eq 'AlreadyNewer') {
                                    Ok (([string]$oi.title) + ': на телефоне уже установлена более новая версия (оставлена без изменений)')
                                } else {
                                    Ok (([string]$oi.title) + ' установлен / обновлён')
                                }
                            } catch {
                                Bad (([string]$oi.title) + ' — ' + $_.Exception.Message)
                            }
                        }
                    } else {
                        $globals = @($instItems | Where-Object { $_.category -in @('global', 'global_pack') -or ($disableCn -and $_.cn_pkg) } | ForEach-Object { [string]$_.id })
                        $others = @($instItems | Where-Object { ([string]$_.id) -notin $globals } | ForEach-Object { [string]$_.id })
                        if ($others.Count -gt 0) { Invoke-AppsCli -Ids $others }
                        if ($globals.Count -gt 0) { Invoke-ReplaceCli -Ids $globals -DisableCn:$disableCn -Apply }
                    }
                    Gui-FillRestore
                    Gui-UpdateJournal
                }
            }
        }
    }
    $dlg.Dispose()
}

function Gui-RootGuideDialog {
    $th = $script:Gui.Theme
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = (T 'Получение Root / Temp-Root и Shizuku — гайды на GitHub')
    $dlg.StartPosition = 'CenterParent'
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false
    $dlg.ClientSize = New-Object Drawing.Size((S 680), (S 580))
    $dlg.BackColor = $th.Back; $dlg.ForeColor = $th.Text
    $dlg.Font = (New-UiFont -Size 9)
    try { Set-DarkTitleBar -Form $dlg -Dark ($th.Name -eq 'dark') } catch { }
    try { if ($script:Gui.Form.Icon) { $dlg.Icon = $script:Gui.Form.Icon } } catch { }

    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'
    $lay.Padding = New-Object Windows.Forms.Padding((S 14))
    $lay.ColumnCount = 1
    $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    $statusText = (T 'Устройство: не подключено (подключите телефон и нажмите «Найти» для проверки ядра и su).')
    $familyTag = ''
    if ($script:Serial) {
        $modelInfo = if ($script:DeviceModel) { $script:DeviceModel } else { $script:Serial }
        $suOut = ''
        $kernOut = ''
        $blOut = ''
        try { $suOut = (Invoke-Sh 'command -v su' -AllowFail | Out-String).Trim() } catch { }
        try { $kernOut = (Invoke-Sh 'uname -r' -AllowFail | Out-String).Trim() } catch { }
        try { $blOut = (Invoke-Sh 'getprop ro.boot.verifiedbootstate' -AllowFail | Out-String).Trim() } catch { }
        $suState = if ($suOut) { (T 'есть') + ' (' + $suOut + ')' } else { (T 'не обнаружен (сток)') }
        $gkiInfo = if (Get-Command -Name 'Get-GkiKernelInfo' -ErrorAction SilentlyContinue) {
            Get-GkiKernelInfo -Kernel $kernOut
        } else {
            [pscustomobject]@{ IsGki = $false; ShortLabel = '' }
        }
        $gki = if ($gkiInfo.IsGki) { $gkiInfo.ShortLabel } elseif ($kernOut) { (T 'классическое ядро / без GKI-тега') } else { '?' }
        $blState = if ($blOut -eq 'orange') { (T 'разблокирован') } elseif ($blOut -eq 'green') { (T 'заблокирован') } else { '?' }
        if ($script:DeviceProfile) { $familyTag = [string]$script:DeviceProfile.Family }
        $famTxt = if ($familyTag) { "[$familyTag] " } else { '' }
        $statusText = ($famTxt + (T 'Устройство: ') + $modelInfo + ' | ' + (T 'Ядро: ') + $(if ($kernOut) { $kernOut } else { '?' }) + ' [' + $gki + '] | ' + (T 'Загрузчик: ') + $blState + ' | su: ' + $suState)
    }

    $lblStat = New-Object System.Windows.Forms.Label
    $lblStat.Text = $statusText
    $lblStat.UseMnemonic = $false
    $lblStat.AutoSize = $true
    $lblStat.MaximumSize = New-Object Drawing.Size((S 605), 0)
    $lblStat.Font = (New-UiFont -Size 9 -Style Bold)
    $lblStat.ForeColor = $th.Accent
    $lblStat.Margin = New-Object Windows.Forms.Padding(0, 0, 0, (S 8))
    $lay.Controls.Add($lblStat, 0, 0)

    $intro = (T ("Простым языком — что и зачем (и какого Root достаточно под ваш телефон):`r`n" +
        "• Shizuku / Stellar (БЕЗ root): временные shell-права по ADB до перезагрузки (Stellar нужен для Shark-en).`r`n" +
        "• Temp-Root (БЕЗ анлока и БЕЗ аккаунта производителя, но только на уязвимых ядрах!): например связка Shark-en + Stellar + SukiSU Nova (ColorOS и часть GKI-ядер). Хватает, чтобы НАВСЕГДА после ребута отключить защищённые «state: default» CN-пакеты через su и ставить сессионный Root-патч.`r`n" +
        "• Постоянный Root (KernelSU / APatch / Magisk): требует разблокировки загрузчика (условия бренда — в «Разблокировка + ARB»); нужен для постоянных модулей, LSPosed и кастомных ROM.`r`n" +
        "• Zygisk (ReZygisk или KriZygisk): для LSPosed в KSU/APatch/Magisk. Ставьте СТРОГО ОДИН Zygisk!"))
    $lblIntro = New-Object System.Windows.Forms.Label
    $lblIntro.Text = $intro
    $lblIntro.UseMnemonic = $false
    $lblIntro.AutoSize = $true
    $lblIntro.MaximumSize = New-Object Drawing.Size((S 605), 0)
    $lblIntro.ForeColor = $th.TextDim
    $lblIntro.Margin = New-Object Windows.Forms.Padding(0, 0, 0, (S 10))
    $lay.Controls.Add($lblIntro, 0, 1)

    $linksFlow = New-Object System.Windows.Forms.FlowLayoutPanel
    $linksFlow.FlowDirection = 'TopDown'
    $linksFlow.WrapContents = $false
    $linksFlow.AutoScroll = $true
    $linksHost = New-DarkScrollHost -Control $linksFlow -Theme $th -BackRole 'back'
    $lay.Controls.Add($linksHost, 0, 2)
    if ($linksHost.Tag) {
        $ovRg = $linksHost.Tag
        $dlg.Add_Shown({ $ovRg.Sync() }.GetNewClosure())
    }

    $guides = New-Object System.Collections.Generic.List[object]
    $showSharkPack = (-not $script:DeviceProfile) -or ($script:DeviceProfile.IsColorOs -or $script:DeviceProfile.IsXiaomi -or $script:DeviceProfile.IsVivo -or $script:DeviceProfile.Family -in @('OnePlus', 'OPPO', 'realme', 'Xiaomi', 'vivo / iQOO', 'Honor'))
    if ($showSharkPack) {
        $guides.Add(@{ Label = 'Набор Temp-Root в Каталоге (3 APK: Stellar + SukiSU Nova + Shark-en · для совместимых GKI / CN-ядер)'; Action = 'temp_root_catalog' })
    }
    if ($script:DeviceProfile -and $script:DeviceProfile.Model -eq 'PYB110') {
        $guides.Add(@{ Label = 'OnePlus 16 / PYB110 Temp-Root / Jailbreak (Sulisong/OnePlus16-Jailbreak)'; Url = 'https://github.com/Sulisong/OnePlus16-Jailbreak' })
        $guides.Add(@{ Label = 'CVE-2026-98260 Temp-Root для PYB110 (AzirX1337)'; Url = 'https://github.com/AzirX1337/CVE-2026-98260-OnePlus16-PYB110-Jailbreak' })
        $guides.Add(@{ Label = 'OnePlus 16 Jailbreak — альтернативный гайд (xingranya)'; Url = 'https://github.com/xingranya/OnePlus16-Jailbreak' })
    }
    if ($script:DeviceProfile) {
        $qModel = (@($script:DeviceProfile.Family, $script:DeviceProfile.Model, $script:DeviceProfile.Device, 'bootloader unlock root') | Where-Object { $_ -and $_ -ne 'Другое' }) -join ' '
        $mLabel = if ($script:DeviceProfile.Model) { $script:DeviceProfile.Model } else { 'устройства' }
        $guides.Add(@{ Label = ("Поиск разблокировки и Root для $mLabel на XDA Forums"); Url = ('https://xdaforums.com/search/?q=' + [uri]::EscapeDataString($qModel)) })
        $guides.Add(@{ Label = ("Поиск гайда разблокировки $mLabel на 4PDA / Google"); Url = ('https://www.google.com/search?q=' + [uri]::EscapeDataString($qModel + ' 4pda')) })
    }
    $guides.Add(@{ Label = 'Матрица разблокировки загрузчика 2026 по всем брендам (AdaUnlocked)'; Url = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status' })
    foreach ($gBase in @(
        @{ Label = 'Shark-en — OneClick Temp-Root без unlock (OP12-16, OPPO, realme, vivo, Xiaomi)'; Url = 'https://github.com/kpgc10kai/Shark-en' },
        @{ Label = 'Stellar — форк Shizuku с автозапуском/правами для Shark-en (roro2239/Stellar)'; Url = 'https://github.com/roro2239/Stellar' },
        @{ Label = 'SukiSU Nova — менеджер root в ядре + встроенный NyaZygisk и SUSFS'; Url = 'https://github.com/SukiSU-Nova/SukiSU-Nova' },
        @{ Label = 'KernelSU — официальный root в ядре для GKI Android 12–17 (tiann/KernelSU)'; Url = 'https://github.com/tiann/KernelSU' },
        @{ Label = 'KernelSU-Next — расширенный форк KernelSU (KernelSU-Next)'; Url = 'https://github.com/KernelSU-Next/KernelSU-Next' },
        @{ Label = 'APatch — root в ядре/Android для любых boot.img (bmax121/APatch)'; Url = 'https://github.com/bmax121/APatch' },
        @{ Label = 'Magisk — классический root для всех Android (topjohnwu/Magisk)'; Url = 'https://github.com/topjohnwu/Magisk' },
        @{ Label = 'Shizuku — расширенные права по ADB без root (RikkaApps/Shizuku)'; Url = 'https://github.com/RikkaApps/Shizuku' },
        @{ Label = 'ReZygisk — рекомендуемый открытый Zygisk для KSU/APatch/Magisk (PerformanC)'; Url = 'https://github.com/PerformanC/ReZygisk' },
        @{ Label = 'KriZygisk — форк для OnePlus, Android 16/17, SUSFS и с RU WebUI (ставить ОДИН!)'; Url = 'https://github.com/krilikd-factory/KriZygisk' },
        @{ Label = 'LSPosed / Vector — модули для root, требует Zygisk (JingMatrix/LSPosed)'; Url = 'https://github.com/JingMatrix/LSPosed' }
    )) { $guides.Add($gBase) }
    if ($script:DeviceProfile) {
        if ($script:DeviceProfile.IsXiaomi -or $script:DeviceProfile.Family -eq 'Xiaomi') {
            $guides.Add(@{ Label = 'HyperOS / MIUI Bootloader Bypass & Unlock (MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass)'; Url = 'https://github.com/MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass' })
        }
        if ($script:DeviceProfile.IsColorOs -or ($script:DeviceProfile.Family -match 'OnePlus|OPPO|realme')) {
            $guides.Add(@{ Label = 'OTA Pulse — скачка OTA, проверка ARB и init_boot.img (RemuruSama/OTA-Pulse)'; Url = 'https://github.com/RemuruSama/OTA-Pulse' })
        }
        if ($script:DeviceProfile.Device) {
            $guides.Add(@{ Label = ("LineageOS Wiki — прошивки и Recovery для $($script:DeviceProfile.Device)"); Url = ('https://wiki.lineageos.org/devices/' + [uri]::EscapeDataString($script:DeviceProfile.Device) + '/') })
        }
    } else {
        $guides.Add(@{ Label = 'OnePlus 16 / PYB110 Temp-Root / Jailbreak (Sulisong/OnePlus16-Jailbreak)'; Url = 'https://github.com/Sulisong/OnePlus16-Jailbreak' })
        $guides.Add(@{ Label = 'OTA Pulse — скачка OTA, проверка ARB и init_boot.img (RemuruSama/OTA-Pulse)'; Url = 'https://github.com/RemuruSama/OTA-Pulse' })
        $guides.Add(@{ Label = 'HyperOS / MIUI Bootloader Bypass & Unlock (MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass)'; Url = 'https://github.com/MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass' })
    }
    foreach ($g in $guides) {
        $btnG = New-Object System.Windows.Forms.Button
        $isAct = ($g.ContainsKey('Action') -and $g.Action)
        $btnG.Text = ($(if ($isAct) { '»  ' } else { '↗  ' }) + (T $g.Label))
        $btnG.UseMnemonic = $false
        $btnG.UseCompatibleTextRendering = $true
        $btnG.Width = (S 618)
        $btnG.Padding = New-Object Windows.Forms.Padding((S 10), (S 5), (S 10), (S 5))
        $btnG.Font = (New-UiFont -Size 9)
        $btnG.TextAlign = 'MiddleLeft'
        $btnG.FlatStyle = 'Flat'
        $btnG.BackColor = if ($isAct) { $th.Accent } else { $th.Panel }
        $btnG.ForeColor = if ($isAct) { [Drawing.Color]::White } else { $th.Text }
        $btnG.FlatAppearance.BorderColor = if ($isAct) { $th.Accent } else { $th.Border }
        $btnG.Margin = New-Object Windows.Forms.Padding(0, 0, 0, (S 6))
        Resize-WrappedButton -Button $btnG -MinHeight 36
        if ($isAct) {
            $btnG.Add_Click({ Gui-CatalogDialog -InitialTag 'temp-root' })
        } else {
            $btnG.Tag = $g.Url
            $btnG.Add_Click({
                param($s, $e)
                try {
                    Start-Process -FilePath ([string]$s.Tag)
                    Write-Ui ('Открыт гайд GitHub: ' + [string]$s.Tag) 'info'
                } catch {
                    $null = Show-Msg $_.Exception.Message, 'GitHub', 'OK', 'Warning'
                }
            })
        }
        $linksFlow.Controls.Add($btnG)
    }

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel
    $bot.Dock = 'Fill'
    $bot.WrapContents = $false
    $lay.Controls.Add($bot, 0, 3)

    $btnShizuku = New-Object System.Windows.Forms.Button
    $btnShizuku.Text = (T 'Установить Shizuku (GitHub)')
    $btnShizuku.UseMnemonic = $false
    $btnShizuku.Width = (S 205); $btnShizuku.Height = (S 28)
    $btnShizuku.FlatStyle = 'Flat'; $btnShizuku.BackColor = $th.Accent; $btnShizuku.ForeColor = [Drawing.Color]::White; $btnShizuku.FlatAppearance.BorderColor = $th.Accent
    $btnShizuku.Add_Click({
        $dlg.DialogResult = 'Yes'
        $dlg.Tag = 'shizuku'
        $dlg.Close()
    })
    $bot.Controls.Add($btnShizuku)

    $btnCheck = New-Object System.Windows.Forms.Button
    $btnCheck.Text = (T 'Проверить ядро и совместимость')
    $btnCheck.UseMnemonic = $false
    $btnCheck.Width = (S 205); $btnCheck.Height = (S 28)
    $btnCheck.FlatStyle = 'Flat'; $btnCheck.BackColor = $th.Panel; $btnCheck.ForeColor = $th.Text; $btnCheck.FlatAppearance.BorderColor = $th.Border
    $btnCheck.Add_Click({
        $dlg.DialogResult = 'Retry'
        $dlg.Tag = 'check'
        $dlg.Close()
    })
    $bot.Controls.Add($btnCheck)

    $btnAiR = New-Object System.Windows.Forms.Button
    $btnAiR.Text = (T 'Промпт ИИ (Root)')
    $btnAiR.UseMnemonic = $false
    $btnAiR.Width = (S 135); $btnAiR.Height = (S 28)
    $btnAiR.FlatStyle = 'Flat'; $btnAiR.BackColor = $th.Panel; $btnAiR.ForeColor = $th.Text; $btnAiR.FlatAppearance.BorderColor = $th.Border
    $btnAiR.Add_Click({
        $dlg.DialogResult = 'Ignore'
        $dlg.Tag = 'airoot'
        $dlg.Close()
    })
    $bot.Controls.Add($btnAiR)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = (T 'Закрыть')
    $btnClose.UseMnemonic = $false
    $btnClose.Width = (S 90); $btnClose.Height = (S 28)
    $btnClose.FlatStyle = 'Flat'; $btnClose.BackColor = $th.Panel; $btnClose.ForeColor = $th.Text; $btnClose.FlatAppearance.BorderColor = $th.Border
    $btnClose.DialogResult = 'Cancel'
    $bot.Controls.Add($btnClose)

    $res = $dlg.ShowDialog($script:Gui.Form)
    $act = [string]$dlg.Tag
    $dlg.Dispose()
    if ($res -eq 'Yes' -and $act -eq 'shizuku') {
        Gui-Run 'Установка Shizuku' { Invoke-AppsCli -Ids @('shizuku'); Gui-UpdateJournal }
    } elseif ($res -eq 'Retry' -and $act -eq 'check') {
        Gui-Run 'Root' { Show-RootInfo }
    } elseif ($act -eq 'airoot') {
        Invoke-GuiAiRootPromptCopy
    }
}

function Gui-RootPatchDialog {
    $th = $script:Gui.Theme
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = (T 'Конструктор Root-патча (Magisk / KernelSU / APatch)')
    $dlg.StartPosition = 'CenterParent'
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false
    $dlg.ClientSize = New-Object Drawing.Size((S 560), (S 416))
    $dlg.BackColor = $th.Back; $dlg.ForeColor = $th.Text
    $dlg.Font = (New-UiFont -Size 9)
    try { Set-DarkTitleBar -Form $dlg -Dark ($th.Name -eq 'dark') } catch { }
    try { if ($script:Gui.Form.Icon) { $dlg.Icon = $script:Gui.Form.Icon } } catch { }

    $warn = New-Object System.Windows.Forms.Label
    $warn.Text = (T 'Требуется root (su). Лёгкий bind-mount патч без тяжёлых APK и сноса ваших программ: может нарушить Play Integrity.')
    $warn.Location = New-Object Drawing.Point((S 14), (S 12))
    $warn.Size = New-Object Drawing.Size((S 528), (S 36))
    $warn.ForeColor = $th.Warn
    $dlg.Controls.Add($warn)

    $opts = @(
        @{ Key = 'Gms'; Text = 'Global GMS Unlock (8 путей /my_bigball, /my_heytap, /my_product)'; Def = $true },
        @{ Key = 'WearOS'; Text = 'Фикс Global-часов (Wear OS / OnePlus Watch / Galaxy Watch)'; Def = $true },
        @{ Key = 'AntiHans'; Text = 'Анти-HANS и Doze-сеть ColorOS (уведомления и пуши)'; Def = $true },
        @{ Key = 'Discover'; Text = 'Google Discover слева (REGION_NAME=IN)'; Def = $true },
        @{ Key = 'GlobalDoze'; Text = 'Doze Whitelist для мессенджеров и часов'; Def = $true },
        @{ Key = 'ExpFeatures'; Text = 'Global-фичи: Google Lens, Автозаполнение, Assistant, Wi-Fi 7'; Def = $false },
        @{ Key = 'Desktop'; Text = 'Extended Desktop Mode (принудительный режим рабочего стола)'; Def = $false },
        @{ Key = 'Carrier'; Text = 'VoLTE / VoWiFi / IMS props'; Def = $false }
    )
    $checks = @{}
    $y = 56
    foreach ($o in $opts) {
        $cb = New-Object System.Windows.Forms.CheckBox
        $cb.Text = (T $o.Text)
        $cb.Checked = $o.Def
        $cb.AutoSize = $true
        $cb.Location = New-Object Drawing.Point((S 16), (S $y))
        $dlg.Controls.Add($cb)
        $checks[$o.Key] = $cb
        $y += 28
    }

    $btnBuild = New-Object System.Windows.Forms.Button
    $btnBuild.Text = (T 'Собрать ZIP'); $btnBuild.Width = (S 110); $btnBuild.Height = (S 28)
    $btnBuild.Location = New-Object Drawing.Point((S 16), (S 316))
    $btnBuild.FlatStyle = 'Flat'; $btnBuild.BackColor = $th.Panel; $btnBuild.ForeColor = $th.Text; $btnBuild.FlatAppearance.BorderColor = $th.Border
    $dlg.Controls.Add($btnBuild)

    $btnFlash = New-Object System.Windows.Forms.Button
    $btnFlash.Text = (T 'Прошить (su)'); $btnFlash.Width = (S 120); $btnFlash.Height = (S 28)
    $btnFlash.Location = New-Object Drawing.Point((S 136), (S 316))
    $btnFlash.FlatStyle = 'Flat'; $btnFlash.BackColor = $th.Accent; $btnFlash.ForeColor = [Drawing.Color]::White; $btnFlash.FlatAppearance.BorderColor = $th.Accent
    $dlg.Controls.Add($btnFlash)

    $btnRem = New-Object System.Windows.Forms.Button
    $btnRem.Text = (T 'Удалить патч'); $btnRem.Width = (S 110); $btnRem.Height = (S 28)
    $btnRem.Location = New-Object Drawing.Point((S 266), (S 316))
    $btnRem.FlatStyle = 'Flat'; $btnRem.BackColor = $th.Panel; $btnRem.ForeColor = $th.Text; $btnRem.FlatAppearance.BorderColor = $th.Border
    $dlg.Controls.Add($btnRem)

    $btnOv = New-Object System.Windows.Forms.Button
    $btnOv.Text = (T 'Удалить Overlay'); $btnOv.Width = (S 140); $btnOv.Height = (S 28)
    $btnOv.Location = New-Object Drawing.Point((S 16), (S 356))
    $btnOv.FlatStyle = 'Flat'; $btnOv.BackColor = $th.Panel; $btnOv.ForeColor = $th.Text; $btnOv.FlatAppearance.BorderColor = $th.Border
    $dlg.Controls.Add($btnOv)

    $btnEfs = New-Object System.Windows.Forms.Button
    $btnEfs.Text = (T 'Qualcomm EFS (бэкап LTE/5G)'); $btnEfs.Width = (S 220); $btnEfs.Height = (S 28)
    $btnEfs.Location = New-Object Drawing.Point((S 166), (S 356))
    $btnEfs.FlatStyle = 'Flat'; $btnEfs.BackColor = $th.Panel; $btnEfs.ForeColor = $th.Text; $btnEfs.FlatAppearance.BorderColor = $th.Border
    $dlg.Controls.Add($btnEfs)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = (T 'Закрыть'); $btnCancel.Width = (S 100); $btnCancel.Height = (S 28)
    $btnCancel.Location = New-Object Drawing.Point((S 398), (S 356))
    $btnCancel.FlatStyle = 'Flat'; $btnCancel.BackColor = $th.Panel; $btnCancel.ForeColor = $th.Text; $btnCancel.FlatAppearance.BorderColor = $th.Border
    $btnCancel.DialogResult = 'Cancel'
    $dlg.Controls.Add($btnCancel)

    $script:RootDlgAction = ''
    $btnBuild.Add_Click({ $script:RootDlgAction = 'build'; $dlg.DialogResult = 'OK'; $dlg.Close() })
    $btnFlash.Add_Click({ $script:RootDlgAction = 'flash'; $dlg.DialogResult = 'OK'; $dlg.Close() })
    $btnRem.Add_Click({ $script:RootDlgAction = 'remove'; $dlg.DialogResult = 'OK'; $dlg.Close() })
    $btnOv.Add_Click({ $script:RootDlgAction = 'overlay'; $dlg.DialogResult = 'OK'; $dlg.Close() })
    $btnEfs.Add_Click({ $script:RootDlgAction = 'efs'; $dlg.DialogResult = 'OK'; $dlg.Close() })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $act = $script:RootDlgAction
        $pGms = $checks['Gms'].Checked; $pWear = $checks['WearOS'].Checked
        $pHans = $checks['AntiHans'].Checked; $pDisc = $checks['Discover'].Checked
        $pDoze = $checks['GlobalDoze'].Checked; $pExp = $checks['ExpFeatures'].Checked
        $pDesk = $checks['Desktop'].Checked; $pCar = $checks['Carrier'].Checked
        Gui-Run 'Root-патч' {
            if ($act -eq 'remove') { Remove-RootPatch }
            elseif ($act -eq 'overlay') { Invoke-RootOverlayRemove }
            elseif ($act -eq 'efs') { [void](Invoke-QualcommEfsBandsCheck -BackupOnly) }
            elseif ($act -eq 'flash') { Invoke-RootPatchCli -Gms:$pGms -WearOS:$pWear -AntiHans:$pHans -Discover:$pDisc -GlobalDoze:$pDoze -ExpFeatures:$pExp -Desktop:$pDesk -Carrier:$pCar -Apply }
            else { Invoke-RootPatchCli -Gms:$pGms -WearOS:$pWear -AntiHans:$pHans -Discover:$pDisc -GlobalDoze:$pDoze -ExpFeatures:$pExp -Desktop:$pDesk -Carrier:$pCar }
        }
    }
    $dlg.Dispose()
}

function Gui-PairDialog {
    $th = $script:Gui.Theme
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = (T 'Беспроводной ADB (Wi-Fi)')
    $dlg.StartPosition = 'CenterParent'
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false
    $dlg.MinimizeBox = $false
    $dlg.ClientSize = New-Object Drawing.Size((S 380), (S 200))
    $dlg.BackColor = $th.Back
    $dlg.ForeColor = $th.Text
    $dlg.Font = (New-UiFont -Size 9)
    try { Set-DarkTitleBar -Form $dlg -Dark ($th.Name -eq 'dark') } catch { }
    try { if ($script:Gui.Form.Icon) { $dlg.Icon = $script:Gui.Form.Icon } } catch { }

    $lbl1 = New-Object System.Windows.Forms.Label
    $lbl1.Text = (T 'Адрес сопряжения / подключения (IP:PORT):')
    $lbl1.Location = New-Object Drawing.Point((S 14), (S 14))
    $lbl1.AutoSize = $true
    $dlg.Controls.Add($lbl1)

    $tbAddr = New-Object System.Windows.Forms.TextBox
    $tbAddr.Location = New-Object Drawing.Point((S 14), (S 36))
    $tbAddr.Width = (S 350)
    $tbAddr.BackColor = $th.Panel
    $tbAddr.ForeColor = $th.Text
    $tbAddr.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($tbAddr)

    $lbl2 = New-Object System.Windows.Forms.Label
    $lbl2.Text = (T 'Код сопряжения (оставьте пустым, если уже сопряжён):')
    $lbl2.Location = New-Object Drawing.Point((S 14), (S 68))
    $lbl2.AutoSize = $true
    $dlg.Controls.Add($lbl2)

    $tbCode = New-Object System.Windows.Forms.TextBox
    $tbCode.Location = New-Object Drawing.Point((S 14), (S 90))
    $tbCode.Width = (S 160)
    $tbCode.BackColor = $th.Panel
    $tbCode.ForeColor = $th.Text
    $tbCode.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($tbCode)

    $lbl3 = New-Object System.Windows.Forms.Label
    $lbl3.Text = (T 'Порт подключения (если отличается от порта пары):')
    $lbl3.Location = New-Object Drawing.Point((S 184), (S 68))
    $lbl3.AutoSize = $true
    $dlg.Controls.Add($lbl3)

    $tbConn = New-Object System.Windows.Forms.TextBox
    $tbConn.Location = New-Object Drawing.Point((S 184), (S 90))
    $tbConn.Width = (S 180)
    $tbConn.BackColor = $th.Panel
    $tbConn.ForeColor = $th.Text
    $tbConn.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($tbConn)

    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Text = (T 'Подключить')
    $btnOk.Width = (S 110)
    $btnOk.Height = (S 28)
    $btnOk.Location = New-Object Drawing.Point((S 144), (S 145))
    $btnOk.FlatStyle = 'Flat'
    $btnOk.BackColor = $th.Accent
    $btnOk.ForeColor = [Drawing.Color]::White
    $btnOk.FlatAppearance.BorderColor = $th.Accent
    $btnOk.DialogResult = 'OK'
    $dlg.Controls.Add($btnOk)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = (T 'Отмена')
    $btnCancel.Width = (S 100)
    $btnCancel.Height = (S 28)
    $btnCancel.Location = New-Object Drawing.Point((S 264), (S 145))
    $btnCancel.FlatStyle = 'Flat'
    $btnCancel.BackColor = $th.Panel
    $btnCancel.ForeColor = $th.Text
    $btnCancel.FlatAppearance.BorderColor = $th.Border
    $btnCancel.DialogResult = 'Cancel'
    $dlg.Controls.Add($btnCancel)

    $dlg.AcceptButton = $btnOk
    $dlg.CancelButton = $btnCancel
    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $addr = $tbAddr.Text.Trim()
        $code = $tbCode.Text.Trim()
        $conn = $tbConn.Text.Trim()
        Gui-Run 'Wi-Fi ADB' {
            if ($code) { Invoke-PairCli -Address $addr -Code $code -Connect $conn }
            else { Invoke-PairCli -Connect $(if ($conn) { $conn } else { $addr }) }
            Gui-Find
        }
    }
    $dlg.Dispose()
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
            if ($lbl) { Set-GuiText -Control $lbl -RuText 'Строк: 0' }
        }
        $devices = @(Get-Devices)
        $box = $script:Gui.DeviceBox
        $box.Items.Clear()
        $script:Gui.Devices = $devices
        foreach ($d in $devices) { [void]$box.Items.Add($d.Label) }
        if ($devices.Count -gt 0) {
            $box.SelectedIndex = 0
            if ($script:Gui.DeviceInfo) {
                Set-GuiText -Control $script:Gui.DeviceInfo -RuText 'Нажмите «Анализировать» — покажу модель и прошивку.'
            }
            if ($script:Gui.DeviceBadge) {
                Set-GuiText -Control $script:Gui.DeviceBadge -RuText 'Не проверено'
                $script:Gui.DeviceBadge.BackColor = $script:Gui.Theme.Muted
            }
            Write-Ui ('Найдено: ' + (($devices | ForEach-Object { $_.Label }) -join '; ')) 'ok'
        } else {
            $diag = Get-AdbDeviceDiagnostics
            if ($script:Gui.DeviceInfo) { Set-GuiText -Control $script:Gui.DeviceInfo -RuText $diag }
            Write-Ui $diag 'warn'
        }
        Gui-FillOverview
        Gui-RefreshCapabilityStates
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
        $script:Gui.IdleWhitelist = @()
        $script:Gui.BatteryState = $null
        $script:Gui.BgServices = $null
        try { $script:Gui.BatteryUsage = @(Get-BatteryUsage) } catch { }
        try {
            $script:Gui.BatteryState = Get-BatteryStateMap
            if ($script:Gui.BatteryState -and $script:Gui.BatteryState.IdleAll) {
                $script:Gui.IdleWhitelist = @($script:Gui.BatteryState.IdleAll.Keys)
            }
        } catch {
            try { $script:Gui.IdleWhitelist = @(Get-DeviceIdleWhitelist) } catch { }
        }
        Gui-RefreshPresetCombos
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
        $deniedOps = Get-NotificationDeniedAppOps
        $bundle = Get-NotificationStateBundle
        $ch = if ($bundle) { $bundle.Channels } else { $null }
        $banned = if ($bundle) { $bundle.Banned } else { @{} }
        foreach ($p in @($script:ScanRows.Keys)) {
            $row = $script:ScanRows[$p]
            $row.Grant = $perm[$p]
            $row.Cats = $(if ($ch -and $ch.ContainsKey($p)) { $ch[$p] } else { @{} })
            $st = 'unknown'
            if ($row.Grant -eq $false -or $deniedOps.ContainsKey($p) -or $banned.ContainsKey($p)) { $st = 'denied' }
            elseif ($row.Grant -eq $true) { $st = 'allowed' }
            elseif ($row.Launchable -and (($ch -and $ch.ContainsKey($p)) -or $bundle)) { $st = 'allowed' }
            if ($row.PSObject.Properties['NotifyState']) { $row.NotifyState = $st }
            else { $row | Add-Member -NotePropertyName NotifyState -NotePropertyValue $st -Force }
        }
        Gui-RefreshPresetCombos
        Gui-FillNotify
    }
}

function Gui-RefreshBattery {
    if (-not $script:ScanRows) { throw 'Сначала нажмите «Анализировать».' }
    Gui-Run 'Читаю расход батареи и фон…' {
        $script:Gui.BatteryUsage = @(Get-BatteryUsage)
        try {
            $script:Gui.BatteryState = Get-BatteryStateMap
            if ($script:Gui.BatteryState -and $script:Gui.BatteryState.IdleAll) {
                $script:Gui.IdleWhitelist = @($script:Gui.BatteryState.IdleAll.Keys)
            }
        } catch {
            $script:Gui.IdleWhitelist = @(Get-DeviceIdleWhitelist)
        }
        $script:Gui.BgServices = @(Get-RunningBgServices)
        Gui-RefreshPresetCombos
        Gui-FillBattery
    }
}

function Gui-ApplyCleanup {
    if (-not $script:ScanRows) {
        $null = Show-Msg 'Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information'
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
        if ($row.Cells['Action'].Tag -eq 'Restore') { $action = 'Restore' }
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
    if ($steps.Count -eq 0) { $null = Show-Msg 'Отметьте хотя бы одно приложение.', 'План пуст', 'OK', 'Information'; return }
    $text = 'Выполнить действий: ' + $steps.Count + '?' + "`r`n" + 'Телефон должен быть разблокирован.'
    $ans = Show-Msg $text, 'Подтверждение', 'YesNo', 'Question'
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Применяю план…' {
        Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$script:Gui.ChkFallback.Checked -Reason 'debloat'
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-RefreshPresetCombos
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-RestoreAll {
    $ans = Show-Msg 
        'Вернуть все приложения, которые программа убирала или отключала на этом телефоне?',
        'Откат', 'YesNo', 'Question'
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Возвращаю приложения…' {
        Invoke-Restore -All
        $script:ScanRows = Invoke-Scan -Quiet
        try { $script:Gui.BatteryState = Get-BatteryStateMap; if ($script:Gui.BatteryState.IdleAll) { $script:Gui.IdleWhitelist = @($script:Gui.BatteryState.IdleAll.Keys) } } catch { }
        Gui-RefreshPresetCombos
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}

function Gui-RestoreFactory {
    $ans = Show-Msg 
        'Вернуть все заводские приложения, которых сейчас нет в профиле?',
        'Откат', 'YesNo', 'Question'
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Возвращаю заводские приложения…' {
        Invoke-Restore -Factory
        $script:ScanRows = Invoke-Scan -Quiet
        Gui-RefreshPresetCombos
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
        $null = Show-Msg 'Выберите точку восстановления в списке.', 'Нет выбора', 'OK', 'Information'
        return
    }
    $id = [string]$grid.SelectedRows[0].Cells['Id'].Value
    $ans = Show-Msg 
        ('Откатить телефон к точке ' + $id + '?'),
        'Откат', 'YesNo', 'Question'
    if ($ans -ne 'Yes') { return }
    Gui-Run 'Откатываю к точке…' {
        Restore-ToPoint -Id $id
        $script:ScanRows = Invoke-Scan -Quiet
        try { $script:Gui.BatteryState = Get-BatteryStateMap; if ($script:Gui.BatteryState.IdleAll) { $script:Gui.IdleWhitelist = @($script:Gui.BatteryState.IdleAll.Keys) } } catch { }
        Gui-RefreshPresetCombos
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
        $null = Show-Msg 'Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information'
        return
    }
    $packages = @(Get-CheckedPackages -Grid $script:Gui.NotifyGrid)
    if ($packages.Count -eq 0) { $null = Show-Msg 'Отметьте приложения.', 'Нет выбора', 'OK', 'Information'; return }
    if ($Mute) {
        $critSet = @('com.android.vending', 'com.google.android.gms', 'com.coloros.alarmclock', 'com.android.deskclock', 'com.android.mms', 'com.android.dialer', 'com.oplus.sos', 'com.google.android.apps.messaging', 'com.whatsapp', 'org.telegram.messenger')
        $critHits = @($packages | Where-Object { $_ -in $critSet })
        if ($packages.Count -gt 10 -or $critHits.Count -gt 0) {
            $critNote = if ($critHits.Count -gt 0) { "`r`n" + (T 'Задеты важные приложения: ') + (($critHits | Select-Object -First 6) -join ', ') } else { '' }
            $warnMsg = (T 'ВНИМАНИЕ: вы выбрали «Выключить выбранные» сразу для ') + $packages.Count + (T ' приложений.') + $critNote + "`r`n`r`n" + (T 'Эти программы перестанут присылать уведомления. Если хотели настроить пуши, нажмите «Нет» и выберите «Включить выбранные». Точно выключить?')
            $ans = Show-Msg $warnMsg, 'Уведомления', 'YesNo', 'Warning'
        } else {
            $ans = Show-Msg ((T 'ВЫКЛЮЧИТЬ уведомления для ') + $packages.Count + (T ' приложений?')), 'Уведомления', 'YesNo', 'Question'
        }
    } elseif ($packages.Count -ge 20) {
        $ans = Show-Msg ((T 'Включить уведомления и звук сразу для ') + $packages.Count + (T ' приложений? На телефоне по очереди откроются их экраны настроек (1–2 мин). Для мессенджеров и банков быстрее выбрать готовый шаблон слева. Экран телефона должен быть разблокирован. Продолжить?')), 'Уведомления', 'YesNo', 'Question'
    } else {
        $ans = Show-Msg ((T 'Включить уведомления и звук для ') + $packages.Count + (T ' приложений? Экран телефона должен быть разблокирован. Продолжить?')), 'Уведомления', 'YesNo', 'Question'
    }
    if ($ans -ne 'Yes') { return }
    Gui-Run $(if ($Mute) { 'Выключаю уведомления…' } else { 'Включаю уведомления…' }) {
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'notify' -Packages $packages } catch { Write-Ui ('Точка восстановления не создана: ' + $_.Exception.Message) 'warn' }
        $bundle = Get-NotificationStateBundle
        $permMap = Get-NotificationPermissions
        $failed = 0
        try {
            foreach ($p in $packages) {
                try {
                    if ($Mute) { Mute-AppNotifications -Package $p -PermMap $permMap -NoHome }
                    else { Enable-AppNotifications -Package $p -Bundle $bundle -PermMap $permMap -NoHome }
                } catch {
                    $failed++
                    Write-Ui ($p + ' — ' + (Format-AdbError $_.Exception.Message)) 'bad'
                }
            }
        } finally {
            Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
            Start-Sleep -Milliseconds 200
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
    param([ValidateSet('unrestrict', 'restrict', 'stop', 'disable')][string]$Mode = 'unrestrict')
    if (-not $script:ScanRows) {
        $null = Show-Msg 'Сначала нажмите «Анализировать».', 'Нет данных', 'OK', 'Information'
        return
    }
    $packages = @(Get-CheckedPackages -Grid $script:Gui.BatteryGrid)
    if ($packages.Count -eq 0) { $null = Show-Msg 'Отметьте приложения.', 'Нет выбора', 'OK', 'Information'; return }
    $sysChecked = 0
    if ($script:ScanRows) {
        foreach ($p in $packages) {
            $sr = $script:ScanRows[$p]
            if ($sr -and ($sr.System -or $sr.Core)) { $sysChecked++ }
        }
    }
    if ($Mode -in @('restrict', 'disable', 'unrestrict') -and ($packages.Count -ge 25 -or $sysChecked -ge 5)) {
        $guardMsg = (T 'Выбрано приложений: ') + $packages.Count + (T ' (системных/служебных: ') + $sysChecked + (T '). Системным службам Android не даёт менять фон или отключать их без root — это вызовет много пропусков/ошибок.') + "`r`n`r`n" + (T 'Для экономии заряда или отключения лучше выбрать фильтр «С расходом» или готовый шаблон слева. Всё равно продолжить?')
        $ansGuard = Show-Msg $guardMsg, 'Батарея', 'YesNo', 'Warning'
        if ($ansGuard -ne 'Yes') { return }
    }

    $prompt = switch ($Mode) {
        'unrestrict' { 'Разрешить работу в фоне без ограничений для ' + $packages.Count + ' приложений?' }
        'restrict'   { 'Ограничить фоновую активность (standby bucket + appops ignore) для ' + $packages.Count + ' приложений?' }
        'stop'       { 'Принудительно остановить процессы (force-stop) для ' + $packages.Count + ' приложений?' }
        'disable'    { 'Отключить выбранные приложения (из ' + $packages.Count + '; защищённые системные будут пропущены)?' }
    }
    $ans = Show-Msg $prompt, 'Батарея', 'YesNo', 'Question'
    if ($ans -ne 'Yes') { return }

    $runTitle = switch ($Mode) {
        'unrestrict' { 'Разрешаю фон…' }
        'restrict'   { 'Ограничиваю фон…' }
        'stop'       { 'Останавливаю процессы…' }
        'disable'    { 'Отключаю приложения…' }
    }

    Gui-Run $runTitle {
        if ($Mode -eq 'disable') {
            $steps = New-Object System.Collections.Generic.List[object]
            foreach ($p in $packages) {
                $r = $script:ScanRows[$p]
                if ($r) {
                    $elig = @(Get-Eligibility -Row $r)
                    if ($elig.Count -eq 0) {
                        Write-Ui ($p + ' — системный/защищённый пакет, пропуск.') 'warn'
                        continue
                    }
                    $act = if ('Disable' -in $elig) { 'Disable' } else { $elig[0] }
                    $steps.Add([pscustomobject]@{ Package = $p; Action = $act; Name = $r.Name; Note = 'энергопотребление' })
                } else {
                    $steps.Add([pscustomobject]@{ Package = $p; Action = 'Disable'; Name = $p; Note = 'энергопотребление' })
                }
            }
            if ($steps.Count -gt 0) {
                Invoke-DebloatPlan -Steps $steps.ToArray() -Apply -Yes -Fallback:$true -Reason 'battery-disable'
                $script:ScanRows = Invoke-Scan -Quiet
            }
        } else {
            $snap = $null
            if ($Mode -in @('unrestrict', 'restrict')) {
                try { $snap = New-RestorePoint -Reason ('battery-' + $Mode) -Packages $packages } catch { Write-Ui ('Точка восстановления не создана: ' + $_.Exception.Message) 'warn' }
            }
            $battState = if ($Mode -eq 'unrestrict') {
                try { Get-BatteryStateMap } catch { $null }
            } else { $null }
            $failed = 0
            try {
                foreach ($p in $packages) {
                    try {
                        switch ($Mode) {
                            'unrestrict' { Set-AppUnrestricted -Package $p -NoSnapshot -NoHome -BatteryState $battState }
                            'restrict'   { Set-AppRestricted -Package $p -NoSnapshot }
                            'stop'       { Stop-AppProcess -Package $p }
                        }
                    } catch {
                        $failed++
                        Write-Ui ($p + ' — ' + (Format-AdbError $_.Exception.Message)) 'bad'
                    }
                }
            } finally {
                if ($Mode -eq 'unrestrict') {
                    Invoke-Sh 'input keyevent 3' -AllowFail | Out-Null
                    Start-Sleep -Milliseconds 200
                }
            }
            if ($snap) { Write-Ui ('Откатить: restore -Point ' + $snap.Id) 'info' }
            if ($failed -gt 0) { Write-Ui ('Не удалось: ' + $failed) 'warn' } else { Write-Ui 'Готово.' 'ok' }
        }
        try {
            $script:Gui.BatteryState = Get-BatteryStateMap
            if ($script:Gui.BatteryState -and $script:Gui.BatteryState.IdleAll) {
                $script:Gui.IdleWhitelist = @($script:Gui.BatteryState.IdleAll.Keys)
            }
        } catch {
            try { $script:Gui.IdleWhitelist = @(Get-DeviceIdleWhitelist) } catch { }
        }
        try { $script:Gui.BatteryUsage = @(Get-BatteryUsage) } catch { }
        Gui-RefreshPresetCombos
        Gui-FillCleanup
        Gui-FillNotify
        Gui-FillBattery
        Gui-FillOverview
        Gui-FillRestore
        Gui-UpdateJournal
    }
}
