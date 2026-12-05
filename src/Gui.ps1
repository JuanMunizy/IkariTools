# Interface WinForms do Otimiza10. Sem dependencias externas.

function Update-OtimizaGuiStatus {
    if ($null -eq $script:GuiGrid -or $null -eq $script:GuiStatus) { return }
    $count = @($script:GuiGrid.Rows | Where-Object { $_.Cells['Selected'].Value -eq $true }).Count
    $os = [System.Environment]::OSVersion.VersionString
    $script:GuiStatus.Text = "Selecionados: $count   |   Windows: $os   |   Log: $script:LogPath"
}

function Set-OtimizaPresetSelection {
    param([int]$MaxLevel)
    if ($null -eq $script:GuiGrid) { return }
    foreach ($row in $script:GuiGrid.Rows) {
        $info = $row.Tag
        $select = ($info.Level -le $MaxLevel -and $info.IncludeInPreset -ne $false)
        $row.Cells['Selected'].Value = [bool]$select
    }
    Update-OtimizaGuiStatus
}

function Show-Otimiza10Gui {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()

    $bg = [System.Drawing.Color]::FromArgb(16, 18, 24)
    $panel = [System.Drawing.Color]::FromArgb(24, 27, 36)
    $accent = [System.Drawing.Color]::FromArgb(45, 170, 90)
    $muted = [System.Drawing.Color]::FromArgb(170, 176, 190)
    $gridLine = [System.Drawing.Color]::FromArgb(45, 48, 60)

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Otimiza10 - Windows 10'
    $form.ClientSize = New-Object System.Drawing.Size(1120, 720)
    $form.MinimumSize = New-Object System.Drawing.Size(980, 620)
    $form.StartPosition = 'CenterScreen'
    $form.BackColor = $bg
    $form.ForeColor = [System.Drawing.Color]::White

    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = 'Top'
    $header.Height = 78
    $header.BackColor = $panel
    $form.Controls.Add($header)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'Otimiza10'
    $title.Font = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)
    $title.ForeColor = [System.Drawing.Color]::White
    $title.AutoSize = $true
    $title.Location = New-Object System.Drawing.Point(20, 12)
    $header.Controls.Add($title)

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = 'Ajustes reversiveis, backup automatico e presets para Windows 10'
    $subtitle.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $subtitle.ForeColor = $muted
    $subtitle.AutoSize = $true
    $subtitle.Location = New-Object System.Drawing.Point(22, 48)
    $header.Controls.Add($subtitle)

    $adminText = if (Test-IsAdmin) { 'ADMIN' } else { 'SEM ADMIN' }
    $adminColor = if (Test-IsAdmin) { $accent } else { [System.Drawing.Color]::FromArgb(220, 160, 60) }
    $adminLabel = New-Object System.Windows.Forms.Label
    $adminLabel.Text = $adminText
    $adminLabel.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
    $adminLabel.ForeColor = $adminColor
    $adminLabel.TextAlign = 'MiddleRight'
    $adminLabel.Dock = 'Right'
    $adminLabel.Width = 160
    $header.Controls.Add($adminLabel)
    $adminLabel.BringToFront()

    $footer = New-Object System.Windows.Forms.Panel
    $footer.Dock = 'Bottom'
    $footer.Height = 104
    $footer.BackColor = $panel
    $form.Controls.Add($footer)

    $buttons = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttons.Dock = 'Top'
    $buttons.Height = 72
    $buttons.Padding = New-Object System.Windows.Forms.Padding(12, 8, 12, 8)
    $buttons.WrapContents = $true
    $buttons.BackColor = $panel
    $footer.Controls.Add($buttons)

    function New-Button {
        param([string]$Text, [System.Drawing.Color]$BackColor)
        $button = New-Object System.Windows.Forms.Button
        $button.Text = $Text
        $button.AutoSize = $true
        $button.Height = 34
        $button.Padding = New-Object System.Windows.Forms.Padding(10, 4, 10, 4)
        $button.FlatStyle = 'Flat'
        $button.FlatAppearance.BorderSize = 1
        $button.FlatAppearance.BorderColor = $gridLine
        $button.BackColor = $BackColor
        $button.ForeColor = [System.Drawing.Color]::White
        $button.Font = New-Object System.Drawing.Font('Segoe UI', 9)
        $button.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 8)
        return $button
    }

    $applyButton = New-Button 'Aplicar selecionados' $accent
    $safeButton = New-Button 'Preset seguro' $panel
    $balancedButton = New-Button 'Preset equilibrado' $panel
    $extremeButton = New-Button 'Preset extremo' ([System.Drawing.Color]::FromArgb(90, 45, 45))
    $restorePointButton = New-Button 'Criar ponto de restauracao' $panel
    $restoreButton = New-Button 'Restaurar tudo' ([System.Drawing.Color]::FromArgb(110, 60, 40))
    $logsButton = New-Button 'Abrir logs' $panel
    $buttons.Controls.AddRange([System.Windows.Forms.Control[]]@(
        $applyButton, $safeButton, $balancedButton, $extremeButton,
        $restorePointButton, $restoreButton, $logsButton
    ))

    $statusLabel = New-Object System.Windows.Forms.Label
    $statusLabel.Dock = 'Bottom'
    $statusLabel.Height = 26
    $statusLabel.TextAlign = 'MiddleLeft'
    $statusLabel.Padding = New-Object System.Windows.Forms.Padding(14, 0, 0, 0)
    $statusLabel.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $statusLabel.ForeColor = $muted
    $statusLabel.BackColor = $panel
    $footer.Controls.Add($statusLabel)
    $statusLabel.BringToFront()

    $mainSplit = New-Object System.Windows.Forms.SplitContainer
    $mainSplit.Dock = 'Fill'
    $mainSplit.Orientation = 'Vertical'
    $mainSplit.SplitterDistance = 200
    $mainSplit.Panel1.BackColor = $panel
    $mainSplit.Panel2.BackColor = $bg
    $form.Controls.Add($mainSplit)
    $mainSplit.SendToBack()

    $categoryTitle = New-Object System.Windows.Forms.Label
    $categoryTitle.Text = 'CATEGORIAS'
    $categoryTitle.Dock = 'Top'
    $categoryTitle.Height = 36
    $categoryTitle.TextAlign = 'MiddleLeft'
    $categoryTitle.Padding = New-Object System.Windows.Forms.Padding(14, 0, 0, 0)
    $categoryTitle.ForeColor = $muted
    $categoryTitle.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
    $mainSplit.Panel1.Controls.Add($categoryTitle)

    $categoryList = New-Object System.Windows.Forms.ListBox
    $categoryList.Dock = 'Fill'
    $categoryList.BorderStyle = 'None'
    $categoryList.BackColor = $panel
    $categoryList.ForeColor = [System.Drawing.Color]::White
    $categoryList.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $categoryList.ItemHeight = 28
    foreach ($item in @('Todos', 'Performance', 'Privacidade', 'Servicos', 'Rede', 'Limpeza')) {
        [void]$categoryList.Items.Add($item)
    }
    $categoryList.SelectedIndex = 0
    $mainSplit.Panel1.Controls.Add($categoryList)
    $categoryTitle.BringToFront()

    $rightSplit = New-Object System.Windows.Forms.SplitContainer
    $rightSplit.Dock = 'Fill'
    $rightSplit.Orientation = 'Horizontal'
    $rightSplit.SplitterDistance = 430
    $rightSplit.Panel1.BackColor = $bg
    $rightSplit.Panel2.BackColor = $panel
    $mainSplit.Panel2.Controls.Add($rightSplit)

    $grid = New-Object System.Windows.Forms.DataGridView
    $grid.Dock = 'Fill'
    $grid.BackgroundColor = $bg
    $grid.BorderStyle = 'None'
    $grid.GridColor = $gridLine
    $grid.RowHeadersVisible = $false
    $grid.AllowUserToAddRows = $false
    $grid.AllowUserToDeleteRows = $false
    $grid.AllowUserToResizeRows = $false
    $grid.SelectionMode = 'FullRowSelect'
    $grid.MultiSelect = $false
    $grid.AutoSizeColumnsMode = 'Fill'
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersHeight = 34
    $grid.RowTemplate.Height = 38
    $grid.ColumnHeadersDefaultCellStyle.BackColor = $panel
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::White
    $grid.ColumnHeadersDefaultCellStyle.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
    $grid.DefaultCellStyle.BackColor = $bg
    $grid.DefaultCellStyle.ForeColor = [System.Drawing.Color]::White
    $grid.DefaultCellStyle.SelectionBackColor = [System.Drawing.Color]::FromArgb(40, 60, 85)
    $grid.DefaultCellStyle.SelectionForeColor = [System.Drawing.Color]::White
    $grid.DefaultCellStyle.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $checkColumn = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
    $checkColumn.Name = 'Selected'
    $checkColumn.HeaderText = ''
    $checkColumn.Width = 36
    $checkColumn.FillWeight = 3
    $nameColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $nameColumn.Name = 'Name'
    $nameColumn.HeaderText = 'Ajuste'
    $nameColumn.FillWeight = 30
    $categoryColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $categoryColumn.Name = 'Category'
    $categoryColumn.HeaderText = 'Categoria'
    $categoryColumn.FillWeight = 14
    $riskColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $riskColumn.Name = 'Risk'
    $riskColumn.HeaderText = 'Risco'
    $riskColumn.FillWeight = 10
    $descriptionColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $descriptionColumn.Name = 'Description'
    $descriptionColumn.HeaderText = 'Descricao'
    $descriptionColumn.FillWeight = 43
    [void]$grid.Columns.AddRange([System.Windows.Forms.DataGridViewColumn[]]@(
        $checkColumn, $nameColumn, $categoryColumn, $riskColumn, $descriptionColumn
    ))
    $rightSplit.Panel1.Controls.Add($grid)

    $logBox = New-Object System.Windows.Forms.RichTextBox
    $logBox.Dock = 'Fill'
    $logBox.ReadOnly = $true
    $logBox.BackColor = [System.Drawing.Color]::FromArgb(10, 12, 16)
    $logBox.ForeColor = [System.Drawing.Color]::FromArgb(210, 215, 225)
    $logBox.BorderStyle = 'None'
    $logBox.Font = New-Object System.Drawing.Font('Consolas', 9)
    $rightSplit.Panel2.Controls.Add($logBox)
    $script:GuiLog = $logBox

    foreach ($tweak in $script:Tweaks) {
        $index = $grid.Rows.Add($false, $tweak.Name, $tweak.Category, $tweak.Risk, $tweak.Description)
        $row = $grid.Rows[$index]
        $row.Tag = [pscustomobject]@{
            Id = $tweak.Id
            Level = $tweak.Level
            IncludeInPreset = $tweak.IncludeInPreset
        }
        $riskColor = switch ($tweak.Risk) {
            'Alto' { [System.Drawing.Color]::FromArgb(235, 110, 110) }
            'Medio' { [System.Drawing.Color]::FromArgb(230, 190, 90) }
            default { [System.Drawing.Color]::FromArgb(120, 210, 140) }
        }
        $row.Cells['Risk'].Style.ForeColor = $riskColor
    }

    $script:GuiGrid = $grid
    $script:GuiStatus = $statusLabel

    $script:GuiCategoryList = $categoryList
    $categoryList.Add_SelectedIndexChanged({
        $selected = $script:GuiCategoryList.SelectedItem
        foreach ($row in $script:GuiGrid.Rows) {
            $row.Visible = ($selected -eq 'Todos' -or $row.Cells['Category'].Value -eq $selected)
        }
    }.GetNewClosure())

    $grid.Add_CurrentCellDirtyStateChanged({
        if ($script:GuiGrid.IsCurrentCellDirty) {
            $script:GuiGrid.CommitEdit([System.Windows.Forms.DataGridViewDataErrorContexts]::Commit)
        }
    }.GetNewClosure())
    $grid.Add_CellValueChanged({ Update-OtimizaGuiStatus }.GetNewClosure())

    $safeButton.Add_Click({ Set-OtimizaPresetSelection -MaxLevel 1 }.GetNewClosure())
    $balancedButton.Add_Click({ Set-OtimizaPresetSelection -MaxLevel 2 }.GetNewClosure())
    $extremeButton.Add_Click({
        $answer = [System.Windows.Forms.MessageBox]::Show(
            'O preset extremo inclui servicos e ajustes que podem quebrar busca, impressao ou hibernacao. Continuar?',
            'Preset extremo', 'YesNo', 'Warning')
        if ($answer -eq 'Yes') { Set-OtimizaPresetSelection -MaxLevel 3 }
    }.GetNewClosure())

    $applyButton.Add_Click({
        $rows = @($script:GuiGrid.Rows | Where-Object { $_.Cells['Selected'].Value -eq $true })
        if ($rows.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show('Selecione ao menos um ajuste.', 'Otimiza10')
            return
        }
        $high = @($rows | Where-Object { $_.Cells['Risk'].Value -eq 'Alto' })
        $message = "Aplicar $($rows.Count) ajuste(s)?`n`nUm backup sera salvo em state.json."
        if ($high.Count -gt 0) {
            $message += "`n`nATENCAO: $($high.Count) ajuste(s) de risco alto."
        }
        $answer = [System.Windows.Forms.MessageBox]::Show($message, 'Confirmar', 'YesNo', 'Warning')
        if ($answer -ne 'Yes') { return }

        $script:GuiLog.Clear()
        if (-not $script:SkipRestorePoint) {
            New-OtimizaRestorePoint | Out-Null
        }
        $ids = @($rows | ForEach-Object { $_.Tag.Id })
        Invoke-Tweaks -Ids $ids | Out-Null
        [System.Windows.Forms.MessageBox]::Show('Concluido. Veja o log.', 'Otimiza10')
    }.GetNewClosure())

    $restorePointButton.Add_Click({
        New-OtimizaRestorePoint | Out-Null
        [System.Windows.Forms.MessageBox]::Show('Ponto de restauracao solicitado. Veja o log para o resultado.', 'Otimiza10')
    }.GetNewClosure())

    $restoreButton.Add_Click({
        $answer = [System.Windows.Forms.MessageBox]::Show(
            'Restaurar tudo que o Otimiza10 alterou?', 'Restaurar', 'YesNo', 'Warning')
        if ($answer -eq 'Yes') {
            Restore-All
            [System.Windows.Forms.MessageBox]::Show('Restauracao concluida. Reinicie para aplicar tudo.', 'Otimiza10')
        }
    }.GetNewClosure())

    $logsButton.Add_Click({
        Start-Process -FilePath 'explorer.exe' -ArgumentList $script:LogDir
    }.GetNewClosure())

    Update-OtimizaGuiStatus
    Write-Log 'interface iniciada' 'OK'
    [void]$form.ShowDialog()
}
