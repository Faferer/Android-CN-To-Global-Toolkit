# gui-tools.ps1 - Диалоги Мастера первого запуска, Переноса телефона (без root / с root), Пресетов, Ввода текста с ПК и Обновлений.

function New-ThemedModalForm {
    param([string]$Title, [int]$Width = 860, [int]$Height = 580, [int]$MinW = 680, [int]$MinH = 440)
    $th = $script:Gui.Theme
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = (T $Title)
    $dlg.StartPosition = 'CenterParent'
    $dlg.Size = New-Object Drawing.Size((S $Width), (S $Height))
    $dlg.MinimumSize = New-Object Drawing.Size((S $MinW), (S $MinH))
    $dlg.BackColor = $th.Back
    $dlg.ForeColor = $th.Text
    $dlg.Font = (New-UiFont -Size 9)
    try { Set-DarkTitleBar -Form $dlg -Dark ($th.Name -eq 'dark') } catch { }
    try { if ($script:Gui.Form.Icon) { $dlg.Icon = $script:Gui.Form.Icon } } catch { }
    return $dlg
}

function Style-ModalGrid {
    param([System.Windows.Forms.DataGridView]$Grid)
    $th = $script:Gui.Theme
    $Grid.Dock = 'Fill'
    $Grid.AllowUserToAddRows = $false
    $Grid.AllowUserToDeleteRows = $false
    $Grid.RowHeadersVisible = $false
    $Grid.AutoSizeColumnsMode = 'Fill'
    $Grid.SelectionMode = 'FullRowSelect'
    $Grid.BorderStyle = 'None'
    $Grid.BackgroundColor = $th.Panel
    $Grid.ForeColor = $th.Text
    $Grid.GridColor = $th.GridLine
    $Grid.EnableHeadersVisualStyles = $false
    $Grid.ColumnHeadersBorderStyle = 'Single'
    $Grid.ColumnHeadersDefaultCellStyle.BackColor = $th.GridHeader
    $Grid.ColumnHeadersDefaultCellStyle.ForeColor = $th.GridHeaderText
    $Grid.DefaultCellStyle.BackColor = $th.Panel
    $Grid.DefaultCellStyle.ForeColor = $th.Text
    $Grid.DefaultCellStyle.SelectionBackColor = $th.Selection
    $Grid.DefaultCellStyle.SelectionForeColor = $th.SelectionText
    $Grid.Add_HandleCreated({
        param($s, $e)
        $d = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
        try { Set-DarkControlTheme -Control $s -Dark $d -Mode 'Explorer' } catch { }
    })
    $Grid.Add_CurrentCellDirtyStateChanged({ param($s, $e) if ($s.IsCurrentCellDirty) { $s.CommitEdit([Windows.Forms.DataGridViewDataErrorContexts]::Commit) } })
}

function Style-ModalButton {
    param([System.Windows.Forms.Button]$Btn, [string]$Text, [int]$Width = 140, [int]$Height = 30, [switch]$Accent)
    $th = $script:Gui.Theme
    $Btn.Text = (T $Text)
    $Btn.UseMnemonic = $false
    $Btn.UseCompatibleTextRendering = $true
    $Btn.Width = (S $Width)
    $Btn.Height = (S $Height)
    $Btn.FlatStyle = 'Flat'
    $Btn.Cursor = [Windows.Forms.Cursors]::Hand
    if ($Accent) {
        $Btn.BackColor = $th.Accent
        $Btn.ForeColor = [Drawing.Color]::White
        $Btn.FlatAppearance.BorderColor = $th.Accent
    } else {
        $Btn.BackColor = $th.Panel
        $Btn.ForeColor = $th.Text
        $Btn.FlatAppearance.BorderColor = $th.Border
    }
}

function Gui-RemoteInputDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Ввод текста с ПК на телефон и скриншот' -Width 560 -Height 320 -MinW 480 -MinH 280
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 52))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 40))))
    $dlg.Controls.Add($lay)

    $lblHint = New-Object System.Windows.Forms.Label
    $lblHint.Dock = 'Fill'
    $lblHint.Text = (T 'Поставьте курсор в нужное поле на телефоне. Латиница, пароли, команды и ссылки передаются по кабелю мгновенно. Для кириллицы требуется ADBKeyBoard.')
    $lblHint.ForeColor = $th.Muted
    $lay.Controls.Add($lblHint, 0, 0)

    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Multiline = $true; $txt.Dock = 'Fill'
    $txt.BackColor = $th.Panel; $txt.ForeColor = $th.Text; $txt.BorderStyle = 'FixedSingle'
    $txt.Font = (New-UiFont -Size 10)
    $lay.Controls.Add($txt, 0, 1)

    $rowAct = New-Object System.Windows.Forms.FlowLayoutPanel
    $rowAct.Dock = 'Fill'
    $lay.Controls.Add($rowAct, 0, 2)

    $bSend = New-Object System.Windows.Forms.Button; Style-ModalButton $bSend 'Отправить текст' -Width 150 -Accent
    $bEnter = New-Object System.Windows.Forms.Button; Style-ModalButton $bEnter 'Отправить + Enter' -Width 160
    $bShot = New-Object System.Windows.Forms.Button; Style-ModalButton $bShot 'Скриншот экрана -> ПК' -Width 185
    $rowAct.Controls.AddRange(@($bSend, $bEnter, $bShot))

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel
    $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $lay.Controls.Add($bot, 0, 3)
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 110
    $bClose.DialogResult = 'Cancel'
    $bBack = New-Object System.Windows.Forms.Button; Style-ModalButton $bBack 'Назад (Back)' -Width 120
    $bHome = New-Object System.Windows.Forms.Button; Style-ModalButton $bHome 'Домой (Home)' -Width 120
    $bot.Controls.AddRange(@($bClose, $bHome, $bBack))

    $doSend = {
        param([bool]$WithEnter)
        $val = $txt.Text
        if (-not $val) { return }
        try {
            Ensure-Device
            [void](Send-DeviceText -Text $val -PressEnter:$WithEnter)
            Write-Ui ((T 'Текст отправлен на устройство: ') + $(if ($val.Length -gt 24) { $val.Substring(0, 24) + '...' } else { $val })) 'ok'
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Ввод текста'), 'OK', 'Warning'
        }
    }
    $bSend.Add_Click({ & $doSend $false })
    $bEnter.Add_Click({ & $doSend $true })
    $bBack.Add_Click({ try { Ensure-Device; Invoke-Sh 'input keyevent 4' | Out-Null } catch { $null = Show-Msg $_.Exception.Message, 'ADB', 'OK', 'Warning' } })
    $bHome.Add_Click({ try { Ensure-Device; Invoke-Sh 'input keyevent 3' | Out-Null } catch { $null = Show-Msg $_.Exception.Message, 'ADB', 'OK', 'Warning' } })
    $bShot.Add_Click({
        try {
            $p = Save-DeviceScreenshot
            try { Start-Process -FilePath $p } catch { }
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Скриншот'), 'OK', 'Warning'
        }
    })

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-PresetDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Пресеты очистки и батареи (profiles/*.json)' -Width 760 -Height 500 -MinW 620 -MinH 380
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    $top = New-Object System.Windows.Forms.FlowLayoutPanel; $top.Dock = 'Fill'
    $lblN = New-Object System.Windows.Forms.Label; $lblN.Text = (T 'Название:'); $lblN.AutoSize = $true; $lblN.Margin = New-Object Windows.Forms.Padding(0, (S 9), (S 6), 0)
    $txtName = New-Object System.Windows.Forms.TextBox; $txtName.Width = (S 200); $txtName.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 8), 0); $txtName.BackColor = $th.Panel; $txtName.ForeColor = $th.Text
    $txtName.Text = 'my-preset-' + (Get-Date -Format 'yyyyMMdd')
    $bSave = New-Object System.Windows.Forms.Button; Style-ModalButton $bSave 'Сохранить отмеченное в профиль' -Width 230 -Accent
    $bOpenFile = New-Object System.Windows.Forms.Button; Style-ModalButton $bOpenFile 'Импорт внешнего JSON...' -Width 190
    $top.Controls.AddRange(@($lblN, $txtName, $bSave, $bOpenFile))
    $lay.Controls.Add($top, 0, 0)

    $grid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $grid
    foreach ($colDef in @(@('Name', 'Профиль', 24), @('Model', 'Модель', 18), @('Count', 'Пакетов', 12), @('Notes', 'Заметка', 30), @('File', 'Файл', 16))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $c.Name = $colDef[0]; $c.HeaderText = (T $colDef[1]); $c.FillWeight = $colDef[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrap, 0, 1)

    $fillPresets = {
        $grid.Rows.Clear()
        foreach ($p in (Get-UserPresets)) {
            $idx = $grid.Rows.Add($p.Name, ($p.DeviceFamily + ' ' + $p.DeviceModel).Trim(), $p.Packages.Count, $p.Notes, $p.FileName)
            $grid.Rows[$idx].Tag = $p.Path
        }
    }
    & $fillPresets

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bApply = New-Object System.Windows.Forms.Button; Style-ModalButton $bApply 'Применить выбранный профиль' -Width 220 -Accent
    $bPreview = New-Object System.Windows.Forms.Button; Style-ModalButton $bPreview 'Проверить совпадения' -Width 175
    $bot.Controls.AddRange(@($bClose, $bApply, $bPreview))
    $lay.Controls.Add($bot, 0, 2)

    $bSave.Add_Click({
        try {
            $picked = @()
            if ($script:Gui.Grid) {
                foreach ($r in $script:Gui.Grid.Rows) {
                    if ($r.Cells['Pick'].Value -eq $true -and $r.Cells['Package'].Value) { $picked += [string]$r.Cells['Package'].Value }
                }
            }
            if ($picked.Count -eq 0 -and $script:ScanRows) {
                $picked = @($script:ScanRows.Values | Where-Object { -not $_.Installed -or $_.Disabled } | ForEach-Object { [string]$_.Package })
            }
            if ($picked.Count -eq 0) {
                $null = Show-Msg (T 'Отметьте пакеты на вкладке «Очистка» или сначала отключите ненужное.'), (T 'Пресеты'), 'OK', 'Information'
                return
            }
            [void](Export-UserPreset -Name $txtName.Text -Packages $picked -Notes ('Экспорт из GUI (' + $picked.Count + ' пакетов)'))
            & $fillPresets
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Пресеты'), 'OK', 'Warning'
        }
    })

    $bPreview.Add_Click({
        if ($grid.SelectedRows.Count -eq 0) { return }
        $pPath = [string]$grid.SelectedRows[0].Tag
        try {
            $sum = Import-UserPreset -Path $pPath
            $msg = (T 'Профиль') + ': ' + $sum.Name + "`r`n" +
                   (T 'Всего пакетов в файле') + ': ' + $sum.TotalPackages + "`r`n" +
                   (T 'Найдено на текущем телефоне') + ': ' + $sum.MatchedPackages.Count + "`r`n" +
                   (T 'Отсутствует') + ': ' + $sum.MissingPackages.Count
            $null = Show-Msg $msg, (T 'Предпросмотр профиля'), 'OK', 'Information'
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Пресеты'), 'OK', 'Warning'
        }
    })

    $bApply.Add_Click({
        if ($grid.SelectedRows.Count -eq 0) { return }
        $pPath = [string]$grid.SelectedRows[0].Tag
        $ans = Show-Msg (T 'Применить профиль? Будет создана точка восстановления, а совпавшие пакеты будут отключены (с защитой системно важных).'), (T 'Пресеты'), 'YesNo', 'Question'
        if ($ans -ne 'Yes') { return }
        $dlg.Tag = $pPath
        $dlg.DialogResult = 'OK'
    })

    $bOpenFile.Add_Click({
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        $ofd.Filter = 'JSON presets (*.json)|*.json'
        if ($ofd.ShowDialog($dlg) -eq 'OK') {
            try {
                $sum = Import-UserPreset -Path $ofd.FileName
                $ans = Show-Msg ((T 'Профиль') + ': ' + $sum.Name + "`r`n" + (T 'Найдено пакетов на телефоне') + ': ' + $sum.MatchedPackages.Count + "`r`n`r`n" + (T 'Применить сейчас?')), (T 'Импорт профиля'), 'YesNo', 'Question'
                if ($ans -eq 'Yes') {
                    $dlg.Tag = $ofd.FileName
                    $dlg.DialogResult = 'OK'
                }
            } catch {
                $null = Show-Msg $_.Exception.Message, (T 'Пресеты'), 'OK', 'Warning'
            }
        }
    })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK' -and $dlg.Tag) {
        $pApply = [string]$dlg.Tag
        Gui-Run 'Применение профиля' {
            [void](Import-UserPreset -Path $pApply -Apply)
            Gui-Scan
            Gui-FillRestore
            Gui-UpdateJournal
        }
    }
    $dlg.Dispose()
}

function Gui-SetupWizardDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Мастер первого запуска (Новый CN-телефон из коробки)' -Width 780 -Height 620 -MinW 660 -MinH 500

    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 14))
    $lay.ColumnCount = 1; $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 48))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $lblStep = New-Object System.Windows.Forms.Label
    $lblStep.Dock = 'Fill'; $lblStep.UseMnemonic = $false; $lblStep.Font = (New-UiFont -Size 11 -Style Bold); $lblStep.ForeColor = $th.Ok
    $lay.Controls.Add($lblStep, 0, 0)

    $body = New-Object System.Windows.Forms.Panel
    $body.Dock = 'Fill'; $body.BackColor = $th.Panel; $body.Padding = New-Object Windows.Forms.Padding((S 12))
    $wrapBody = New-Object System.Windows.Forms.Panel; $wrapBody.Dock = 'Fill'; $wrapBody.Padding = New-Object Windows.Forms.Padding(1); $wrapBody.BackColor = $th.Border
    $wrapBody.Controls.Add($body)
    $lay.Controls.Add($wrapBody, 0, 1)

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Dock = 'Fill'; $lblStatus.ForeColor = $th.Muted; $lblStatus.TextAlign = 'MiddleLeft'
    $lay.Controls.Add($lblStatus, 0, 2)

    $nav = New-Object System.Windows.Forms.FlowLayoutPanel
    $nav.Dock = 'Fill'; $nav.FlowDirection = 'RightToLeft'
    $lay.Controls.Add($nav, 0, 3)

    $bNext = New-Object System.Windows.Forms.Button; Style-ModalButton $bNext 'Далее ->' -Width 130 -Accent
    $bPrev = New-Object System.Windows.Forms.Button; Style-ModalButton $bPrev '<- Назад' -Width 120
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 110; $bClose.DialogResult = 'Cancel'
    $nav.Controls.AddRange(@($bClose, $bNext, $bPrev))

    $script:WizStep = 1
    $script:WizSum = $null
    $wizState = @{}
    try {
        Ensure-Device
        $script:WizSum = Get-SetupWizardSummary
    } catch { }

    $renderStep = {
        $body.Controls.Clear()
        $s = $script:WizStep
        $bPrev.Enabled = ($s -gt 1)
        $bNext.Text = if ($s -ge 5) { (T 'Готово') } else { (T 'Далее ->') }

        switch ($s) {
            1 {
                $lblStep.Text = (T 'Шаг 1 из 5: Подключение телефона и точка восстановления')
                $connectSteps = (T 'Как подключить телефон (по шагам):') + "`r`n" +
                    (T '1) Настройки -> Об устройстве -> Версия -> 7 раз нажать «Номер версии».') + "`r`n" +
                    (T '2) Для разработчиков -> включить «Отладка по USB».') + "`r`n" +
                    (T '3) Подключить кабель, разблокировать телефон и нажать «Разрешить отладку по USB».') + "`r`n" +
                    (T '4) Режим USB: «Передача файлов» (на ColorOS 17 — «USB-модем»).')
                $devText = if ($script:WizSum) {
                    (T 'Подключено:') + ' ' + (Format-DeviceProfile $script:WizSum.Profile) + "`r`n" +
                    (T 'Безопасных кандидатов очистки (Tier 1 / Tier 2):') + ' ' + $script:WizSum.Tier1Count + ' / ' + $script:WizSum.Tier2Count + "`r`n`r`n" +
                    $connectSteps + "`r`n`r`n" +
                    (T 'Перед любыми действиями рекомендуется создать точку восстановления — тогда всё можно будет откатить в один клик.')
                } else {
                    (T 'Телефон не обнаружен! Подключите устройство по USB и нажмите «Проверить телефон».') + "`r`n`r`n" + $connectSteps
                }
                $info = New-Object System.Windows.Forms.Label; $info.Location = New-Object Drawing.Point((S 10), (S 10)); $info.Size = New-Object Drawing.Size((S 610), (S 215)); $info.Anchor = 'Top,Left,Right'; $info.Text = $devText
                $btnCheck = New-Object System.Windows.Forms.Button; Style-ModalButton $btnCheck 'Проверить телефон и создать точку отката' -Width 320 -Accent
                $btnCheck.Location = New-Object Drawing.Point((S 10), (S 235))
                $btnCheck.Add_Click({
                    try {
                        Ensure-Device
                        $script:WizSum = Get-SetupWizardSummary
                        $snap = New-RestorePoint -Reason 'wizard-start' -Packages @($script:WizSum.Tier1Packages + $script:WizSum.Tier2Packages)
                        $lblStatus.Text = (T 'Точка восстановления создана: ') + $snap.Id
                        $lblStatus.ForeColor = $th.Ok
                        & $renderStep
                    } catch {
                        $lblStatus.Text = $_.Exception.Message; $lblStatus.ForeColor = $th.Bad
                    }
                })
                $btnHelp = New-Object System.Windows.Forms.Button; Style-ModalButton $btnHelp 'Как подключить телефон (подробно)' -Width 265
                $btnHelp.Location = New-Object Drawing.Point((S 340), (S 235))
                $btnHelp.Add_Click({
                    $helpText = (T 'Если телефон не виден в программе, проверьте по порядку:') + "`r`n`r`n" +
                        (T '1) Экран телефона разблокирован.') + "`r`n" +
                        (T '2) В «Для разработчиков» включена «Отладка по USB».') + "`r`n" +
                        (T '3) При подключении кабеля подтверждён запрос «Разрешить отладку по USB» (поставьте галочку «Всегда разрешать для этого компьютера»).') + "`r`n" +
                        (T '4) Режим USB — «Передача файлов», а на ColorOS 17 — «USB-модем» (рядом могут быть «По умолчанию» и «Обычная конфигурация»). Если режим не меняется, это не критично.') + "`r`n" +
                        (T '5) Если запрос не появился: «Для разработчиков» -> «Отозвать авторизацию отладки по USB», затем переподключить кабель.') + "`r`n" +
                        (T '6) Кабель не «только зарядка»; подключите его напрямую в порт ПК без USB-хаба.') + "`r`n`r`n" +
                        (T 'Подробная инструкция «С нуля» — во вкладке «0. С нуля (новичкам)» кнопки «Вики».')
                    $null = Show-Msg $helpText (T 'Как подключить телефон') 'OK' 'Information'
                })
                if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
                    Set-UiTooltip -Control $btnHelp -Text '[Безопасно · справка] Пошаговая подсказка, как включить отладку по USB и подтвердить подключение на телефоне.'
                }
                $body.Controls.AddRange(@($info, $btnCheck, $btnHelp))
            }
            2 {
                $lblStep.Text = (T 'Шаг 2 из 5: Безопасная очистка китайского хлама (без root)')
                $info = New-Object System.Windows.Forms.Label; $info.Location = New-Object Drawing.Point((S 10), (S 10)); $info.Size = New-Object Drawing.Size((S 610), (S 110)); $info.Anchor = 'Top,Left,Right'
                $t1 = if ($script:WizSum) { $script:WizSum.Tier1Count } else { 0 }
                $t2 = if ($script:WizSum) { $script:WizSum.Tier2Count } else { 0 }
                $info.Text = (T 'Тулкит отобрал только проверенный мусор (магазины приложений, китайские рекомендации, рекламные сервисы) с защитой звонилки, SMS, GMS и системных оболочек.') + "`r`n" +
                             (T 'Доступно к безопасному отключению: Tier 1 = ') + $t1 + ', Tier 2 = ' + $t2 + "`r`n" +
                             (T 'Всё обратимо: если что-то понадобится, верните кнопкой «Откат» в главном окне.')
                $chkT2 = New-Object System.Windows.Forms.CheckBox; $chkT2.Text = (T 'Включать рекомендуемые Tier 2 (безопасные встроенные сервисы)'); $chkT2.Checked = $true; $chkT2.AutoSize = $true; $chkT2.Location = New-Object Drawing.Point((S 10), (S 125))
                $wizState.ChkT2 = $chkT2
                $btnClean = New-Object System.Windows.Forms.Button; Style-ModalButton $btnClean 'Отключить найденный хлам (обратимо)' -Width 300 -Accent
                $btnClean.Location = New-Object Drawing.Point((S 10), (S 165))
                $btnClean.Add_Click({
                    try {
                        $tiers = if ($wizState.ChkT2 -and $wizState.ChkT2.Checked) { @('1', '2') } else { @('1') }
                        Gui-Run 'Очистка (Мастер)' { Invoke-DebloatCli -Tiers $tiers -Recommend -Apply -Yes; Gui-Scan; Gui-FillRestore }
                        $lblStatus.Text = (T 'Очистка выполнена!'); $lblStatus.ForeColor = $th.Ok
                    } catch { $lblStatus.Text = $_.Exception.Message; $lblStatus.ForeColor = $th.Bad }
                })
                $body.Controls.AddRange(@($info, $chkT2, $btnClean))
            }
            3 {
                $lblStep.Text = (T 'Шаг 3 из 5: Язык, базовая глобализация и DNS без рекламы')
                $info = New-Object System.Windows.Forms.Label; $info.Location = New-Object Drawing.Point((S 10), (S 10)); $info.Size = New-Object Drawing.Size((S 610), (S 66)); $info.Anchor = 'Top,Left,Right'
                $info.Text = (T 'Применяет настройки оболочки без root: отключение рекламы/аналитики, проверка APK, фиксы NFC (Mir Pay/SberPay), Link to Windows, поиск по точкам и Private DNS (авто-частота экрана не меняется).')
                $lblLoc = New-Object System.Windows.Forms.Label; $lblLoc.Text = (T 'Язык системы:'); $lblLoc.AutoSize = $true; $lblLoc.Location = New-Object Drawing.Point((S 10), (S 86))
                $cmbLoc = New-Object System.Windows.Forms.ComboBox; $cmbLoc.DropDownStyle = 'DropDownList'; $cmbLoc.Width = (S 230); $cmbLoc.Location = New-Object Drawing.Point((S 130), (S 82)); $cmbLoc.BackColor = $th.Panel; $cmbLoc.ForeColor = $th.Text; $cmbLoc.FlatStyle = 'Flat'
                [void]$cmbLoc.Items.AddRange(@((T 'Не менять (текущий)'), 'Русский (ru-RU)', 'English (en-US)'))
                $cmbLoc.SelectedIndex = 0
                $chkDns = New-Object System.Windows.Forms.CheckBox; $chkDns.Text = (T 'Включить AdGuard Private DNS (dns.adguard-dns.com)'); $chkDns.Checked = $true; $chkDns.AutoSize = $true; $chkDns.Location = New-Object Drawing.Point((S 10), (S 118))
                $wizState.CmbLoc = $cmbLoc
                $wizState.ChkDns = $chkDns
                $btnGlob = New-Object System.Windows.Forms.Button; Style-ModalButton $btnGlob 'Применить глобализацию без root' -Width 280 -Accent
                $btnGlob.Location = New-Object Drawing.Point((S 10), (S 154))
                $btnGlob.Add_Click({
                    try {
                        $locIdx = if ($wizState.CmbLoc) { $wizState.CmbLoc.SelectedIndex } else { 0 }
                        $useDns = ($wizState.ChkDns -and $wizState.ChkDns.Checked)
                        Gui-Run 'Глобализация (Мастер)' {
                            if ($locIdx -eq 1) { Invoke-Sh 'settings put system system_locales ru-RU' -AllowFail | Out-Null; Ok 'Локаль системы: ru-RU' }
                            elseif ($locIdx -eq 2) { Invoke-Sh 'settings put system system_locales en-US' -AllowFail | Out-Null; Ok 'Локаль системы: en-US' }
                            Invoke-GlobalizePreset -Apply
                            if ($useDns) { Invoke-NetCli -Dns 'dns.adguard-dns.com' -NoScan -Apply }
                            Gui-FillRestore
                        }
                        $lblStatus.Text = (T 'Глобализация и DNS применены!'); $lblStatus.ForeColor = $th.Ok
                    } catch { $lblStatus.Text = $_.Exception.Message; $lblStatus.ForeColor = $th.Bad }
                })
                $body.Controls.AddRange(@($info, $lblLoc, $cmbLoc, $chkDns, $btnGlob))
            }
            4 {
                $lblStep.Text = (T 'Шаг 4 из 5: Базовые приложения вместо китайских')
                $info = New-Object System.Windows.Forms.Label; $info.Location = New-Object Drawing.Point((S 10), (S 10)); $info.Size = New-Object Drawing.Size((S 610), (S 55)); $info.Anchor = 'Top,Left,Right'
                $info.Text = (T 'Отметьте базовые замены китайским приложениям и open-source инструменты. Всё скачается напрямую из GitHub / проверенного зеркала:')
                $cStore = New-Object System.Windows.Forms.CheckBox; $cStore.Text = (T 'Droid-ify (быстрый магазин открытых приложений F-Droid)'); $cStore.Checked = $true; $cStore.AutoSize = $true; $cStore.Location = New-Object Drawing.Point((S 12), (S 72))
                $cKey = New-Object System.Windows.Forms.CheckBox; $cKey.Text = (T 'HeliBoard (офлайновая клавиатура без телеметрии)'); $cKey.Checked = $true; $cKey.AutoSize = $true; $cKey.Location = New-Object Drawing.Point((S 12), (S 100))
                $cBr = New-Object System.Windows.Forms.CheckBox; $cBr.Text = (T 'Cromite (быстрый браузер со встроенным AdBlock)'); $cBr.Checked = $true; $cBr.AutoSize = $true; $cBr.Location = New-Object Drawing.Point((S 12), (S 128))
                $cShi = New-Object System.Windows.Forms.CheckBox; $cShi.Text = (T 'Shizuku + LocalSend (ADB-мост и обмен файлами с ПК по Wi-Fi)'); $cShi.Checked = $true; $cShi.AutoSize = $true; $cShi.Location = New-Object Drawing.Point((S 12), (S 156))
                $wizState.CStore = $cStore; $wizState.CKey = $cKey; $wizState.CBr = $cBr; $wizState.CShi = $cShi
                $btnApps = New-Object System.Windows.Forms.Button; Style-ModalButton $btnApps 'Скачать и установить выбранное' -Width 260 -Accent
                $btnApps.Location = New-Object Drawing.Point((S 10), (S 195))
                $btnApps.Add_Click({
                    $ids = @()
                    if ($wizState.CStore -and $wizState.CStore.Checked) { $ids += 'droidify' }
                    if ($wizState.CKey -and $wizState.CKey.Checked) { $ids += 'heliboard' }
                    if ($wizState.CBr -and $wizState.CBr.Checked) { $ids += 'cromite' }
                    if ($wizState.CShi -and $wizState.CShi.Checked) { $ids += @('shizuku', 'localsend') }
                    if ($ids.Count -eq 0) { return }
                    Gui-Run 'Стартовый софт (Мастер)' { Invoke-AppsCli -Ids $ids }
                    $lblStatus.Text = (T 'Выбранные приложения установлены!'); $lblStatus.ForeColor = $th.Ok
                })
                $body.Controls.AddRange(@($info, $cStore, $cKey, $cBr, $cShi, $btnApps))
            }
            5 {
                $lblStep.Text = (T 'Шаг 5 из 5: Уведомления и батарея для мессенджеров')
                $msgPkgs = if ($script:WizSum) { @($script:WizSum.MessengerPackages) } else { @() }
                $wizState.MsgPkgs = $msgPkgs
                $info = New-Object System.Windows.Forms.Label; $info.Location = New-Object Drawing.Point((S 10), (S 10)); $info.Size = New-Object Drawing.Size((S 610), (S 90)); $info.Anchor = 'Top,Left,Right'
                $info.Text = (T 'На китайских прошивках мессенджеры часто «засыпают» без пушей. Найдено мессенджеров/почты:') + ' ' + $msgPkgs.Count + "`r`n" +
                             ($(if ($msgPkgs.Count -gt 0) { ($msgPkgs -join ', ') } else { (T 'Установите мессенджеры и включите их на вкладках «Уведомления» и «Батарея».') }))
                $btnMsg = New-Object System.Windows.Forms.Button; Style-ModalButton $btnMsg 'Разрешить пуши и «Без ограничений» для них' -Width 330 -Accent
                $btnMsg.Location = New-Object Drawing.Point((S 10), (S 115)); $btnMsg.Enabled = ($msgPkgs.Count -gt 0)
                $btnMsg.Add_Click({
                    $mp = @($wizState.MsgPkgs)
                    if ($mp.Count -eq 0) { return }
                    Gui-Run 'Мессенджеры (Мастер)' {
                        Invoke-NotifyCli -Packages $mp
                        Invoke-BatteryCli -Packages $mp -Apply
                        Gui-FillOverview
                    }
                    $lblStatus.Text = (T 'Готово! Уведомления и батарея настроены.'); $lblStatus.ForeColor = $th.Ok
                })
                $body.Controls.AddRange(@($info, $btnMsg))
            }
        }
    }

    $bPrev.Add_Click({ if ($script:WizStep -gt 1) { $script:WizStep--; & $renderStep } })
    $bNext.Add_Click({
        if ($script:WizStep -lt 5) { $script:WizStep++; & $renderStep }
        else { $dlg.DialogResult = 'OK' }
    })

    & $renderStep
    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-TransferDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Перенос приложений и данных (Телефон -> Телефон)' -Width 990 -Height 740 -MinW 820 -MinH 580

    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1; $lay.RowCount = 6
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 36))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 172))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 70))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 36))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    # 0. Выбор метода
    $modeRow = New-Object System.Windows.Forms.FlowLayoutPanel; $modeRow.Dock = 'Fill'
    $rM1 = New-Object System.Windows.Forms.RadioButton; $rM1.Text = (T 'Метод 1: Оба телефона БЕЗ ROOT (APK / Split-APK / OBB)'); $rM1.Checked = $true; $rM1.AutoSize = $true; $rM1.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 18), 0)
    $rM2 = New-Object System.Windows.Forms.RadioButton; $rM2.Text = (T 'Метод 2: Оба телефона С ROOT (полный перенос + /data/data)'); $rM2.AutoSize = $true; $rM2.Margin = New-Object Windows.Forms.Padding(0, (S 8), 0, 0)
    $modeRow.Controls.AddRange(@($rM1, $rM2))
    $lay.Controls.Add($modeRow, 0, 0)

    # 1. Подробная памятка + алярм и Root-проверка
    $infoPanel = New-Object System.Windows.Forms.TableLayoutPanel
    $infoPanel.Dock = 'Fill'; $infoPanel.ColumnCount = 2; $infoPanel.RowCount = 1
    [void]$infoPanel.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 64)))
    [void]$infoPanel.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 36)))
    $txtInfo = New-Object System.Windows.Forms.RichTextBox
    $txtInfo.ReadOnly = $true; $txtInfo.ScrollBars = 'Vertical'; $txtInfo.Dock = 'Fill'
    $txtInfo.BackColor = $th.Panel; $txtInfo.ForeColor = $th.Text; $txtInfo.BorderStyle = 'FixedSingle'
    $txtInfo.Font = (New-UiFont -Size 8.5)
    $infoHost = New-DarkScrollHost -Control $txtInfo -Theme $th -BackRole 'panel'

    $rootBox = New-Object System.Windows.Forms.Panel; $rootBox.Dock = 'Fill'; $rootBox.BackColor = $th.Panel; $rootBox.Padding = New-Object Windows.Forms.Padding((S 8))
    $chkAcceptRisk = New-Object System.Windows.Forms.CheckBox
    $chkAcceptRisk.UseMnemonic = $false
    $chkAcceptRisk.Text = (T 'Я понимаю, что данные сохраняются на ПК, и принимаю условия переноса с root'); $chkAcceptRisk.Location = New-Object Drawing.Point((S 6), (S 6)); $chkAcceptRisk.Size = New-Object Drawing.Size((S 310), (S 44)); $chkAcceptRisk.Enabled = $false
    $btnCheckRoot = New-Object System.Windows.Forms.Button; Style-ModalButton $btnCheckRoot 'Сканировать ROOT (su) на телефоне' -Width 280 -Height 28
    $btnCheckRoot.Location = New-Object Drawing.Point((S 6), (S 56)); $btnCheckRoot.Enabled = $false
    $lblRootStatus = New-Object System.Windows.Forms.Label; $lblRootStatus.UseMnemonic = $false; $lblRootStatus.Location = New-Object Drawing.Point((S 6), (S 90)); $lblRootStatus.Size = New-Object Drawing.Size((S 310), (S 48)); $lblRootStatus.ForeColor = $th.Muted
    $lblRootStatus.Text = (T 'Для Метода 1 root не требуется.')
    $rootBox.Controls.AddRange(@($chkAcceptRisk, $btnCheckRoot, $lblRootStatus))
    $infoPanel.Controls.Add($infoHost, 0, 0); $infoPanel.Controls.Add($rootBox, 1, 0)
    $lay.Controls.Add($infoPanel, 0, 1)

    # 2. Панель действий Шага A (Выгрузка) и Шага B (Импорт)
    $actRow = New-Object System.Windows.Forms.FlowLayoutPanel; $actRow.Dock = 'Fill'; $actRow.WrapContents = $true
    $chkPlay = New-Object System.Windows.Forms.CheckBox; $chkPlay.UseMnemonic = $false; $chkPlay.Text = (T 'Показывать также Google Play'); $chkPlay.AutoSize = $true; $chkPlay.Margin = New-Object Windows.Forms.Padding(0, (S 6), (S 10), (S 4))
    $chkObb = New-Object System.Windows.Forms.CheckBox; $chkObb.UseMnemonic = $false; $chkObb.Text = (T 'Забирать OBB'); $chkObb.Checked = $true; $chkObb.AutoSize = $true; $chkObb.Margin = New-Object Windows.Forms.Padding(0, (S 6), (S 12), (S 4))
    $bScanSrc = New-Object System.Windows.Forms.Button; Style-ModalButton $bScanSrc '1. Сканировать старый телефон' -Width 205
    $bExport = New-Object System.Windows.Forms.Button; Style-ModalButton $bExport '2. Скачать на ПК' -Width 150 -Accent
    $bCheckTarget = New-Object System.Windows.Forms.Button; Style-ModalButton $bCheckTarget '3. Проверить дубли (новый)' -Width 200
    $bImport = New-Object System.Windows.Forms.Button; Style-ModalButton $bImport '4. Перенести на новый' -Width 185 -Accent
    $actRow.Controls.AddRange(@($chkPlay, $chkObb, $bScanSrc, $bExport, $bCheckTarget, $bImport))
    $lay.Controls.Add($actRow, 0, 2)

    # 3. Панель фильтра и массового выбора перед переносом
    $fltRow = New-Object System.Windows.Forms.FlowLayoutPanel; $fltRow.Dock = 'Fill'
    $lblFlt = New-Object System.Windows.Forms.Label; $lblFlt.Text = (T 'Фильтр:'); $lblFlt.UseMnemonic = $false; $lblFlt.AutoSize = $true; $lblFlt.Margin = New-Object Windows.Forms.Padding(0, (S 7), (S 4), 0)
    $txtFlt = New-Object System.Windows.Forms.TextBox; $txtFlt.Width = (S 195); $txtFlt.Margin = New-Object Windows.Forms.Padding(0, (S 4), (S 10), 0); $txtFlt.BackColor = $th.Panel; $txtFlt.ForeColor = $th.Text; $txtFlt.BorderStyle = 'FixedSingle'
    $bAll = New-Object System.Windows.Forms.Button; Style-ModalButton $bAll 'Выбрать все' -Width 118 -Height 26
    $bNone = New-Object System.Windows.Forms.Button; Style-ModalButton $bNone 'Снять все' -Width 105 -Height 26
    $bCleanPick = New-Object System.Windows.Forms.Button; Style-ModalButton $bCleanPick 'Снять OEM/плагины' -Width 165 -Height 26
    $fltRow.Controls.AddRange(@($lblFlt, $txtFlt, $bAll, $bNone, $bCleanPick))
    $lay.Controls.Add($fltRow, 0, 3)

    # 4. Таблица приложений / результатов / ошибок
    $grid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $grid
    $cPick = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
    $cPick.Name = 'Pick'; $cPick.HeaderText = ''; $cPick.FillWeight = 4
    [void]$grid.Columns.Add($cPick)
    $cIcon = New-Object System.Windows.Forms.DataGridViewImageColumn
    $cIcon.Name = 'Icon'; $cIcon.HeaderText = ''; $cIcon.ImageLayout = 'Zoom'; $cIcon.FillWeight = 4; $cIcon.ReadOnly = $true
    [void]$grid.Columns.Add($cIcon)
    foreach ($colDef in @(@('Title', 'Приложение', 21), @('Package', 'Пакет', 21), @('Source', 'Источник / Тип', 15), @('Status', 'Статус', 13), @('Details', 'Причина / Детали ошибки', 27))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $c.Name = $colDef[0]; $c.HeaderText = (T $colDef[1]); $c.FillWeight = $colDef[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrap, 0, 4)

    # 5. Низ: путь бандла + Закрыть
    $bot = New-Object System.Windows.Forms.TableLayoutPanel; $bot.Dock = 'Fill'; $bot.ColumnCount = 3; $bot.RowCount = 1
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 150))))
    [void]$bot.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle([Windows.Forms.SizeType]::Absolute, (S 110))))
    $lblBundle = New-Object System.Windows.Forms.Label; $lblBundle.Dock = 'Fill'; $lblBundle.TextAlign = 'MiddleLeft'; $lblBundle.ForeColor = $th.Muted
    $lastDir = @(Get-ChildItem -LiteralPath (Get-TransferBaseDir) -Directory -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
    $script:ActiveBundleDir = if ($lastDir.Count -gt 0) { $lastDir[0].FullName } else { '' }
    $lblBundle.Text = if ($script:ActiveBundleDir) { (T 'Активный бандл: ') + $script:ActiveBundleDir } else { (T 'Бандл ещё не создан — выполните шаг 1 и 2 на старом телефоне.') }
    $bBrowse = New-Object System.Windows.Forms.Button; Style-ModalButton $bBrowse 'Выбрать папку...' -Width 140
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bot.Controls.Add($lblBundle, 0, 0); $bot.Controls.Add($bBrowse, 1, 0); $bot.Controls.Add($bClose, 2, 0)
    $lay.Controls.Add($bot, 0, 5)

    $txtFlt.Add_TextChanged({
        $q = $txtFlt.Text.Trim().ToLowerInvariant()
        foreach ($r in $grid.Rows) {
            $t = ([string]$r.Cells['Title'].Value + ' ' + [string]$r.Cells['Package'].Value + ' ' + [string]$r.Cells['Source'].Value).ToLowerInvariant()
            $r.Visible = (-not $q -or $t.Contains($q))
        }
    })
    $bAll.Add_Click({ foreach ($r in $grid.Rows) { if ($r.Visible) { $r.Cells['Pick'].Value = $true } } })
    $bNone.Add_Click({ foreach ($r in $grid.Rows) { if ($r.Visible) { $r.Cells['Pick'].Value = $false } } })
    $bCleanPick.Add_Click({
        foreach ($r in $grid.Rows) {
            $pkg = [string]$r.Cells['Package'].Value
            $src = [string]$r.Cells['Source'].Value
            if (($src -match '\[OEM\]') -or ($pkg -match '\.extension\.|tachiyomi\.extension|captchapack|tiktokplugin')) {
                $r.Cells['Pick'].Value = $false
            }
        }
    })

    $script:RootVerified = $false
    $syncMode = {
        if ($rM1.Checked) {
            $txtInfo.Text = (T (Get-TransferMethodDescription -Method 'rootless'))
            $chkAcceptRisk.Enabled = $false; $btnCheckRoot.Enabled = $false
            $lblRootStatus.Text = (T 'Для Метода 1 root не требуется.'); $lblRootStatus.ForeColor = $th.Muted
        } else {
            $txtInfo.Text = (T (Get-TransferMethodDescription -Method 'rooted'))
            $chkAcceptRisk.Enabled = $true; $btnCheckRoot.Enabled = $true
            $lblRootStatus.Text = if ($script:RootVerified) { (T '[OK] Root (su) подтверждён на текущем телефоне') } else { (T '[!] Нажмите «Сканировать ROOT» на старом и на новом телефоне') }
            $lblRootStatus.ForeColor = if ($script:RootVerified) { $th.Ok } else { $th.Warn }
        }
    }
    $rM1.Add_CheckedChanged($syncMode); $rM2.Add_CheckedChanged($syncMode)
    & $syncMode

    $verifyMethod2 = {
        if (-not $rM2.Checked) { return $true }
        if (-not $chkAcceptRisk.Checked) {
            $null = Show-Msg (T 'Поставьте галочку «Я понимаю условия и принимаю риск» для Метода 2 с root!'), 'ROOT Warning', 'OK', 'Warning'
            return $false
        }
        Ensure-Device
        $st = Get-TransferRootState -Serial $script:Serial
        $script:RootVerified = $st.HasRoot
        & $syncMode
        if (-not $st.HasRoot) {
            $null = Show-Msg ((T 'На подключённом телефоне НЕТ ROOT прав:') + ' ' + $st.Summary + "`r`n" + (T 'Метод 2 заблокирован, чтобы не повредить систему. Переключитесь на Метод 1 (без root).')), 'Root Scan', 'OK', 'Error'
            return $false
        }
        return $true
    }

    $btnCheckRoot.Add_Click({ try { [void](& $verifyMethod2) } catch { $null = Show-Msg $_.Exception.Message, 'Root Scan', 'OK', 'Warning' } })

    $bScanSrc.Add_Click({
        try {
            Ensure-Device
            if ($rM2.Checked -and -not (& $verifyMethod2)) { return }
            $apps = @(Get-TransferCandidateApps -Serial $script:Serial -IncludePlayStore:$chkPlay.Checked)
            $grid.Rows.Clear()
            foreach ($a in $apps) {
                $ico = Get-ApkPreviewIcon -Title $a.Title -Package $a.Package -Size 22
                $null = $grid.Rows.Add($a.Selected, $ico, $a.Title, $a.Package, (T $a.SourceText), (T 'К выгрузке'), '')
            }
            $lblBundle.Text = (T 'Найдено приложений для переноса: ') + $apps.Count
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Перенос'), 'OK', 'Warning'
        }
    })

    $bExport.Add_Click({
        try {
            Ensure-Device
            if (-not (& $verifyMethod2)) { return }
            $picked = @()
            foreach ($r in $grid.Rows) {
                if ($r.Cells['Pick'].Value -eq $true -and $r.Cells['Package'].Value) { $picked += [string]$r.Cells['Package'].Value }
            }
            if ($picked.Count -eq 0) { $null = Show-Msg (T 'Отметьте хотя бы одно приложение.'), (T 'Перенос'), 'OK', 'Information'; return }
            $m = if ($rM2.Checked) { 'rooted' } else { 'rootless' }
            $res = Export-TransferBundle -Serial $script:Serial -Packages $picked -Mode $m -AcceptedRootRisk:$chkAcceptRisk.Checked -IncludeObb:$chkObb.Checked
            $script:ActiveBundleDir = $res.BundleDir
            $lblBundle.Text = (T 'Выгружено в бандл: ') + $res.BundleDir
            $grid.Rows.Clear()
            foreach ($a in $res.Apps) {
                $st = if ($a.exportStatus -eq 'OK') { (T 'Выгружено') } else { (T 'Ошибка') }
                $apk1 = if ($a.apkFiles.Count -gt 0) { Join-Path (Join-Path (Join-Path $res.BundleDir 'apps') $a.package) ([string]$a.apkFiles[0]) } else { '' }
                $ico = Get-ApkPreviewIcon -Title $a.title -Package $a.package -ApkPath $apk1 -Size 22
                $null = $grid.Rows.Add(($a.exportStatus -eq 'OK'), $ico, $a.title, $a.package, ($a.apkFiles.Count.ToString() + ' APK'), $st, $a.exportError)
            }
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Выгрузка'), 'OK', 'Error'
        }
    })

    $bCheckTarget.Add_Click({
        try {
            Ensure-Device
            if (-not $script:ActiveBundleDir -or -not (Test-Path -LiteralPath $script:ActiveBundleDir)) {
                $null = Show-Msg (T 'Сначала выгрузите старый телефон или выберите папку бандла.'), (T 'Перенос'), 'OK', 'Information'; return
            }
            $planObj = Get-TransferImportPlan -BundleDir $script:ActiveBundleDir -TargetSerial $script:Serial
            $grid.Rows.Clear()
            foreach ($p in $planObj.Plan) {
                $apk1 = Join-Path (Join-Path (Join-Path $script:ActiveBundleDir 'apps') $p.Package) 'base.apk'
                $ico = Get-ApkPreviewIcon -Title $p.Title -Package $p.Package -ApkPath $apk1 -Size 22
                $null = $grid.Rows.Add(($p.Action -eq 'Install'), $ico, $p.Title, $p.Package, ('v' + $p.SourceVer), (T $p.Action), (T $p.Reason))
            }
            $lblBundle.Text = (T 'Проверен приёмник — готовых к установке: ') + (@($planObj.Plan | Where-Object { $_.Action -eq 'Install' }).Count)
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Проверка дублей'), 'OK', 'Warning'
        }
    })

    $bImport.Add_Click({
        try {
            Ensure-Device
            if (-not $script:ActiveBundleDir -or -not (Test-Path -LiteralPath $script:ActiveBundleDir)) {
                $null = Show-Msg (T 'Не выбран бандл для переноса.'), (T 'Перенос'), 'OK', 'Information'; return
            }
            $restoreData = $rM2.Checked
            if ($restoreData -and -not (& $verifyMethod2)) { return }
            $imp = Import-TransferBundle -BundleDir $script:ActiveBundleDir -TargetSerial $script:Serial -RestoreRootData:$restoreData -AcceptedRootRisk:$chkAcceptRisk.Checked
            $grid.Rows.Clear()
            foreach ($r in $imp.Results) {
                $stTxt = (T $r.Status)
                $rsTxt = (T $r.Reason)
                $apk1 = Join-Path (Join-Path (Join-Path $script:ActiveBundleDir 'apps') $r.Package) 'base.apk'
                $ico = Get-ApkPreviewIcon -Title $r.Title -Package $r.Package -ApkPath $apk1 -Size 22
                $idx = $grid.Rows.Add($false, $ico, $r.Title, $r.Package, $r.Kind, $stTxt, $rsTxt)
                if ($r.Status -eq 'Ошибка') { $grid.Rows[$idx].DefaultCellStyle.ForeColor = $th.Bad }
                elseif ($r.Status -match 'Пропущено') { $grid.Rows[$idx].DefaultCellStyle.ForeColor = $th.Warn }
                else { $grid.Rows[$idx].DefaultCellStyle.ForeColor = $th.Ok }
            }
            $lblBundle.Text = (T 'Отчёт сохранён: ') + $imp.ReportPath
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Импорт на новый телефон'), 'OK', 'Error'
        }
    })

    $bBrowse.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        $fbd.SelectedPath = (Get-TransferBaseDir)
        if ($fbd.ShowDialog($dlg) -eq 'OK') {
            $script:ActiveBundleDir = $fbd.SelectedPath
            $lblBundle.Text = (T 'Активный бандл: ') + $script:ActiveBundleDir
        }
    })

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}


function Gui-ApkAnalyzerDialog {
    param([string]$InitialPath = '')
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Анализатор APK перед установкой (права и подпись)' -Width 780 -Height 540 -MinW 640 -MinH 420
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 40))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    $top = New-Object System.Windows.Forms.FlowLayoutPanel; $top.Dock = 'Fill'
    $txtFile = New-Object System.Windows.Forms.TextBox
    $txtFile.Width = (S 470); $txtFile.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 8), 0)
    $txtFile.BackColor = $th.Panel; $txtFile.ForeColor = $th.Text; $txtFile.ReadOnly = $true
    $bPick = New-Object System.Windows.Forms.Button; Style-ModalButton $bPick 'Выбрать .apk / .apks / .xapk...' -Width 230 -Accent
    $top.Controls.AddRange(@($txtFile, $bPick))
    $lay.Controls.Add($top, 0, 0)

    $box = New-Object System.Windows.Forms.RichTextBox
    $box.ReadOnly = $true; $box.ScrollBars = 'Vertical'; $box.Dock = 'Fill'; $box.BorderStyle = 'FixedSingle'
    $box.BackColor = $th.Panel; $box.ForeColor = $th.Text; $box.Font = (New-UiFont -Size 9.5 -Mono)
    $lay.Controls.Add((New-DarkScrollHost -Control $box -Theme $th -BackRole 'panel'), 0, 1)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bInst = New-Object System.Windows.Forms.Button; Style-ModalButton $bInst 'Установить на телефон' -Width 195 -Accent
    $bInst.Enabled = $false
    $bot.Controls.AddRange(@($bClose, $bInst))
    $lay.Controls.Add($bot, 0, 2)

    $script:PickedApkPath = ''
    $runInspect = {
        param([string]$p)
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { return }
        $script:PickedApkPath = $p
        $txtFile.Text = $p
        try {
            $inf = Inspect-LocalApk -Path $p
            $box.Clear()
            $addL = {
                param($t, $col, $bold)
                $box.SelectionStart = $box.TextLength; $box.SelectionLength = 0
                $box.SelectionColor = $col
                if ($bold) { $box.SelectionFont = (New-UiFont -Size 9.5 -Style Bold -Mono) } else { $box.SelectionFont = $box.Font }
                $box.AppendText($t + "`r`n")
            }
            & $addL ((T 'Файл:         ') + $inf.FileName + ' (' + $inf.SizeMb + ' MB, split: ' + $inf.SplitCount + ')') $th.Text $true
            & $addL ((T 'Пакет:        ') + $(if ($inf.PackageName) { $inf.PackageName } else { '?' })) $th.Ok $false
            & $addL ((T 'Версия:       ') + $inf.VersionName + ' (code: ' + $inf.VersionCode + ') | minSdk=' + $inf.MinSdk + ' targetSdk=' + $inf.TargetSdk) $th.Text $false
            & $addL ((T 'На телефоне:  ') + (T $inf.DeviceStatus)) $(if ($inf.IsInstalled) { $th.Warn } else { $th.TextDim }) $false
            & $addL ((T 'Подпись APK:  ') + $inf.SignatureInfo) $th.Info $false
            if ($inf.CertSubject) { & $addL ('Cert Subject: ' + $inf.CertSubject) $th.TextDim $false }
            & $addL ('SHA-256:      ' + $inf.FileSha256) $th.TextDim $false
            & $addL '' $th.Text $false
            if ($inf.DangerousPerms.Count -gt 0) {
                & $addL ((T '[!] Чувствительные разрешения (' + $inf.DangerousPerms.Count + '): ') + ($inf.DangerousPerms -join ', ')) $th.Warn $true
            } else {
                & $addL (T '[OK] Особо опасных разрешений (SMS / звонки / геолокация / спецвозможности) не найдено.') $th.Ok $true
            }
            & $addL '' $th.Text $false
            & $addL ((T 'Все разрешения (' + $inf.Permissions.Count + '):')) $th.Text $true
            foreach ($pm in $inf.Permissions) { & $addL ('  • ' + $pm) $th.TextDim $false }
            $bInst.Enabled = $true
        } catch {
            $box.Text = ((T 'Не удалось разобрать манифест (') + $_.Exception.Message + (T ") — тем не менее пакет всё равно можно попробовать установить!"))
            $bInst.Enabled = ($null -ne $script:PickedApkPath -and (Test-Path -LiteralPath $script:PickedApkPath))
        }
    }

    $bPick.Add_Click({
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        $ofd.Filter = 'Android Packages (*.apk;*.apks;*.apkm;*.xapk;*.zip)|*.apk;*.apks;*.apkm;*.xapk;*.zip'
        if ($ofd.ShowDialog($dlg) -eq 'OK') { & $runInspect $ofd.FileName }
    })
    $bInst.Add_Click({
        if (-not $script:PickedApkPath) { return }
        $dlg.Tag = $script:PickedApkPath
        $dlg.DialogResult = 'OK'
    })

    if ($InitialPath) { & $runInspect $InitialPath }
    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK' -and $dlg.Tag) {
        $fp = [string]$dlg.Tag
        Gui-Run 'Установка проверенного APK' { Install-Apks -Paths @($fp) }
    }
    $dlg.Dispose()
}

function Gui-MediaBackupDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Быстрый бэкап DCIM / Документов на ПК (ADB с дозаливкой)' -Width 640 -Height 370 -MinW 540 -MinH 320
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 56))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    $lbl = New-Object System.Windows.Forms.Label; $lbl.Dock = 'Fill'; $lbl.UseMnemonic = $false; $lbl.ForeColor = $th.TextDim
    $lbl.Text = (T 'Копирует файлы с телефона по кабелю через ADB. Уже скопированные на ПК файлы (совпадающие по размеру) автоматически пропускаются.')
    $lay.Controls.Add($lbl, 0, 0)

    $chkRow = New-Object System.Windows.Forms.FlowLayoutPanel; $chkRow.Dock = 'Fill'
    $cDcim = New-Object System.Windows.Forms.CheckBox; $cDcim.Text = 'DCIM (Фото/Видео)'; $cDcim.Checked = $true; $cDcim.AutoSize = $true; $cDcim.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 14), 0)
    $cPic  = New-Object System.Windows.Forms.CheckBox; $cPic.Text = 'Pictures'; $cPic.Checked = $true; $cPic.AutoSize = $true; $cPic.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 14), 0)
    $cDoc  = New-Object System.Windows.Forms.CheckBox; $cDoc.Text = 'Documents'; $cDoc.Checked = $true; $cDoc.AutoSize = $true; $cDoc.Margin = New-Object Windows.Forms.Padding(0, (S 8), (S 14), 0)
    $cDl   = New-Object System.Windows.Forms.CheckBox; $cDl.Text = 'Download'; $cDl.Checked = $false; $cDl.AutoSize = $true; $cDl.Margin = New-Object Windows.Forms.Padding(0, (S 8), 0, 0)
    $chkRow.Controls.AddRange(@($cDcim, $cPic, $cDoc, $cDl))
    $lay.Controls.Add($chkRow, 0, 1)

    $dirPanel = New-Object System.Windows.Forms.Panel; $dirPanel.Dock = 'Fill'
    $lblDir = New-Object System.Windows.Forms.Label; $lblDir.Text = (T 'Папка сохранения на ПК:'); $lblDir.AutoSize = $true; $lblDir.Location = New-Object Drawing.Point(0, (S 6))
    $txtDir = New-Object System.Windows.Forms.TextBox; $txtDir.Location = New-Object Drawing.Point(0, (S 28)); $txtDir.Width = (S 460); $txtDir.BackColor = $th.Panel; $txtDir.ForeColor = $th.Text
    $txtDir.Text = Join-Path $script:DataDir 'media-backup'
    $bDir = New-Object System.Windows.Forms.Button; Style-ModalButton $bDir 'Обзор...' -Width 110 -Height 24; $bDir.Location = New-Object Drawing.Point((S 470), (S 27))
    $lblProg = New-Object System.Windows.Forms.Label; $lblProg.Location = New-Object Drawing.Point(0, (S 66)); $lblProg.Size = New-Object Drawing.Size((S 580), (S 60)); $lblProg.ForeColor = $th.Ok; $lblProg.UseMnemonic = $false
    $dirPanel.Controls.AddRange(@($lblDir, $txtDir, $bDir, $lblProg))
    $lay.Controls.Add($dirPanel, 0, 2)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bGo = New-Object System.Windows.Forms.Button; Style-ModalButton $bGo 'Скачать / Дозалить на ПК' -Width 215 -Accent
    $bot.Controls.AddRange(@($bClose, $bGo))
    $lay.Controls.Add($bot, 0, 3)

    $bDir.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        $fbd.SelectedPath = $txtDir.Text
        if ($fbd.ShowDialog($dlg) -eq 'OK') { $txtDir.Text = $fbd.SelectedPath }
    })
    $bGo.Add_Click({
        $dirs = @()
        if ($cDcim.Checked) { $dirs += 'DCIM' }
        if ($cPic.Checked)  { $dirs += 'Pictures' }
        if ($cDoc.Checked)  { $dirs += 'Documents' }
        if ($cDl.Checked)   { $dirs += 'Download' }
        if ($dirs.Count -eq 0) { return }
        $bGo.Enabled = $false
        $lblProg.ForeColor = $th.Text
        $lblProg.Text = (T 'Сканирую файлы на телефоне...')
        [Windows.Forms.Application]::DoEvents()
        try {
            $res = Invoke-MediaBackup -Folders $dirs -OutputDir $txtDir.Text -OnProgress {
                param($p, $kind, $c, $s)
                if ((($c + $s) % 10) -eq 0) {
                    $lblProg.Text = ((T 'Скопировано новых: ') + $c + ' | ' + (T 'Пропущено дублей: ') + $s + "`r`n" + $p)
                    [Windows.Forms.Application]::DoEvents()
                }
            }
            $lblProg.ForeColor = $th.Ok
            $lblProg.Text = (T 'Готово! Новых файлов: ') + $res.Copied + ' (' + $res.Megabytes + ' MB), ' + (T 'пропущено дублей: ') + $res.Skipped
        } catch {
            $lblProg.ForeColor = $th.Bad
            $lblProg.Text = $_.Exception.Message
        } finally {
            $bGo.Enabled = $true
        }
    })
    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-GlobalizeChecklistDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Твики глобализации (Статус, срок действия и причины)' -Width 960 -Height 580 -MinW 740 -MinH 440
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 40))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 42))))
    $dlg.Controls.Add($lay)

    $top = New-Object System.Windows.Forms.FlowLayoutPanel; $top.Dock = 'Fill'
    $bRec = New-Object System.Windows.Forms.Button; Style-ModalButton $bRec 'Выбрать доступные' -Width 185
    $bNone = New-Object System.Windows.Forms.Button; Style-ModalButton $bNone 'Снять выбор' -Width 120
    $bRechk = New-Object System.Windows.Forms.Button; Style-ModalButton $bRechk 'Перепроверить статус' -Width 175
    $top.Controls.AddRange(@($bRec, $bNone, $bRechk))
    $lay.Controls.Add($top, 0, 0)

    $grid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $grid
    $cPick = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn; $cPick.Name = 'Pick'; $cPick.HeaderText = ''; $cPick.FillWeight = 4
    [void]$grid.Columns.Add($cPick)
    foreach ($cd in @(@('Title', 'Твик глобализации', 29), @('Status', 'Статус', 16), @('Persist', 'Срок действия', 15), @('Desc', 'Описание / причина', 36))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn; $c.Name = $cd[0]; $c.HeaderText = (T $cd[1]); $c.FillWeight = $cd[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrap, 0, 1)

    $fillG = {
        $grid.Rows.Clear()
        try {
            foreach ($it in (Get-GlobalizationStatus)) {
                $checked = ($it.Eligible -and -not $it.Applied)
                $idx = $grid.Rows.Add($checked, (T $it.Title), (T $it.StatusText), (T $it.Persistence), (T $it.Desc))
                $row = $grid.Rows[$idx]
                $row.Tag = $it
                if ($it.Applied) {
                    $row.Cells['Status'].Style.ForeColor = $th.Ok
                } elseif (-not $it.Eligible) {
                    $row.Cells['Pick'].ReadOnly = $true
                    $row.Cells['Title'].Style.ForeColor = $th.Muted
                    $row.Cells['Status'].Style.ForeColor = $th.Muted
                } else {
                    $row.Cells['Status'].Style.ForeColor = $th.Warn
                }
            }
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Твики глобализации'), 'OK', 'Warning'
        }
    }
    & $fillG

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bApply = New-Object System.Windows.Forms.Button; Style-ModalButton $bApply 'Применить выбранные' -Width 195 -Accent
    $bot.Controls.AddRange(@($bClose, $bApply))
    $lay.Controls.Add($bot, 0, 2)

    $bRec.Add_Click({ foreach ($r in $grid.Rows) { if ($r.Tag -and $r.Tag.Eligible -and -not $r.Tag.Applied) { $r.Cells['Pick'].Value = $true } else { $r.Cells['Pick'].Value = $false } } })
    $bNone.Add_Click({ foreach ($r in $grid.Rows) { $r.Cells['Pick'].Value = $false } })
    $bRechk.Add_Click($fillG)
    $bApply.Add_Click({
        $ids = @()
        foreach ($r in $grid.Rows) { if ($r.Cells['Pick'].Value -eq $true -and $r.Tag -and $r.Tag.Eligible) { $ids += [string]$r.Tag.Id } }
        if ($ids.Count -eq 0) { return }
        $dlg.Tag = ($ids -join ',')
        $dlg.DialogResult = 'OK'
    })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK' -and $dlg.Tag) {
        $selectedIds = ([string]$dlg.Tag) -split ','
        Gui-Run 'Применение твиков глобализации' {
            foreach ($id in $selectedIds) {
                switch ($id) {
                    'breeno_feed' { Invoke-DisplayTweaks -Action 'feed_off' }
                    'gms_doze'    { Enable-Gms }
                    'linkwin'     { Invoke-LinkWindowsTweak }
                    'nfc'         { Invoke-NfcTweak }
                    'ads'         { Invoke-Ads -Apply }
                    'apkcheck'    { Invoke-ApkCheckTweak }
                    'roles'       { Invoke-GoogleRoles }
                    'search'      { Enable-Search }
                    'power'       { Disable-PowerAssistant }
                    'anim_05'     { Invoke-DisplayTweaks -Action 'anim05' }
                    'dns_adguard' { Invoke-NetCli -Dns 'dns.adguard-dns.com' -NoScan -Apply }
                    'vivo_aod'    { Invoke-CnPushBoost -Apply -AodWhitelist -AodMode 'important' -AodOnly }
                }
            }
            Gui-FillRestore
            Gui-UpdateJournal
        }
    }
    $dlg.Dispose()
}

function Gui-UnlockPrepDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Подготовка к разблокировке загрузчика (все бренды)' -Width 760 -Height 500 -MinW 620 -MinH 380
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 116))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $lbl = New-Object System.Windows.Forms.Label; $lbl.Dock = 'Fill'; $lbl.UseMnemonic = $false; $lbl.ForeColor = $th.Text
    $lay.Controls.Add($lbl, 0, 0)

    $grid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $grid
    foreach ($cd in @(@('Package', 'Пакет службы', 38), @('Note', 'Назначение', 38), @('Status', 'Статус', 24))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn; $c.Name = $cd[0]; $c.HeaderText = (T $cd[1]); $c.FillWeight = $cd[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrap, 0, 1)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 90; $bClose.DialogResult = 'Cancel'
    $bRestore = New-Object System.Windows.Forms.Button; Style-ModalButton $bRestore 'Восстановить службы' -Width 165 -Accent
    $bDev = New-Object System.Windows.Forms.Button; Style-ModalButton $bDev 'Разработчик' -Width 115
    $bAi = New-Object System.Windows.Forms.Button; Style-ModalButton $bAi 'Промпт для ИИ' -Width 130
    $bSearchModel = New-Object System.Windows.Forms.Button; Style-ModalButton $bSearchModel 'Поиск (XDA)' -Width 110
    $bGuide = New-Object System.Windows.Forms.Button; Style-ModalButton $bGuide 'Гайд' -Width 85
    $bot.Controls.AddRange(@($bClose, $bRestore, $bAi, $bDev, $bSearchModel, $bGuide))
    $lay.Controls.Add($bot, 0, 2)

    $bAi.Add_Click({
        try {
            if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
            $pr = Get-AiUnlockPrompt
            $okClip = if (Get-Command -Name 'Copy-TextToClipboard' -ErrorAction SilentlyContinue) { Copy-TextToClipboard -Text $pr } else {
                try { [Windows.Forms.Clipboard]::SetDataObject($pr, $true, 8, 50); $true } catch { $false }
            }
            if (-not $okClip) { throw (T 'Не удалось записать промпт в буфер обмена Windows.') }
            $null = Show-Msg (T 'Промпт с параметрами вашего телефона скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'), (T 'Промпт для ИИ'), 'OK', 'Information'
        } catch { $null = Show-Msg $_.Exception.Message, (T 'Промпт для ИИ'), 'OK', 'Warning' }
    })

    $script:UnlockUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
    $script:UnlockSearchUrl = 'https://xdaforums.com/'
    $script:UnlockRestoreList = @()
    try {
        if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
        $u = Get-MultiVendorUnlockStatus
        $script:UnlockUrl = $u.GuideUrl
        $q = [uri]::EscapeDataString(((@($u.Profile.Family, $u.Profile.Model, $u.Profile.Device, 'bootloader unlock') | Where-Object { $_ -and $_ -ne 'Другое' }) -join ' '))
        $script:UnlockSearchUrl = 'https://xdaforums.com/search/?q=' + $q
        $script:UnlockRestoreList = @($u.NeedsRestoreList)
        $vTxt = if ($u.Verdict) { "`r`n" + (T 'Вердикт: ') + $u.Verdict } else { '' }
        $oemTxt = if ($u.OemAllowed) { $u.OemAllowed } else { (T 'н/д') }
        $lbl.Text = ($u.Profile.Family + ' ' + $u.Profile.Model + ' (' + $u.Profile.RomName + ') | ' + (T 'Загрузчик: ') + $u.BootState + ' | OEM Unlock: ' + $oemTxt + $vTxt + "`r`n" + $u.BrandRule)
        if ($u.VerdictLevel -eq 'Ok') { $lbl.ForeColor = $th.Ok } elseif ($u.VerdictLevel -eq 'Bad') { $lbl.ForeColor = $th.Bad } else { $lbl.ForeColor = $th.Warn }
        foreach ($s in $u.Services) {
            $idx = $grid.Rows.Add($s.Package, (T $s.Note), $s.Status)
            if ($s.NeedsRestore) { $grid.Rows[$idx].Cells['Status'].Style.ForeColor = $th.Warn }
        }
        $bRestore.Enabled = ($script:UnlockRestoreList.Count -gt 0)
    } catch {
        $lbl.Text = $_.Exception.Message
        $bRestore.Enabled = $false
    }

    $bGuide.Add_Click({ try { Start-Process -FilePath $script:UnlockUrl } catch { } })
    $bSearchModel.Add_Click({ try { Start-Process -FilePath $script:UnlockSearchUrl } catch { } })
    $bDev.Add_Click({ try { Invoke-DisplayTweaks -Action 'dev_menu' } catch { $null = Show-Msg $_.Exception.Message, 'ADB', 'OK', 'Warning' } })
    $bRestore.Add_Click({
        if ($script:UnlockRestoreList.Count -eq 0) { return }
        $dlg.DialogResult = 'OK'
    })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK' -and $script:UnlockRestoreList.Count -gt 0) {
        $pkgsR = @($script:UnlockRestoreList)
        Gui-Run 'Восстановление служб разблокировки' {
            [void](Invoke-PackageToggleBatch -Packages $pkgsR -Action 'Restore' -Reason 'unlock-prep' -Note 'подготовка к разблокировке')
            Gui-FillRestore
            Gui-UpdateJournal
        }
    }
    $dlg.Dispose()
}

function Gui-DisplayTweaksDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Твики экрана, герцовки, анимаций и сети (без root)' -Width 640 -Height 535 -MinW 540 -MinH 460
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 14))
    $lay.ColumnCount = 1; $lay.RowCount = 2
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 48))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    $dlg.Controls.Add($lay)

    $caps = $null
    try { $caps = Get-DisplayCapabilities } catch { }

    $lblCaps = New-Object System.Windows.Forms.Label
    $lblCaps.Dock = 'Fill'; $lblCaps.UseMnemonic = $false; $lblCaps.ForeColor = $th.TextDim
    $refreshCapsLbl = {
        param($CurCaps)
        if ($CurCaps) {
            $rTxt = if ($CurCaps.Rates.Count -gt 0) { ($CurCaps.Rates -join '/') + ' Гц (макс. ' + $CurCaps.MaxHz + ' Гц)' } else { (T 'не определена') }
            $fTxt = if ($CurCaps.FeedPresentCount -eq 0) { T 'боковой экран отсутствует' } elseif ($CurCaps.FeedActiveCount -eq 0) { T 'боковой экран уже отключён' } else { T 'боковой экран активен' }
            $vivoTxt = if ($CurCaps.CurVivoHzMode) { ' · vivo Hz: ' + $(if ($CurCaps.CurVivoHzMode -eq '1') { (T 'авто (1)') } else { $CurCaps.CurVivoHzMode + ' ' + (T 'Гц') }) } else { '' }
            $lblCaps.Text = (T 'Матрица: ') + $rTxt + $vivoTxt + ' · ' + (T 'Анимации: ') + $CurCaps.CurAnimScale + 'x · ' + $fTxt
        } else {
            $lblCaps.Text = T 'Подключите телефон и нажмите «Анализировать» для авто-определения частот матрицы.'
        }
    }
    & $refreshCapsLbl $caps
    $lay.Controls.Add($lblCaps, 0, 0)

    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.Dock = 'Fill'; $flow.AutoScroll = $true
    $lay.Controls.Add($flow, 0, 1)

    $maxHzText = if ($caps -and $caps.MaxHz -gt 0) {
        if ($caps.SupportsHighHz) { "Макс. частота матрицы ($($caps.MaxHz) Гц)  [Выше расход АКБ]" }
        else { "Макс. частота ($($caps.MaxHz) Гц — не требуется, только 60 Гц)" }
    } else {
        'Макс. частота экрана (по матрице устройства)  [Выше расход АКБ]'
    }
    $maxHzOn = (-not $caps) -or $caps.SupportsHighHz -or ($caps.MaxHz -eq 0)
    $feedNeeded = (-not $caps) -or ($caps.FeedActiveCount -gt 0)
    $feedText = if ($caps -and $caps.FeedPresentCount -eq 0) {
        'Убрать Breeno Feed / Minus Screen  [Не требуется: отсутствует]'
    } elseif ($caps -and $caps.FeedActiveCount -eq 0) {
        'Убрать Breeno Feed / Minus Screen  [Уже отключён]'
    } else {
        'Убрать Breeno Feed / Minus Screen  [Постоянно]'
    }

    foreach ($btnDef in @(
        @{ Text = 'Ускорить анимации (0.5x)  [Постоянно]'; Act = 'anim05'; Acc = $true; On = $true; Hint = 'Меняет window / transition / animator scale на 0.5x через settings global. Сохраняется после перезагрузки до смены вручную.' },
        @{ Text = 'Вернуть анимации (1.0x)  [Постоянно]'; Act = 'anim10'; Acc = $false; On = $true; Hint = 'Возвращает стандартную скорость анимаций Android (1.0x). Сохраняется после перезагрузки.' },
        @{ Text = $maxHzText; Act = 'maxhz'; Acc = $false; On = $maxHzOn; Hint = 'Фиксирует системную частоту экрана на потолке матрицы из dumpsys display (обычно 120–165 Гц). ВНИМАНИЕ: увеличивает расход АКБ по сравнению с LTPO. Игровые режимы выше потолка UI (например 185 Гц) прошивка открывает только внутри игр и не включает перезагрузкой или ADB без root.' },
        @{ Text = 'Вернуть Авто-герцовку (LTPO / рекомендуется для АКБ)  [Постоянно]'; Act = 'autohz'; Acc = $true; On = $true; Hint = 'Удаляет ручное переопределение min/peak_refresh_rate и возвращает заводскую адаптивную LTPO-герцовку (оптимальный баланс плавности и автономности). Сохраняется постоянно.' },
        @{ Text = 'Открыть 165 Armer в каталоге (165 / 185 Гц по приложениям без root)'; Act = 'arm165_catalog'; Acc = $true; On = $true; Hint = 'Ставит APK 165 Armer (tryptz/Force165hz-Oneplus-15-NoRoot): разблокирует 165 и 185 Гц (на OnePlus 16 PYB110) для выбранных программ без root через сервис oplusscreenmode. В настройках телефона лучше выбрать «Стандартная».' },
        @{ Text = $feedText; Act = 'feed_off'; Acc = $true; On = $feedNeeded; Hint = 'Отключает китайскую/фирменную ленту слева (Breeno Feed, OriginOS Minus Screen, Mi Minus Screen, Samsung Free) с точкой восстановления. Сохраняется постоянно, но может вернуться после крупного OTA.' },
        @{ Text = 'Включить Wi-Fi ADB (TCP 5555)  [До перезагрузки]'; Act = 'wifi_adb_on'; Acc = $true; On = $true; Hint = 'Открывает отладку по Wi-Fi (adb tcpip 5555 + adb connect). ДЕЙСТВУЕТ ТОЛЬКО ДО ПЕРЕЗАГРУЗКИ ТЕЛЕФОНА — после ребута нужно включить снова по кабелю.' },
        @{ Text = 'Открыть Параметры разработчика  [Однократно]'; Act = 'dev_menu'; Acc = $false; On = $true; Hint = 'Открывает системный экран Параметров разработчика на телефоне для ручных тумблеров (OEM Unlock, USB-отладка и т.п.).' },
        @{ Text = 'Открыть скрытое меню сети (*#*#4636#*#*)  [Однократно]'; Act = 'radio_menu'; Acc = $false; On = $true; Hint = 'Открывает инженерный экран RadioInfo (выбор NR/LTE/VoLTE, диагностика сети). На некоторых прошивках может быть заблокировано вендором.' }
    )) {
        $b = New-Object System.Windows.Forms.Button
        Style-ModalButton $b $btnDef.Text -Width 590 -Height 34 -Accent:$btnDef.Acc
        $b.TextAlign = 'MiddleLeft'
        $b.Padding = New-Object Windows.Forms.Padding((S 8), 0, (S 8), 0)
        $b.Margin = New-Object Windows.Forms.Padding(0, 0, 0, (S 6))
        $b.Enabled = $btnDef.On
        if (-not $btnDef.On) { $b.BackColor = $th.Panel; $b.ForeColor = $th.Muted }
        if ($btnDef.Hint -and (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue)) {
            Set-UiTooltip -Control $b -Text $btnDef.Hint
        }
        $actCode = $btnDef.Act
        $b.Add_Click({
            try {
                if ($actCode -eq 'arm165_catalog') {
                    Gui-CatalogDialog -InitialTag '165hz'
                    return
                }
                Invoke-DisplayTweaks -Action $actCode
                try { & $refreshCapsLbl (Get-DisplayCapabilities) } catch { }
                if (Get-Command -Name 'Gui-FillRestore' -ErrorAction SilentlyContinue) { Gui-FillRestore }
                if (Get-Command -Name 'Gui-UpdateJournal' -ErrorAction SilentlyContinue) { Gui-UpdateJournal }
            } catch { $null = Show-Msg $_.Exception.Message, (T 'Твики экрана'), 'OK', 'Warning' }
        }.GetNewClosure())
        $flow.Controls.Add($b)
    }
    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Set-UiTooltip {
    param(
        [Parameter(Mandatory = $true)][System.Windows.Forms.Control]$Control,
        [Parameter(Mandatory = $true)][string]$Text
    )
    if (-not $Control -or -not $Text) { return }
    try {
        if (-not $script:UiTooltipEntries) { $script:UiTooltipEntries = New-Object System.Collections.Generic.List[object] }
        if (-not $script:UiToolTip) {
            $tt = New-Object System.Windows.Forms.ToolTip
            $tt.InitialDelay = 260
            $tt.ReshowDelay = 120
            $tt.AutoPopDelay = 25000
            $tt.ShowAlways = $true
            $tt.OwnerDraw = $true
            $tt.Add_Popup({
                param($s, $e)
                try {
                    $txt = [string]$s.GetToolTip($e.AssociatedControl)
                    $f = New-UiFont -Size 8
                    $sz = [System.Windows.Forms.TextRenderer]::MeasureText($txt, $f, (New-Object Drawing.Size((S 420), 0)), [System.Windows.Forms.TextFormatFlags]::WordBreak)
                    $e.ToolTipSize = New-Object Drawing.Size(($sz.Width + (S 24)), ($sz.Height + (S 16)))
                } catch { }
            })
            $tt.Add_Draw({
                param($s, $e)
                $th = if ($script:Gui -and $script:Gui.Theme) { $script:Gui.Theme } else { Get-Theme 'light' }
                $bg = New-Object Drawing.SolidBrush($th.Panel)
                $ac = New-Object Drawing.SolidBrush($th.Accent)
                $bd = New-Object Drawing.Pen($th.Border)
                try {
                    $e.Graphics.FillRectangle($bg, $e.Bounds)
                    $e.Graphics.FillRectangle($ac, 0, 0, (S 3), $e.Bounds.Height)
                    $e.Graphics.DrawRectangle($bd, 0, 0, $e.Bounds.Width - 1, $e.Bounds.Height - 1)
                    $r = New-Object Drawing.Rectangle((S 12), (S 8), ($e.Bounds.Width - (S 20)), ($e.Bounds.Height - (S 16)))
                    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.ToolTipText, (New-UiFont -Size 8), $r, $th.Text, [System.Windows.Forms.TextFormatFlags]::WordBreak)
                } finally {
                    $bg.Dispose(); $ac.Dispose(); $bd.Dispose()
                }
            })
            $script:UiToolTip = $tt
        }
        $script:UiToolTip.SetToolTip($Control, (T $Text))
        $found = $false
        for ($i = 0; $i -lt $script:UiTooltipEntries.Count; $i++) {
            if ($script:UiTooltipEntries[$i].Control -eq $Control) {
                $script:UiTooltipEntries[$i].RuText = $Text
                $found = $true
                break
            }
        }
        if (-not $found) { [void]$script:UiTooltipEntries.Add([pscustomobject]@{ Control = $Control; RuText = $Text }) }
    } catch { }
}

function Update-UiTooltipsLanguage {
    try {
        if (-not $script:UiToolTip -or -not $script:UiTooltipEntries) { return }
        for ($i = 0; $i -lt $script:UiTooltipEntries.Count; $i++) {
            $ent = $script:UiTooltipEntries[$i]
            if ($ent -and $ent.Control -and -not $ent.Control.IsDisposed) {
                $script:UiToolTip.SetToolTip($ent.Control, (T ([string]$ent.RuText)))
            }
        }
    } catch { }
}

function Gui-SmartAdsDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Умная рекламорезка (сохранить Магазин / Браузер)' -Width 660 -Height 440 -MinW 540 -MinH 360
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 66))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 68))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $lbl = New-Object System.Windows.Forms.Label; $lbl.Dock = 'Fill'; $lbl.UseMnemonic = $false; $lbl.ForeColor = $th.TextDim
    $lbl.Text = (T 'Выключает системные рекламные флаги, рекламные SDK и маркетинговые каналы уведомлений для ColorOS, HyperOS, OriginOS (vivo), MagicOS (Honor) и Samsung, НЕ удаляя сам Магазин, Браузер и обновления.')
    $lay.Controls.Add($lbl, 0, 0)

    $opts = New-Object System.Windows.Forms.FlowLayoutPanel; $opts.Dock = 'Fill'
    $cCh = New-Object System.Windows.Forms.CheckBox; $cCh.Text = (T 'Заглушить маркетинговые каналы уведомлений (промо/горячее/акции)'); $cCh.Checked = $true; $cCh.AutoSize = $true; $cCh.Margin = New-Object Windows.Forms.Padding(0, (S 6), (S 16), 0)
    $cUi = New-Object System.Windows.Forms.CheckBox; $cUi.Text = (T 'Авто-переключение рекламных тумблеров на экране (UIAutomator, ~10с)'); $cUi.Checked = $false; $cUi.AutoSize = $true; $cUi.Margin = New-Object Windows.Forms.Padding(0, (S 6), 0, 0)
    $opts.Controls.AddRange(@($cCh, $cUi))
    $lay.Controls.Add($opts, 0, 1)

    $tb = New-Object System.Windows.Forms.TextBox; $tb.Multiline = $true; $tb.ReadOnly = $true; $tb.ScrollBars = 'Vertical'; $tb.Dock = 'Fill'
    $tb.BackColor = $th.Panel; $tb.ForeColor = $th.Text; $tb.Font = (New-UiFont -Size 8 -Mono)
    try {
        $ap = Get-SmartAdProfile
        $lines = @(
            (T 'Профиль: ') + $ap.Family + ' (' + $ap.RomName + ')'
            (T 'Системные флаги: ') + $ap.Flags.Count
            (T 'Безопасное откл. ad-SDK: ') + ($ap.PureAdPkgs -join ', ')
            (T 'Защита Магазина/Браузера (пуши): ') + ($ap.StorePkgs -join ', ')
            (T 'Доступные UI-экраны: ') + $ap.UiRecipes.Count
        )
        $tb.Text = ($lines -join "`r`n")
    } catch {
        $tb.Text = $_.Exception.Message
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add($tb)
    $lay.Controls.Add($wrap, 0, 2)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bRun = New-Object System.Windows.Forms.Button; Style-ModalButton $bRun 'Применить умную очистку' -Width 230 -Accent
    $bScan = New-Object System.Windows.Forms.Button; Style-ModalButton $bScan 'Проверить каналы' -Width 165
    $bot.Controls.AddRange(@($bClose, $bRun, $bScan))
    $lay.Controls.Add($bot, 0, 3)

    $bScan.Add_Click({
        try {
            $r = Invoke-SmartAdCleaner
            $tb.AppendText("`r`n---`r`n" + (T 'Найдено маркетинговых каналов: ') + $r.ChannelHits)
        } catch { $tb.Text = $_.Exception.Message }
    })
    $bRun.Add_Click({ $dlg.DialogResult = 'OK' })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $doCh = $cCh.Checked; $doUi = $cUi.Checked
        Gui-Run 'Умная рекламорезка' {
            [void](Invoke-SmartAdCleaner -Apply -MuteChannels:$doCh -UiAuto:$doUi)
            Gui-FillRestore
            Gui-UpdateJournal
        }
    }
    $dlg.Dispose()
}

function Gui-ShizukuDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Shizuku / Stellar — установка и запуск по ADB без root' -Width 580 -Height 360 -MinW 500 -MinH 300
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 4
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 34))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 86))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    $dlg.Controls.Add($lay)

    $chkStellar = New-Object System.Windows.Forms.CheckBox
    $chkStellar.UseMnemonic = $false; $chkStellar.AutoSize = $true; $chkStellar.Dock = 'Fill'
    $chkStellar.Text = (T 'Режим Stellar (расширенный форк Shizuku для Shark-en Temp-Root)')
    $lay.Controls.Add($chkStellar, 0, 0)

    $lbl = New-Object System.Windows.Forms.Label; $lbl.Dock = 'Fill'; $lbl.UseMnemonic = $false; $lbl.ForeColor = $th.TextDim
    $lbl.Text = (T 'Shizuku / Stellar позволяет приложениям (Canta, OwnDroid, Shark-en и др.) работать с системными правами ADB без root и без разблокировки загрузчика. Сброс сервера происходит только после перезагрузки телефона.')
    $lay.Controls.Add($lbl, 0, 1)

    $lblSt = New-Object System.Windows.Forms.Label; $lblSt.Dock = 'Fill'; $lblSt.UseMnemonic = $false; $lblSt.Font = (New-UiFont -Size 10 -Style Bold)
    $lay.Controls.Add($lblSt, 0, 2)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 95; $bClose.DialogResult = 'Cancel'
    $bStart = New-Object System.Windows.Forms.Button; Style-ModalButton $bStart 'Запустить (ADB)' -Width 155 -Accent
    $bInst  = New-Object System.Windows.Forms.Button; Style-ModalButton $bInst 'Скачать и установить' -Width 185
    $bOpen  = New-Object System.Windows.Forms.Button; Style-ModalButton $bOpen 'Открыть' -Width 95
    $bot.Controls.AddRange(@($bClose, $bStart, $bInst, $bOpen))
    $lay.Controls.Add($bot, 0, 3)

    $refreshSt = {
        try {
            $s = Get-ShizukuStatus -Stellar:$chkStellar.Checked
            $lblSt.Text = (T 'Статус на телефоне: ') + $s.Name + ' — ' + (T $s.StatusText)
            $lblSt.ForeColor = if ($s.Running) { $th.Ok } elseif ($s.Installed) { $th.Warn } else { $th.Muted }
            $bOpen.Enabled = $s.Installed
        } catch {
            $lblSt.Text = $_.Exception.Message
            $lblSt.ForeColor = $th.Bad
        }
    }
    $chkStellar.Add_CheckedChanged($refreshSt)
    & $refreshSt

    $bInst.Add_Click({ $isSt = $chkStellar.Checked; Gui-Run 'Установка Shizuku / Stellar' { [void](Invoke-ShizukuManage -Install -Stellar:$isSt); Gui-UpdateJournal }; & $refreshSt })
    $bStart.Add_Click({ $isSt = $chkStellar.Checked; Gui-Run 'Запуск Shizuku / Stellar' { [void](Invoke-ShizukuManage -Start -Stellar:$isSt); Gui-UpdateJournal }; & $refreshSt })
    $bOpen.Add_Click({ try { [void](Invoke-ShizukuManage -Open -Stellar:$chkStellar.Checked) } catch { } })

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-UnusedAppsDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Неиспользуемые приложения (когда запускались последний раз)' -Width 860 -Height 560 -MinW 680 -MinH 420
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 10))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 40))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $top = New-Object System.Windows.Forms.FlowLayoutPanel; $top.Dock = 'Fill'
    $cmbFlt = New-Object System.Windows.Forms.ComboBox; $cmbFlt.DropDownStyle = 'DropDownList'; $cmbFlt.Width = (S 280); $cmbFlt.FlatStyle = 'Flat'; $cmbFlt.BackColor = $th.Panel; $cmbFlt.ForeColor = $th.Text; $cmbFlt.Margin = New-Object Windows.Forms.Padding(0, (S 5), (S 8), 0)
    [void]$cmbFlt.Items.Add((T 'Все сторонние (сначала самые давние)'))
    [void]$cmbFlt.Items.Add((T 'Не открывались 30+ дней / Никогда'))
    [void]$cmbFlt.Items.Add((T 'Включая системные приложения с иконкой'))
    $cmbFlt.SelectedIndex = 0
    $bRef = New-Object System.Windows.Forms.Button; Style-ModalButton $bRef 'Обновить' -Width 110
    $lblCnt = New-Object System.Windows.Forms.Label; $lblCnt.AutoSize = $true; $lblCnt.ForeColor = $th.Muted; $lblCnt.Margin = New-Object Windows.Forms.Padding((S 8), (S 9), 0, 0)
    $top.Controls.AddRange(@($cmbFlt, $bRef, $lblCnt))
    $lay.Controls.Add($top, 0, 0)

    $grid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $grid
    $cPick = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn; $cPick.Name = 'Pick'; $cPick.HeaderText = ''; $cPick.FillWeight = 5
    [void]$grid.Columns.Add($cPick)
    foreach ($cd in @(@('Title', 'Приложение', 28), @('Package', 'Пакет', 28), @('LastUsed', 'Последний запуск', 24), @('Stats', 'Время / Запусков', 15))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn; $c.Name = $cd[0]; $c.HeaderText = (T $cd[1]); $c.FillWeight = $cd[2]; $c.ReadOnly = $true
        [void]$grid.Columns.Add($c)
    }
    $wrap = New-Object System.Windows.Forms.Panel; $wrap.Dock = 'Fill'; $wrap.Padding = New-Object Windows.Forms.Padding(1); $wrap.BackColor = $th.Border
    $wrap.Controls.Add((New-DarkScrollHost -Control $grid -Theme $th -BackRole 'panel'))
    $lay.Controls.Add($wrap, 0, 1)

    $fillUsage = {
        $grid.Rows.Clear()
        try {
            $mode = $cmbFlt.SelectedIndex
            $days = if ($mode -eq 1) { 30 } else { 0 }
            $incSys = ($mode -eq 2)
            $items = @(Get-AppUsageStats -MinDaysUnused $days -IncludeSystem:$incSys)
            foreach ($u in $items) {
                $idx = $grid.Rows.Add($false, $u.Title, $u.Package, $u.LastUsedText, ($u.TotalTime + ' / ' + $u.LaunchCount))
                $grid.Rows[$idx].Tag = $u
                if ($u.DaysUnused -ge 9999) { $grid.Rows[$idx].Cells['LastUsed'].Style.ForeColor = $th.Warn }
                elseif ($u.DaysUnused -ge 30) { $grid.Rows[$idx].Cells['LastUsed'].Style.ForeColor = $th.Info }
            }
            $lblCnt.Text = (T 'Показано: ') + $grid.Rows.Count
        } catch {
            $null = Show-Msg $_.Exception.Message, (T 'Статистика запуска'), 'OK', 'Warning'
        }
    }
    $cmbFlt.Add_SelectedIndexChanged($fillUsage)
    $bRef.Add_Click($fillUsage)
    & $fillUsage

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bClean = New-Object System.Windows.Forms.Button; Style-ModalButton $bClean 'Удалить / отключить выбранные' -Width 255 -Accent
    $bot.Controls.AddRange(@($bClose, $bClean))
    $lay.Controls.Add($bot, 0, 3 - 1)

    $bClean.Add_Click({
        $picked = @()
        foreach ($r in $grid.Rows) { if ($r.Cells['Pick'].Value -eq $true -and $r.Tag) { $picked += $r.Tag } }
        if ($picked.Count -eq 0) { return }
        $ans = Show-Msg ((T 'Удалить/отключить выбранных приложений: ') + $picked.Count + (T '? Для сторонних APK сохранится резервная копия в data\apk-backup\ и создастся точка восстановления.')), (T 'Очистка неиспользуемых'), 'YesNo', 'Question'
        if ($ans -eq 'Yes') {
            $dlg.Tag = $picked
            $dlg.DialogResult = 'OK'
        }
    })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK' -and $dlg.Tag) {
        $targets = @($dlg.Tag)
        Gui-Run 'Удаление неиспользуемых приложений' {
            $steps = @()
            foreach ($u in $targets) {
                $steps += [pscustomobject]@{
                    Package = $u.Package
                    Action  = $u.ActionHint
                    Name    = $u.Title
                    Note    = ('не использовалось: ' + $u.LastUsedText)
                }
            }
            if ($steps.Count -gt 0) {
                Invoke-DebloatPlan -Steps $steps -Apply -Yes -Reason 'unused-clean'
                $script:ScanRows = Invoke-Scan -Quiet
                Gui-FillCleanup; Gui-FillOverview; Gui-FillRestore; Gui-UpdateJournal
            }
        }
    }
    $dlg.Dispose()
}

function Gui-RomGuideDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Прошивки, кастомные ROM и гайд установки (Этап 1 -> Этап 2)' -Width 920 -Height 690 -MinW 740 -MinH 540
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 5
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 36)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 32)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 32)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    $dlg.Controls.Add($lay)

    $lblHead = New-Object System.Windows.Forms.Label; $lblHead.Dock = 'Fill'; $lblHead.UseMnemonic = $false; $lblHead.ForeColor = $th.Text
    $lay.Controls.Add($lblHead, 0, 0)

    $gbRoms = New-Object System.Windows.Forms.GroupBox; $gbRoms.Dock = 'Fill'; $gbRoms.Text = (T 'Найденные кастомные прошивки и порталы (двойной клик — открыть ссылку)'); $gbRoms.ForeColor = $th.Text; $gbRoms.BackColor = $th.Panel
    $romGrid = New-Object System.Windows.Forms.DataGridView
    Style-ModalGrid -Grid $romGrid
    foreach ($cd in @(@('Source', 'Источник', 22), @('Title', 'Прошивка / Репозиторий', 34), @('Note', 'Описание / Примечание', 44))) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn; $c.Name = $cd[0]; $c.HeaderText = (T $cd[1]); $c.FillWeight = $cd[2]; $c.ReadOnly = $true
        [void]$romGrid.Columns.Add($c)
    }
    $romWrap = New-Object System.Windows.Forms.Panel; $romWrap.Dock = 'Fill'; $romWrap.Padding = New-Object Windows.Forms.Padding((S 4))
    $romWrap.Controls.Add((New-DarkScrollHost -Control $romGrid -Theme $th -BackRole 'panel'))
    $gbRoms.Controls.Add($romWrap)
    $lay.Controls.Add($gbRoms, 0, 1)

    $gb1 = New-Object System.Windows.Forms.GroupBox; $gb1.Dock = 'Fill'; $gb1.Text = (T 'Этап 1: Разблокировка загрузчика (обязательно перед прошивкой)'); $gb1.ForeColor = $th.Text; $gb1.BackColor = $th.Panel
    $txt1 = New-Object System.Windows.Forms.TextBox; $txt1.Multiline = $true; $txt1.ReadOnly = $true; $txt1.ScrollBars = 'Vertical'; $txt1.Dock = 'Fill'; $txt1.BackColor = $th.Panel; $txt1.ForeColor = $th.Text; $txt1.BorderStyle = 'None'
    $gb1.Controls.Add($txt1)
    $lay.Controls.Add($gb1, 0, 2)

    $gb2 = New-Object System.Windows.Forms.GroupBox; $gb2.Dock = 'Fill'; $gb2.Text = (T 'Этап 2: Пошаговая установка кастомной прошивки (ПОСЛЕ разблокировки)'); $gb2.ForeColor = $th.Text; $gb2.BackColor = $th.Panel
    $txt2 = New-Object System.Windows.Forms.TextBox; $txt2.Multiline = $true; $txt2.ReadOnly = $true; $txt2.ScrollBars = 'Vertical'; $txt2.Dock = 'Fill'; $txt2.BackColor = $th.Panel; $txt2.ForeColor = $th.Text; $txt2.BorderStyle = 'None'
    $gb2.Controls.Add($txt2)
    $lay.Controls.Add($gb2, 0, 3)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 90; $bClose.DialogResult = 'Cancel'
    $bOpenRom = New-Object System.Windows.Forms.Button; Style-ModalButton $bOpenRom 'Открыть ROM' -Width 125 -Accent
    $bFlashUrl = New-Object System.Windows.Forms.Button; Style-ModalButton $bFlashUrl '2. Гайд ROM' -Width 115
    $bUnlockUrl = New-Object System.Windows.Forms.Button; Style-ModalButton $bUnlockUrl '1. Unlock' -Width 105
    $bPrep = New-Object System.Windows.Forms.Button; Style-ModalButton $bPrep 'Unlock / ARB' -Width 115
    $bAiRom = New-Object System.Windows.Forms.Button; Style-ModalButton $bAiRom 'Промпт для ИИ' -Width 130
    $bCheckRom = New-Object System.Windows.Forms.Button; Style-ModalButton $bCheckRom 'Найти прошивки' -Width 145
    $bot.Controls.AddRange(@($bClose, $bOpenRom, $bFlashUrl, $bUnlockUrl, $bPrep, $bAiRom, $bCheckRom))
    $lay.Controls.Add($bot, 0, 4)

    $script:RomFlowUrls = @{ Unlock = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'; Flash = 'https://wiki.lineageos.org/devices/' }
    $script:LastFoundRoms = $null
    $fillRomsGrid = {
        param($Res)
        $romGrid.Rows.Clear()
        $script:LastFoundRoms = $Res
        if ($Res -and @($Res.Items).Count -gt 0) {
            foreach ($rm in $Res.Items) {
                $rIdx = $romGrid.Rows.Add($rm.Source, $rm.Title, $rm.Note)
                $romGrid.Rows[$rIdx].Tag = $rm.Url
                if ($rm.Source -match 'Official|GitHub') { $romGrid.Rows[$rIdx].Cells['Source'].Style.ForeColor = $th.Ok }
            }
        }
    }
    $loadFlow = {
        param([switch]$SkipNet)
        try {
            if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
            $fl = Get-RomFlashFlow
            $p = $fl.Unlock.Profile
            $stateTxt = if ($fl.IsUnlocked) { T 'РАЗБЛОКИРОВАН' } elseif ($fl.UnlockBlocked) { T 'ЗАКРЫТ ПРОИЗВОДИТЕЛЕМ' } else { T 'ЗАБЛОКИРОВАН' }
            $oemRomTxt = if ($fl.Unlock.OemAllowed) { $fl.Unlock.OemAllowed } else { (T 'н/д') }
            $lblHead.Text = ($p.Family + ' ' + $p.Model + ' (' + $p.Device + ') · ' + $p.RomName + ' | ' + (T 'Загрузчик: ') + $stateTxt + ' | OEM Unlock: ' + $oemRomTxt)
            $txt1.Text = (($fl.UnlockSteps | ForEach-Object { T $_ }) -join "`r`n`r`n")
            $txt2.Text = (($fl.FlashSteps | ForEach-Object { T $_ }) -join "`r`n`r`n")
            $script:RomFlowUrls.Unlock = $fl.UnlockUrl
            $script:RomFlowUrls.Flash = $fl.FlashUrl
            $bFlashUrl.Enabled = (-not $fl.UnlockBlocked)
            $roms = Find-CustomRomCandidates -Profile $p -SkipNetwork:$SkipNet
            & $fillRomsGrid $roms
        } catch {
            $lblHead.Text = $_.Exception.Message
        }
    }
    & $loadFlow -SkipNet
    $dlg.Add_Shown({ & $loadFlow })

    $openSelectedRom = {
        if ($romGrid.SelectedRows.Count -gt 0 -and $romGrid.SelectedRows[0].Tag) {
            try { Start-Process -FilePath ([string]$romGrid.SelectedRows[0].Tag) } catch { }
        } elseif ($script:RomFlowUrls.Flash) {
            try { Start-Process -FilePath $script:RomFlowUrls.Flash } catch { }
        }
    }
    $romGrid.Add_CellDoubleClick($openSelectedRom)
    $bOpenRom.Add_Click($openSelectedRom)
    $bUnlockUrl.Add_Click({ try { Start-Process -FilePath $script:RomFlowUrls.Unlock } catch { } })
    $bFlashUrl.Add_Click({ try { Start-Process -FilePath $script:RomFlowUrls.Flash } catch { } })
    $bPrep.Add_Click({ Gui-UnlockPrepDialog; & $loadFlow })
    $bCheckRom.Add_Click({ & $loadFlow })
    $bAiRom.Add_Click({
        try {
            if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
            $pr = Get-AiUnlockPrompt -CustomRoms $script:LastFoundRoms
            $okClip = if (Get-Command -Name 'Copy-TextToClipboard' -ErrorAction SilentlyContinue) { Copy-TextToClipboard -Text $pr } else {
                try { [Windows.Forms.Clipboard]::SetDataObject($pr, $true, 8, 50); $true } catch { $false }
            }
            if (-not $okClip) { throw (T 'Не удалось записать промпт в буфер обмена Windows.') }
            $null = Show-Msg (T 'Промпт с параметрами вашего телефона скопирован в буфер обмена! Вставьте его (Ctrl+V) в ChatGPT / Gemini / Claude / DeepSeek.'), (T 'Промпт для ИИ'), 'OK', 'Information'
        } catch { $null = Show-Msg $_.Exception.Message, (T 'Промпт для ИИ'), 'OK', 'Warning' }
    })

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-CnPushBoostDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'CN Пуш-буст и анти-заморозка уведомлений (без root)' -Width 740 -Height 565 -MinW 620 -MinH 460
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 7
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 30))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 30))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 30))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 30))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 34))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $info = New-Object System.Windows.Forms.TextBox
    $info.Multiline = $true; $info.ReadOnly = $true; $info.ScrollBars = 'Vertical'; $info.Dock = 'Fill'
    $info.BackColor = $th.Panel; $info.ForeColor = $th.Text; $info.BorderStyle = 'FixedSingle'
    $info.Text = ((T 'Что делает Пуш-буст без root (взамен CrossProfileTestApp + ADB AppControl + oppo_script):') + "`r`n" +
        (T '• Добавляет GMS/Play/Google Поиск и установленные сторонние программы в Doze whitelist и разрешает RUN_ANY_IN_BACKGROUND + RUN_IN_BACKGROUND + WAKE_LOCK [Постоянно].') + "`r`n" +
        (T '• Выключает агрессивное убийство дочерних процессов (settings_enable_monitor_phantom_procs=0) и заморозку кеша (use_freezer=false) [Постоянно, проверить после OTA].') + "`r`n" +
        (T '• Для vivo OriginOS умеет добавлять важные приложения или все сторонние в белый список AOD (allow_notification_applist_v3) [Постоянно].') + "`r`n" +
        (T '• Работает без установки сторонних мостов и без смены языка на английский, с точкой восстановления.') + "`r`n`r`n" +
        (T 'ВАЖНЫЕ РУЧНЫЕ ПРОВЕРКИ НА CN COLOROS / ORIGINOS:') + "`r`n" +
        (T '1. Если приложения переносились КЛОНИРОВАНИЕМ (Clone Phone), FCM-пуши часто ломаются — переустановите проблемные банки/мессенджеры с нуля.') + "`r`n" +
        (T '2. В телефоне: Автозапуск = вкл, Связанный запуск = вкл, повесьте «замочек» в недавних (для OriginOS также выключите «Оптимизацию режима ожидания во сне»).') + "`r`n" +
        (T '3. Gmail: Настройки -> аккаунт -> «Уведомления о входящих» -> «Уведомлять о каждом сообщении = вкл» (иначе писем не будет!).'))
    $lay.Controls.Add($info, 0, 0)

    $chkGms = New-Object System.Windows.Forms.CheckBox
    $chkGms.Text = (T 'Разрешить фон GMS (Play Store, GSF, Поиск, Gmail, Android Auto)')
    $chkGms.Checked = $true; $chkGms.AutoSize = $true; $chkGms.ForeColor = $th.Text
    $lay.Controls.Add($chkGms, 0, 1)

    $chkAllThird = New-Object System.Windows.Forms.CheckBox
    $chkAllThird.Text = (T 'Разрешить фон всем сторонним приложениям (-3) [как oppo_script.bat]')
    $chkAllThird.Checked = $true; $chkAllThird.AutoSize = $true; $chkAllThird.ForeColor = $th.Text
    $lay.Controls.Add($chkAllThird, 0, 2)

    $chkFreezer = New-Object System.Windows.Forms.CheckBox
    $chkFreezer.Text = (T 'Отключить заморозку кешированных приложений (use_freezer=false) и phantom_procs=0')
    $chkFreezer.Checked = $true; $chkFreezer.AutoSize = $true; $chkFreezer.ForeColor = $th.Text
    $lay.Controls.Add($chkFreezer, 0, 3)

    if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
    if (-not $script:DeviceProfile -and $script:Serial) { try { $script:DeviceProfile = Get-DeviceProfile } catch { } }
    $isVivoProf = ($script:DeviceProfile -and ($script:DeviceProfile.IsVivo -or $script:DeviceProfile.Family -eq 'vivo / iQOO'))
    $chkAod = New-Object System.Windows.Forms.CheckBox
    $chkAod.Text = (T 'OriginOS: добавить приложения в белый список иконок AOD (allow_notification_applist_v3)')
    $chkAod.Checked = [bool]$isVivoProf; $chkAod.Enabled = [bool]$isVivoProf; $chkAod.AutoSize = $true; $chkAod.ForeColor = $th.Text
    $lay.Controls.Add($chkAod, 0, 4)

    $aodRow = New-Object System.Windows.Forms.FlowLayoutPanel; $aodRow.Dock = 'Fill'; $aodRow.WrapContents = $false
    $lblAodMode = New-Object System.Windows.Forms.Label; $lblAodMode.Text = (T 'Режим AOD-списка:'); $lblAodMode.AutoSize = $true; $lblAodMode.ForeColor = $th.Muted; $lblAodMode.Margin = New-Object Windows.Forms.Padding(0, (S 7), (S 8), 0)
    $cmbAodMode = New-Object System.Windows.Forms.ComboBox; $cmbAodMode.DropDownStyle = 'DropDownList'; $cmbAodMode.FlatStyle = 'Flat'; $cmbAodMode.Width = (S 320)
    $cmbAodMode.BackColor = $th.Panel; $cmbAodMode.ForeColor = $th.Text
    [void]$cmbAodMode.Items.Add((T 'Только важные приложения (рекомендуется)'))
    [void]$cmbAodMode.Items.Add((T 'Все сторонние (-3)'))
    $cmbAodMode.SelectedIndex = 0
    $cmbAodMode.Enabled = [bool]($isVivoProf -and $chkAod.Checked)
    if (Get-Command -Name 'Initialize-ThemedCombo' -ErrorAction SilentlyContinue) { Initialize-ThemedCombo $cmbAodMode }
    $chkAod.Add_CheckedChanged({ $cmbAodMode.Enabled = ($chkAod.Enabled -and $chkAod.Checked) })
    $aodRow.Controls.AddRange(@($lblAodMode, $cmbAodMode))
    $lay.Controls.Add($aodRow, 0, 5)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bApply = New-Object System.Windows.Forms.Button; Style-ModalButton $bApply 'Применить Пуш-буст' -Width 185 -Accent
    $bDry = New-Object System.Windows.Forms.Button; Style-ModalButton $bDry 'Проверить статус' -Width 155
    $bot.Controls.AddRange(@($bClose, $bApply, $bDry))
    $lay.Controls.Add($bot, 0, 6)

    if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
        Set-UiTooltip -Control $chkGms -Text '[Без root · с откатом] Добавляет GMS, GSF, Play Store, Google Поиск, Gmail и Android Auto в Doze whitelist и разрешает фон/WAKE_LOCK.'
        Set-UiTooltip -Control $chkAllThird -Text '[Без root · с откатом] Добавляет все установленные сторонние приложения (-3) в Doze whitelist и разрешает фон/WAKE_LOCK. Увеличивает расход заряда, если их много.'
        Set-UiTooltip -Control $chkFreezer -Text '[Без root · с откатом] Выключает заморозку кэшированных приложений (use_freezer=false) и мониторинг дочерних процессов (phantom_procs=0).'
        Set-UiTooltip -Control $chkAod -Text '[Без root · с откатом] Только для vivo OriginOS: добавляет выбранные приложения в белый список иконок AOD.'
    }

    $script:PushAct = ''
    $bDry.Add_Click({ $script:PushAct = 'check'; $dlg.DialogResult = 'OK' })
    $bApply.Add_Click({
        if (-not $chkGms.Checked -and -not $chkAllThird.Checked -and -not $chkFreezer.Checked -and -not ($chkAod.Checked -and $chkAod.Enabled)) {
            Show-Msg 'Выберите хотя бы один пункт для применения.', 'CN Пуш-буст', 'OK', 'Information' | Out-Null
            return
        }
        $script:PushAct = 'apply'
        $dlg.DialogResult = 'OK'
    })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $incGms = [bool]$chkGms.Checked
        $incThird = [bool]$chkAllThird.Checked
        $gmsOnly = (-not $incThird)
        $noGms = (-not $incGms)
        $thirdOnly = (-not $incGms -and $incThird)
        $noFrz = (-not $chkFreezer.Checked)
        $doAod = [bool]($chkAod.Checked -and $chkAod.Enabled)
        $aodMode = if ($cmbAodMode.SelectedIndex -eq 1) { 'all' } else { 'important' }
        $doApply = ($script:PushAct -eq 'apply')
        Gui-Run 'CN Пуш-буст' {
            Invoke-CnPushBoost -Apply:$doApply -GmsOnly:$gmsOnly -ThirdOnly:$thirdOnly -NoGms:$noGms -NoFreezer:$noFrz -AodWhitelist:$doAod -AodMode $aodMode
            if ($doApply) { Gui-FillRestore; Gui-UpdateJournal }
        }
    }
    $dlg.Dispose()
}

function Gui-BatteryOptimizeDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Экономия заряда и советы (без root)' -Width 760 -Height 600 -MinW 640 -MinH 480
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 10
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    for ($ri = 0; $ri -lt 8; $ri++) {
        [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 28))))
    }
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    if (Get-Command -Name 'Sync-SelectedDeviceFromBox' -ErrorAction SilentlyContinue) { Sync-SelectedDeviceFromBox }
    $rep = $null
    if ($script:Serial) {
        try { $rep = Get-BatteryOptimizationReport } catch { $rep = $null }
    }

    $info = New-Object System.Windows.Forms.TextBox
    $info.Multiline = $true; $info.ReadOnly = $true; $info.ScrollBars = 'Vertical'; $info.Dock = 'Fill'
    $info.BackColor = $th.Panel; $info.ForeColor = $th.Text; $info.BorderStyle = 'FixedSingle'
    if ($rep) {
        $fmtV = { param([string]$v) if (-not $v -or $v -eq 'null') { return (T 'не задано') } else { return $v } }
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.AppendLine((T 'Текущее состояние (реальные ключи устройства):') + ' ' + $rep.Profile.Model)
        [void]$sb.AppendLine((T '• Поиск Wi-Fi / BLE в фоне: ') + (& $fmtV $rep.WifiScan) + ' / ' + (& $fmtV $rep.BleScan))
        [void]$sb.AppendLine((T '• Мобильные данные на Wi-Fi: ') + (& $fmtV $rep.MobileDataOn) + (T ' · Адаптивная батарея: ') + (& $fmtV $rep.AdaptiveBattery))
        $frzGui = if ($rep.UseFreezer -and $rep.UseFreezer -ne 'null') { $rep.UseFreezer } elseif ($rep.CachedAppsFreezer -and $rep.CachedAppsFreezer -ne 'null') { 'cached_apps_freezer=' + $rep.CachedAppsFreezer } else { (T 'не задано') }
        [void]$sb.AppendLine((T '• Сетевые рекомендации: ') + (& $fmtV $rep.NetworkRecs) + (T ' · Заморозка кэша (use_freezer): ') + $frzGui)
        $toTxt = if ($rep.TimeoutMs -gt 0) { ([string][math]::Round($rep.TimeoutMs / 1000)) + (T ' с') } else { (T 'не задано') }
        [void]$sb.AppendLine((T '• Экран: min/peak Гц = ') + (& $fmtV $rep.MinHz) + ' / ' + (& $fmtV $rep.PeakHz) + (T ' · таймаут = ') + $toTxt + (T ' · автояркость = ') + (& $fmtV $rep.AutoBrightness))
        [void]$sb.AppendLine((T '• Doze whitelist (user): ') + $rep.UserIdleCount + (T ' · Ограничено (appops / bucket): ') + $rep.RestrictedOps + ' / ' + $rep.BucketRestricted)
        if ($rep.TopUsage -and $rep.TopUsage.Count -gt 0) {
            [void]$sb.AppendLine('')
            [void]$sb.AppendLine((T 'Топ-3 по оценке расхода (Estimated power use, не амперметр):'))
            foreach ($u in $rep.TopUsage) {
                [void]$sb.AppendLine(('  - {0:N1} mAh  {1}' -f $u.Mah, $u.Package))
            }
        }
        $tips = @(Get-BatterySavingTips -Report $rep)
        if ($tips.Count -gt 0) {
            [void]$sb.AppendLine('')
            [void]$sb.AppendLine((T 'Советы по экономии заряда:'))
            foreach ($tip in $tips) { [void]$sb.AppendLine('• ' + (T $tip)) }
        }
        $info.Text = $sb.ToString()
    } else {
        $info.Text = (T 'Устройство не выбрано или данные недоступны. Подключите телефон и нажмите «Обновить» или «Проверить в консоли».')
    }
    $lay.Controls.Add($info, 0, 0)

    $chkWifi = New-Object System.Windows.Forms.CheckBox; $chkWifi.Text = (T 'Отключить постоянный фоновый поиск Wi-Fi (wifi_scan_always_enabled = 0)'); $chkWifi.Checked = $true; $chkWifi.AutoSize = $true; $chkWifi.ForeColor = $th.Text
    $chkBle = New-Object System.Windows.Forms.CheckBox; $chkBle.Text = (T 'Отключить постоянный фоновый поиск BLE / Bluetooth (ble_scan_always_enabled = 0)'); $chkBle.Checked = $true; $chkBle.AutoSize = $true; $chkBle.ForeColor = $th.Text
    $chkData = New-Object System.Windows.Forms.CheckBox; $chkData.Text = (T 'Не держать мобильные данные активными при Wi-Fi (mobile_data_always_on = 0)'); $chkData.Checked = $true; $chkData.AutoSize = $true; $chkData.ForeColor = $th.Text
    $chkNetRec = New-Object System.Windows.Forms.CheckBox; $chkNetRec.Text = (T 'Отключить фоновые сетевые рекомендации (network_recommendations_enabled = 0)'); $chkNetRec.Checked = $true; $chkNetRec.AutoSize = $true; $chkNetRec.ForeColor = $th.Text
    $chkAdapt = New-Object System.Windows.Forms.CheckBox; $chkAdapt.Text = (T 'Включить адаптивный режим батареи (adaptive_battery_management_enabled = 1)'); $chkAdapt.Checked = $true; $chkAdapt.AutoSize = $true; $chkAdapt.ForeColor = $th.Text
    $chkFreeze = New-Object System.Windows.Forms.CheckBox; $chkFreeze.Text = (T 'Включить заморозку кэшированных приложений (use_freezer = true) [может задерживать пуши на CN]'); $chkFreeze.Checked = $false; $chkFreeze.AutoSize = $true; $chkFreeze.ForeColor = $th.Text
    $chkTo60 = New-Object System.Windows.Forms.CheckBox; $chkTo60.Text = (T 'Снизить таймаут экрана до 60 с (screen_off_timeout = 60000, если сейчас больше)'); $chkTo60.Checked = $false; $chkTo60.AutoSize = $true; $chkTo60.ForeColor = $th.Text
    $chkAutoHz = New-Object System.Windows.Forms.CheckBox; $chkAutoHz.Text = (T 'Вернуть адаптивную частоту экрана LTPO (сбросить min_refresh_rate)'); $chkAutoHz.Checked = [bool]($rep -and $rep.MinHzNum -ge 90); $chkAutoHz.AutoSize = $true; $chkAutoHz.ForeColor = $th.Text

    $lay.Controls.Add($chkWifi, 0, 1)
    $lay.Controls.Add($chkBle, 0, 2)
    $lay.Controls.Add($chkData, 0, 3)
    $lay.Controls.Add($chkNetRec, 0, 4)
    $lay.Controls.Add($chkAdapt, 0, 5)
    $lay.Controls.Add($chkFreeze, 0, 6)
    $lay.Controls.Add($chkTo60, 0, 7)
    $lay.Controls.Add($chkAutoHz, 0, 8)

    if (Get-Command -Name 'Set-UiTooltip' -ErrorAction SilentlyContinue) {
        Set-UiTooltip -Control $chkWifi -Text '[Без root · с откатом] Отключает скрытое сканирование Wi-Fi сетей для геолокации в простое.'
        Set-UiTooltip -Control $chkBle -Text '[Без root · с откатом] Отключает фоновое сканирование Bluetooth-маячков. Не отключает наушники и часы.'
        Set-UiTooltip -Control $chkData -Text '[Без root · с откатом] Экономит модем при подключённом Wi-Fi. Переключение на LTE/5G при выходе из Wi-Fi может занять на ~0.5–1 с больше.'
        Set-UiTooltip -Control $chkNetRec -Text '[Без root · с откатом] Отключает фоновый подбор/рекомендации открытых сетей.'
        Set-UiTooltip -Control $chkAdapt -Text '[Без root · с откатом] Включает Android Adaptive Battery (поддерживается не всеми CN-сборками; статус проверяется после записи).'
        Set-UiTooltip -Control $chkFreeze -Text '[Без root · с откатом] Включает системную заморозку кэша (use_freezer=true). Экономит заряд, но на CN-прошивках может задерживать пуши.'
        Set-UiTooltip -Control $chkTo60 -Text '[Без root · с откатом] Уменьшает время свечения экрана при простое до 60 секунд.'
        Set-UiTooltip -Control $chkAutoHz -Text '[Без root · с откатом] Удаляет принудительный system/min_refresh_rate, возвращая экономичную адаптивную частоту (LTPO).'
    }

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bApply = New-Object System.Windows.Forms.Button; Style-ModalButton $bApply 'Применить выбранное' -Width 195 -Accent
    $bCheck = New-Object System.Windows.Forms.Button; Style-ModalButton $bCheck 'Проверить в консоли' -Width 170
    $bot.Controls.AddRange(@($bClose, $bApply, $bCheck))
    $lay.Controls.Add($bot, 0, 9)

    $script:BatOptAct = ''
    $bCheck.Add_Click({ $script:BatOptAct = 'check'; $dlg.DialogResult = 'OK' })
    $bApply.Add_Click({ $script:BatOptAct = 'apply'; $dlg.DialogResult = 'OK' })

    if ($dlg.ShowDialog($script:Gui.Form) -eq 'OK') {
        $doApply = ($script:BatOptAct -eq 'apply')
        $wOff = [bool]$chkWifi.Checked
        $bOff = [bool]$chkBle.Checked
        $dOff = [bool]$chkData.Checked
        $nOff = [bool]$chkNetRec.Checked
        $adOn = [bool]$chkAdapt.Checked
        $frzOn = [bool]$chkFreeze.Checked
        $t60 = [bool]$chkTo60.Checked
        $autoHz = [bool]$chkAutoHz.Checked
        Gui-Run 'Экономия заряда' {
            Invoke-BatteryOptimize -Apply:$doApply -WifiScanOff:$wOff -BleScanOff:$bOff -MobileDataOff:$dOff -NetRecOff:$nOff -AdaptiveBattery:$adOn -FreezeCached:$frzOn -Timeout60:$t60 -AutoRefresh:$autoHz
            if ($doApply) { Gui-FillRestore; Gui-UpdateJournal }
        }
    }
    $dlg.Dispose()
}

function Gui-VivoQuickScreensDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'vivo OriginOS: быстрые экраны настроек и подсказки' -Width 680 -Height 460 -MinW 560 -MinH 380
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $btnFlow = New-Object System.Windows.Forms.FlowLayoutPanel
    $btnFlow.Dock = 'Top'; $btnFlow.WrapContents = $true; $btnFlow.AutoSize = $true; $btnFlow.AutoSizeMode = 'GrowAndShrink'
    $screens = @(
        @{ Text = 'Автозапуск и Связанный запуск'; Act = 'autostart'; Acc = $true }
        @{ Text = 'Батарея и режим ожидания во сне'; Act = 'battery'; Acc = $true }
        @{ Text = 'NFC-оплата (Mir Pay / SberPay)'; Act = 'nfc'; Acc = $false }
        @{ Text = 'Приложения по умолчанию'; Act = 'defaults'; Acc = $false }
        @{ Text = 'Настройки дисплея и AOD'; Act = 'aod'; Acc = $false }
        @{ Text = 'Выдать WRITE_SECURE_SETTINGS для SetEdit'; Act = 'setedit'; Acc = $false }
    )
    foreach ($sc in $screens) {
        $b = New-Object System.Windows.Forms.Button
        Style-ModalButton $b $sc.Text -Width 305 -Height 36 -Accent:$sc.Acc
        $b.Margin = New-Object Windows.Forms.Padding(0, 0, (S 8), (S 8))
        $actCopy = $sc.Act
        $b.Add_Click({
            Gui-Run 'Экран OriginOS' { Invoke-VivoQuickScreen -Action $actCopy }
        }.GetNewClosure())
        $btnFlow.Controls.Add($b)
    }
    $lay.Controls.Add($btnFlow, 0, 0)

    $info = New-Object System.Windows.Forms.TextBox
    $info.Multiline = $true; $info.ReadOnly = $true; $info.ScrollBars = 'Vertical'; $info.Dock = 'Fill'
    $info.BackColor = $th.Panel; $info.ForeColor = $th.Text; $info.BorderStyle = 'FixedSingle'
    $info.Text = ((T 'Чеклист стабильных пушей и оплаты на CN vivo OriginOS:') + "`r`n" +
        (T '1. Автозапуск и Связанный запуск: включите для мессенджеров, банков, часов и умного дома.') + "`r`n" +
        (T '2. Батарея приложения: выберите «Высокое фоновое энергопотребление».') + "`r`n" +
        (T '3. Управление энергосбережением: выключите «Оптимизацию режима ожидания во сне».') + "`r`n" +
        (T '4. В меню недавних потяните карточку мессенджера вниз и поставьте замочек.') + "`r`n" +
        (T '5. Для иконок на выключенном экране используйте «CN Пуш-буст» (режим «Только важные») или SetEdit (allow_notification_applist_v3).'))
    $lay.Controls.Add($info, 0, 1)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 100; $bClose.DialogResult = 'Cancel'
    $bot.Controls.Add($bClose)
    $lay.Controls.Add($bot, 0, 2)

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-ColorGoogleDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'ColorGoogle — кнопка Search на Gemini / Google (ColorOS CN)' -Width 720 -Height 510 -MinW 600 -MinH 420
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    $dlg.Controls.Add($lay)

    $lblStat = New-Object System.Windows.Forms.Label
    $lblStat.Dock = 'Fill'; $lblStat.UseMnemonic = $false; $lblStat.Font = (New-UiFont -Size 9 -Style Bold); $lblStat.ForeColor = $th.Accent
    $lblStat.Text = (T 'Проверяю статус ColorGoogle на подключённом устройстве...')
    $lay.Controls.Add($lblStat, 0, 0)

    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Multiline = $true; $txt.ReadOnly = $true; $txt.ScrollBars = 'Vertical'; $txt.Dock = 'Fill'
    $txt.BackColor = $th.Panel; $txt.ForeColor = $th.Text; $txt.BorderStyle = 'FixedSingle'
    $txt.Text = (
        (T 'Что делает ColorGoogle (для китайских прошивок ColorOS 16/17 — OnePlus / OPPO / realme CN):') + "`r`n" +
        (T '• Перехватывает кнопку «Search» над нижним рядом иконок рабочего стола и открывает Google Gemini или Google Search вместо китайского поиска HeyTap.') + "`r`n" +
        (T '• Оригинал с открытым кодом: https://github.com/joeyandu/ColorGoogle (плюс совместимо с 4PDA-сборкой ColorGoogle-16.3.0-Gemini-Search.apk).') + "`r`n`r`n" +
        (T 'Пошаговая настройка:') + "`r`n" +
        (T '1. Установите Google Gemini (или Google) и убедитесь, что он открывается.') + "`r`n" +
        (T '2. Не удаляйте/не отключайте штатный HeyTap Global Search (кнопка Search должна оставаться на рабочем столе).') + "`r`n" +
        (T '3. Нажмите «Установить ColorGoogle» (из Каталога GitHub или выберите локальный APK с 4PDA). При конфликте подписи удалите старый MindTrigger Assist.') + "`r`n" +
        (T '4. Нажмите «Запустить агента (ADB)» [действует до перезагрузки].') + "`r`n" +
        (T '5. Откройте ColorGoogle -> Desktop search -> включите «Redirect desktop search» / «Open Gemini». (Запрос Shizuku можно отклонить — тулкит запускает агент по ADB.)') + "`r`n" +
        (T '6. После перезагрузки телефона просто нажмите «Запустить агента (ADB)» здесь ещё раз.') + "`r`n`r`n" +
        (T 'Если агент получает отказ: проверьте «Отключить системную оптимизацию» (Disable system optimization) в Настройках разработчика.')
    )
    $lay.Controls.Add($txt, 0, 1)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 90; $bClose.DialogResult = 'Cancel'
    $bStart = New-Object System.Windows.Forms.Button; Style-ModalButton $bStart 'Запустить агента (ADB)' -Width 185 -Accent
    $bStop  = New-Object System.Windows.Forms.Button; Style-ModalButton $bStop 'Остановить' -Width 105
    $bInst  = New-Object System.Windows.Forms.Button; Style-ModalButton $bInst 'Установить APK' -Width 130
    $bStat  = New-Object System.Windows.Forms.Button; Style-ModalButton $bStat 'Статус' -Width 85
    $bot.Controls.AddRange(@($bClose, $bStart, $bStop, $bInst, $bStat))
    $lay.Controls.Add($bot, 0, 2)

    $refreshCg = {
        try {
            if (-not $script:Serial) {
                $lblStat.Text = (T 'Подключите телефон и нажмите «Найти» сверху.')
                return
            }
            $st = Get-ColorGoogleStatus -Force
            if (-not $st.Supported) {
                $lblStat.Text = (T 'Внимание: это устройство не CN ColorOS (функция рассчитана на ColorOS CN с кнопкой Search).')
            } else {
                $apkTxt = if ($st.Installed) { T 'APK установлен' } else { T 'APK не установлен' }
                $agTxt = if ($st.AgentRunning) { T 'Агент активен' } else { T 'Агент остановлен' }
                $lblStat.Text = ($apkTxt + ' · ' + $agTxt + $(if ($st.StatusRaw) { ' | ' + $st.StatusRaw } else { '' }))
            }
        } catch {
            $lblStat.Text = $_.Exception.Message
        }
    }
    $dlg.Add_Shown($refreshCg)
    $bStat.Add_Click($refreshCg)
    $bStart.Add_Click({
        $dlg.Cursor = [Windows.Forms.Cursors]::WaitCursor
        try {
            Gui-Run 'ColorGoogle' { [void](Start-ColorGoogleAgent -Force) }
            & $refreshCg
        } finally { $dlg.Cursor = [Windows.Forms.Cursors]::Default }
    })
    $bStop.Add_Click({
        Gui-Run 'ColorGoogle' { Stop-ColorGoogleAgent }
        & $refreshCg
    })
    $bInst.Add_Click({
        $ans = Show-Msg (T "Установить официальный ColorGoogle с GitHub (joeyandu/ColorGoogle)?`r`nНажмите «Нет», чтобы выбрать свой APK-файл с ПК (например, ColorGoogle-16.3.0-Gemini-Search.apk с 4PDA)."), (T 'Установка ColorGoogle'), 'YesNoCancel', 'Question'
        if ($ans -eq 'Yes') {
            Gui-Run 'ColorGoogle APK' { Invoke-AppsCli -Ids @('colorgoogle') }
            & $refreshCg
        } elseif ($ans -eq 'No') {
            $ofd = New-Object System.Windows.Forms.OpenFileDialog
            $ofd.Filter = 'Android APK (*.apk)|*.apk|All files (*.*)|*.*'
            if ($ofd.ShowDialog($dlg) -eq 'OK' -and $ofd.FileName) {
                Gui-Run 'ColorGoogle APK' { Install-Apks -Paths @($ofd.FileName) }
                & $refreshCg
            }
        }
    })
    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-LocalOtaGuideDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Локальная установка OTA (.zip) и фикс серой кнопки (ColorOS / OxygenOS)' -Width 720 -Height 500 -MinW 580 -MinH 400
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 2
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 46))))
    $dlg.Controls.Add($lay)

    $guideBody = (
        (T '1. Включите режим «Возможности разработчика» (без него пункт локального обновления скрыт):') + "`r`n" +
        (T '   Настройки -> Об устройстве -> Версия -> нажмите 7+ раз на «Номер версии», пока не появится «Теперь вы — разработчик».') + "`r`n`r`n" +
        (T '2. Установка скачанного архива прошивки (.zip):') + "`r`n" +
        (T '   Настройки -> Система и обновление -> Обновление ПО -> три точки справа вверху -> «Установить на устройство» -> выберите файл -> «Установить» -> «Перезагрузить».') + "`r`n`r`n" +
        (T '3. Если кнопка «Установить на устройство» НЕАКТИВНА (серая):') + "`r`n" +
        (T '   • Полностью отключите Wi-Fi и мобильные данные (или включите «Режим полёта»).') + "`r`n" +
        (T '   • Настройки -> Приложения -> Управление приложениями -> три точки вверху справа -> «Показать системные процессы».') + "`r`n" +
        (T '   • Найдите «Обновление программного обеспечения» -> «Использование памяти» -> «Очистить кэш» и «Удалить данные».') + "`r`n" +
        (T '   • Держите все сети выключенными и снова откройте меню обновления — кнопка станет активной.') + "`r`n`r`n" +
        (T 'Совет: перед обновлением/откатом OnePlus проверьте Anti-Rollback (ARB) кнопкой «Разблокировка + ARB» или через OTA Pulse.')
    )

    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Multiline = $true; $txt.ReadOnly = $true; $txt.ScrollBars = 'Vertical'; $txt.Dock = 'Fill'
    $txt.BackColor = $th.Panel; $txt.ForeColor = $th.Text; $txt.BorderStyle = 'FixedSingle'
    $txt.Text = $guideBody
    $lay.Controls.Add($txt, 0, 0)

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 90; $bClose.DialogResult = 'Cancel'
    $bCopy  = New-Object System.Windows.Forms.Button; Style-ModalButton $bCopy 'Скопировать инструкцию' -Width 185 -Accent
    $bOtaP  = New-Object System.Windows.Forms.Button; Style-ModalButton $bOtaP 'Скачать OTA Pulse' -Width 155
    $bot.Controls.AddRange(@($bClose, $bCopy, $bOtaP))
    $lay.Controls.Add($bot, 0, 1)

    $bCopy.Add_Click({
        try { [System.Windows.Forms.Clipboard]::SetText($txt.Text); $null = Show-Msg (T 'Инструкция скопирована в буфер обмена.'), (T 'Локальное OTA'), 'OK', 'Information' } catch { }
    })
    $bOtaP.Add_Click({
        Gui-Run 'OTA Pulse' { Invoke-AppsCli -Ids @('ota_pulse') }
    })
    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}

function Gui-WikiDialog {
    $th = $script:Gui.Theme
    $dlg = New-ThemedModalForm -Title 'Вики для новичков — простым языком (не страшно и обратимо)' -Width 820 -Height 560 -MinW 660 -MinH 440
    $lay = New-Object System.Windows.Forms.TableLayoutPanel
    $lay.Dock = 'Fill'; $lay.Padding = New-Object Windows.Forms.Padding((S 12))
    $lay.ColumnCount = 1; $lay.RowCount = 3
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::AutoSize)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Percent, 100)))
    [void]$lay.RowStyles.Add((New-Object Windows.Forms.RowStyle([Windows.Forms.SizeType]::Absolute, (S 44))))
    $dlg.Controls.Add($lay)

    $tabs = New-Object System.Windows.Forms.FlowLayoutPanel; $tabs.Dock = 'Top'; $tabs.WrapContents = $true; $tabs.AutoSize = $true; $tabs.AutoSizeMode = 'GrowAndShrink'
    $lay.Controls.Add($tabs, 0, 0)

    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Multiline = $true; $txt.ReadOnly = $true; $txt.ScrollBars = 'Vertical'; $txt.Dock = 'Fill'
    $txt.BackColor = $th.Panel; $txt.ForeColor = $th.Text; $txt.BorderStyle = 'FixedSingle'
    $lay.Controls.Add($txt, 0, 1)

    $wikiDir = Join-Path $script:Root 'docs\wiki'
    $sections = @(
        @{
            Title = '0. С нуля (новичкам)'
            File  = '00-start-here.md'
            Body  = (
                (T 'Что скачать с GitHub: откройте Releases -> Assets -> Android-CN-To-Global-Toolkit-<версия>.zip. Зелёная кнопка Code и «Source code» НЕ нужны.') + "`r`n" +
                (T 'Код никуда вписывать не нужно: всё основное делается кнопками в окне программы, а toolkit.cmd — необязательный способ для продвинутых.') + "`r`n`r`n" +
                (T 'Как подключить телефон (по порядку):') + "`r`n" +
                (T '1) Настройки -> Об устройстве -> Версия -> 7 раз нажать «Номер версии».') + "`r`n" +
                (T '2) Настройки -> Система -> Для разработчиков -> включить «Отладка по USB». Если есть «Отключить мониторинг разрешений» — тоже включите.') + "`r`n" +
                (T '3) Подключите кабель, разблокируйте телефон. В меню USB выберите «Передача файлов» (на ColorOS 17 пункт может называться «USB-модем»; если режим не меняется — это не критично).') + "`r`n" +
                (T '4) На экране телефона нажмите «Разрешить отладку по USB» и «Всегда разрешать для этого компьютера».') + "`r`n" +
                (T '5) В окне программы на ПК: «Найти» -> выбрать телефон -> «Анализировать».') + "`r`n`r`n" +
                (T 'Что делает программа сама, а что нужно нажать на телефоне:') + "`r`n" +
                (T '• Сама (по кабелю): анализ, очистка, глобализация, пуши, батарея, рекламорезка, твики экрана, откат.') + "`r`n" +
                (T '• Вы на телефоне: включить отладку по USB, нажать «Разрешить отладку», подтвердить установку нового APK в окне Smart Shield («Установить»), войти в аккаунты.') + "`r`n`r`n" +
                (T 'Порядок для нового телефона: СНАЧАЛА программа на чистом телефоне (очистка, глобализация, пуши) -> ПОТОМ вход в Google/Play/банки и перенос данных (Clone Phone / «Бэкап медиа»).') + "`r`n`r`n" +
                (T '«Не обновляйся» — это про прошивку телефона (OTA) и только если планируется Temp-Root или постоянный Root: OTA закрывает уязвимости и может поднять ARB. Без root обновлять прошивку можно, но после крупного OTA прогоните очистку ещё раз. Сам тулкит обновляется отдельно: кнопка «Обновления», новый ZIP или git pull.') + "`r`n" +
                (T 'Максимальная частота экрана без root: «Сервис -> Твики экрана, герцовки, анимаций и сети» -> «Макс. частота матрицы» (если матрица поддерживает; выше её предела программно не получить). Вернуть авто-режим — «Вернуть Авто-герцовку».') + "`r`n" +
                (T 'Безопасность: всё, кроме вкладки Root, не перепрошивает телефон и не стирает данные; перед изменениями создаётся точка отката (вкладка «Откат»).')
            )
        },
        @{
            Title = '1. С чего начать'
            File  = 'README.md'
            Body  = (
                (T 'Главное, что нужно знать: 90% тулкита работает БЕЗ root и БЕЗ разблокировки загрузчика!') + "`r`n`r`n" +
                (T '• Очистка, уведомления, батарея, CN Пуш-буст, рекламорезка — ничего не стирают и перед каждым шагом делают точку восстановления (вкладка «Откат»).') + "`r`n" +
                (T '• Shizuku и ColorGoogle работают до перезагрузки и не трогают банки/гарантию.') + "`r`n" +
                (T '• Вкладка Root нужна только тем, кто осознанно хочет разблокировку загрузчика, кастомную прошивку или root-модули.') + "`r`n`r`n" +
                (T 'Быстрый порядок для нового телефона из коробки (подробно — вкладка «0. С нуля»):') + "`r`n" +
                (T '1) На телефоне включите «Отладка по USB» (Настройки -> Об устройстве -> Версия -> 7 нажатий -> Для разработчиков) и подтвердите запрос на экране. Режим USB: «Передача файлов» (на ColorOS 17 — «USB-модем»).') + "`r`n" +
                (T '2) В окне программы на ПК нажмите «Найти» -> «Анализировать» (или «Сервис -> Мастер первого запуска»).') + "`r`n" +
                (T '3) Очистка: Отключать -> Отметить рекомендованные -> Применить.') + "`r`n" +
                (T '4) Уведомления + Сервис -> «CN Пуш-буст» и «Умная рекламорезка».')
            )
        },
        @{
            Title = '2. Root, Temp-Root, EDL'
            File  = '01-glossary-root-and-adb.md'
            Body  = (
                (T 'Словарь без сложных терминов:') + "`r`n`r`n" +
                (T '• ADB / Shizuku / Stellar — безопасный доступ без root (Stellar — расширенный форк Shizuku, нужен для Shark-en).') + "`r`n" +
                (T '• Temp-Root в 3 шага (без unlock и без стирания данных): 1) поставить Stellar и выдать разрешения; 2) поставить SukiSU Nova (НЕ открывая!); 3) поставить Shark-en -> выбрать SukiSU Nova -> OneClick Root. Действует до полной перезагрузки (Soft Reboot в тулките сохраняет temp-root!). OTA-обновления закрывают эксплойт.') + "`r`n" +
                (T '• Постоянный Root (KernelSU / SukiSU Nova / APatch / Magisk) — требует разблокировки загрузчика (стирает данные) и влияет на Play Integrity / банки.') + "`r`n" +
                (T '• Zygisk: в SukiSU Nova уже встроен NyaZygisk. Для KernelSU/APatch ставьте ReZygisk или KriZygisk — строго ТОЛЬКО ОДИН Zygisk!') + "`r`n`r`n" +
                (T '• EDL, ocdt, abl, fastboot vs fastbootD:') + "`r`n" +
                (T '  - Сторонний EDL-анлок (ocdt/abl без DeepTest) часто лишает классического fastboot, оставляя только fastbootD (при раннем bootloop fastboot-спасения нет).') + "`r`n" +
                (T '  - Удалённый анлок возможен, потому что живой телефон входит в EDL по ПО; жёсткий кирпич требует разбора крышки и замыкания Test Point, поэтому просят отправку телефона.') + "`r`n" +
                (T '  - Осторожно с ARB (qfuse): при ARB > 0 даже EDL не сможет «состарить» прошивку — проверяйте ARB заранее!')
            )
        },
        @{
            Title = '3. Локальное OTA'
            File  = '02-local-ota-and-updates.md'
            Body  = (
                (T 'Установка локальной прошивки .zip на ColorOS / OxygenOS:') + "`r`n`r`n" +
                (T '1) Включите «Для разработчиков»: Настройки -> Об устройстве -> Версия -> 7+ нажатий на «Номер версии».') + "`r`n" +
                (T '2) Настройки -> Система и обновление -> Обновление ПО -> три точки (⋮) -> «Установить на устройство» -> выбрать .zip -> Установить -> Перезагрузить.') + "`r`n`r`n" +
                (T 'Если кнопка «Установить на устройство» НЕАКТИВНА (серая):') + "`r`n" +
                (T '• Отключите Wi-Fi и мобильные данные.') + "`r`n" +
                (T '• Настройки -> Приложения -> Управление приложениями -> (⋮) -> Показать системные процессы -> «Обновление программного обеспечения» -> Использование памяти -> Очистить кэш и Удалить данные.') + "`r`n" +
                (T '• Не включайте интернет и повторите установку.')
            )
        },
        @{
            Title = '4. ColorOS 17 и NFC'
            File  = '03-coloros-17-and-colorgogle.md'
            Body  = (
                (T '• Отладка по USB обязательна; подтвердите запрос на экране. Режим USB — «Передача файлов» (MTP), но на ColorOS 17 пункт может называться «USB-модем» — выбирайте его; если режим не меняется, это не критично. Пункты «Мониторинг разрешений» и «Тайм-аут ADB» — опциональны (если их нет на ColorOS 17, пропустите).') + "`r`n" +
                (T '• Ответ «new state: default» — не поломка кабеля, а защита Android 17 для системных пакетов без root (используйте Shizuku + Canta или Умную рекламорезку).') + "`r`n" +
                (T '• Убрать «Экран -1» (Quick Glance) за 5 сек: зажмите пустое место рабочего стола -> Ещё -> выключите «Экран -1» (на ColorOS 17 без root китайские карточки из Breeno Feed не вырезать — глобальный AssistantScreen можно прошить только через Temp-Root bind-mount).') + "`r`n" +
                (T '• Глобальные аналоги 1:1 (кнопка «Глобальные стоковые аналоги 1:1» на вкладке Сервис): ставит глобальные Часы, Погоду, Калькулятор, Компас, Файлы, Диктофон, Панель, Chrome/Календарь без китайского языка.') + "`r`n" +
                (T '• ColorGoogle (только ColorOS CN): кнопка Search на рабочем столе открывает Gemini или Google Search (диалог доступен на вкладке Сервис).') + "`r`n`r`n" +
                (T '• NFC / SberPay / Mir Pay (в т.ч. квадратные терминалы Сбера):') + "`r`n" +
                (T '  1) Разблокируйте экран телефона прямо перед оплатой.') + "`r`n" +
                (T '  2) Нажмите «Фикс NFC» (отключает FinShell Wallet и UnionPay TSM).') + "`r`n" +
                (T '  3) Настройки -> NFC -> Бесконтактная оплата -> выберите свой банк.') + "`r`n" +
                (T '  4) Вкладка Батарея -> шаблон «Банки и финансы РФ» -> «По профилю группы» (Без ограничений) + «CN Пуш-буст».') + "`r`n`r`n" +
                (T '• Что нажимает тулкит сам, а что — вы на экране:') + "`r`n" +
                (T '  - Автоматически (ADB): очистка, глобализация, пуш-буст, рекламорезка, установка обычных APK, запуск Stellar/ColorGoogle.') + "`r`n" +
                (T '  - Вручную на экране телефона: «Разрешить отладку по USB», «Установить» в Smart Shield / Install Google Services, One-click root в Shark-en.') + "`r`n" +
                (T '  - На ColorOS 17 пакет com.oplus.appdetail НЕ отключается специально, чтобы в окне Smart Shield не пропадала кнопка «Установить».')
            )
        },
        @{
            Title = '5. Перенос и выбор Root'
            File  = '04-migration-and-root-guide.md'
            Body  = (
                (T 'Нужен ли Root при переезде со старого телефона на новый?') + "`r`n" +
                (T 'НЕТ! Для 95% задач root не нужен ни на старом, ни на новом телефоне.') + "`r`n`r`n" +
                (T '• Почему НЕ нужен root на обоих телефонах: перенос /data/data между разными ОС (например, HyperOS -> ColorOS) часто вызывает вылеты, банки всё равно требуют перевхода из-за смены Keystore, а unlock нового телефона сотрёт данные и испортит Play Integrity.') + "`r`n" +
                (T '• Оптимальный маршрут без root:') + "`r`n" +
                (T '  1) На новом голом телефоне сделайте «Очистка» + «Глобализация» + «CN Пуш-буст» + «Фикс NFC».') + "`r`n" +
                (T '  2) Фото, видео, контакты, SMS: Clone Phone (или кнопка тулкита «Бэкап медиа» на ПК).') + "`r`n" +
                (T '  3) Приложения из Play Маркета поставьте из Google Play; остальное (RuStore, банки, Morphe, игры с OBB) перенесите через «Сервис -> Перенос (Метод 1 без root)» — это чистая переустановка APK+OBB без /data/data (логины ввести заново). Перед шагом 2 снимите галочки с ненужного/плагинов.') + "`r`n" +
                (T '  4) На CN ColorOS 17 каждый НОВЫЙ APK через ADB запрашивает тап «Установить» (Smart Shield), а обновления (-r) проходят автоматически. Более новая версия на телефоне при установке из Каталога не перезаписывается и не ломается.') + "`r`n" +
                (T '  5) Вручную перенесите 2FA (Aegis/Authenticator), базы паролей (.kdbx), локальные сейвы и войдите в банки/Mir Pay.') + "`r`n`r`n" +
                (T '• Когда нужен Temp-Root (Shark-en + SukiSU Nova) и чего его хватает: на Android 17 для 100% отключения рекламы (opos.ads), телеметрии (olc), Quick Glance и Breeno хватит ВРЕМЕННОГО root — отключения пакетов сохраняются НАВСЕГДА после ребута! Bind-mount (Android Auto / Discover) работает до перезагрузки. Перед прошивкой ищите свежие методы через «ИИ-промпт: Root / Temp-Root» и НЕ обновляйтесь по OTA без проверки (OTA закрывают Temp-Root).')
            )
        },
        @{
            Title = '6. vivo / OriginOS'
            File  = '05-vivo-originos-guide.md'
            Body  = (
                (T 'Настройка CN vivo / iQOO (OriginOS 5/6/7) без root:') + "`r`n`r`n" +
                (T '1) Пуши (5 шагов): Автозапуск + Связанный запуск («Сервис» -> «vivo OriginOS: быстрые экраны»), Высокое фоновое энергопотребление, выкл. «Оптимизация режима ожидания во сне», замочек в недавних и «CN Пуш-буст».') + "`r`n" +
                (T '2) Иконки на AOD: включите опцию AOD в «CN Пуш-буст» (режим «Только важные», по умолчанию) — запишет приложения в allow_notification_applist_v3.') + "`r`n" +
                (T '3) Оплата Mir Pay / SberPay: запустите глобализацию или NFC-твик — отключит конфликтные vivo Pay / QuickPay.') + "`r`n" +
                (T '4) Android 17: журнал обоев (com.vivo.magazine) и HiBoard запрещено отключать по ADB — отключайте штатно в настройках экрана блокировки и рабочего стола.')
            )
        }
    )

    foreach ($sec in $sections) {
        $tb = New-Object System.Windows.Forms.Button
        Style-ModalButton $tb $sec.Title -Width 148 -Height 32
        $tb.AutoSize = $true
        $tb.AutoSizeMode = 'GrowAndShrink'
        $tb.MinimumSize = New-Object Drawing.Size((S 105), (S 32))
        $tb.Padding = New-Object Windows.Forms.Padding((S 8), (S 3), (S 8), (S 3))
        $tb.Margin = New-Object Windows.Forms.Padding(0, 0, (S 6), (S 6))
        $bodyCopy = $sec.Body
        $tb.Add_Click({ $txt.Text = $bodyCopy }.GetNewClosure())
        $tabs.Controls.Add($tb)
    }
    $txt.Text = $sections[0].Body

    $bot = New-Object System.Windows.Forms.FlowLayoutPanel; $bot.Dock = 'Fill'; $bot.FlowDirection = 'RightToLeft'
    $bClose = New-Object System.Windows.Forms.Button; Style-ModalButton $bClose 'Закрыть' -Width 95; $bClose.DialogResult = 'Cancel'
    $bFolder = New-Object System.Windows.Forms.Button; Style-ModalButton $bFolder 'Открыть папку docs\wiki' -Width 185 -Accent
    $bFolder.Add_Click({ if (Test-Path -LiteralPath $wikiDir) { try { Start-Process -FilePath $wikiDir } catch { } } })
    $bot.Controls.AddRange(@($bClose, $bFolder))
    $lay.Controls.Add($bot, 0, 2)

    $null = $dlg.ShowDialog($script:Gui.Form)
    $dlg.Dispose()
}
