# Interface WinForms do Ikari Tools.
# Layout deterministico com TableLayoutPanel, paleta sobria e icones do Windows.

function Update-OtimizaGuiStatus {
    if ($null -eq $script:GuiGrid -or $null -eq $script:GuiStatus) { return }
    $count = 0
    if ($null -ne $script:GuiSelected) {
        $count = @($script:GuiSelected.Keys | Where-Object { $script:GuiSelected[$_] -eq $true }).Count
    }
    if ($count -eq 0) {
        $script:GuiStatus.Text = 'Nenhum ajuste selecionado'
    }
    else {
        $script:GuiStatus.Text = "$count ajuste(s) selecionado(s)"
    }
}

function Test-OtimizaTweakMatch {
    param($Tweak, [string]$Category, [string]$Search)
    if ($Category -ne 'Todos' -and $Tweak.Category -ne $Category) { return $false }
    if (-not [string]::IsNullOrWhiteSpace($Search)) {
        $haystack = "$($Tweak.Name) $($Tweak.Category) $($Tweak.Description)"
        if ($haystack -notlike "*$Search*") { return $false }
    }
    return $true
}

function Add-OtimizaGridRow {
    param([Parameter(Mandatory = $true)]$Tweak)
    if ($null -eq $script:GuiGrid) { return }

    $checked = $false
    if ($null -ne $script:GuiSelected -and $script:GuiSelected.ContainsKey($Tweak.Id)) {
        $checked = [bool]$script:GuiSelected[$Tweak.Id]
    }

    $index = $script:GuiGrid.Rows.Add($checked, $Tweak.Name, $Tweak.Category, $Tweak.Risk, $Tweak.Description)
    $row = $script:GuiGrid.Rows[$index]
    $row.Tag = [pscustomobject]@{
        Id = $Tweak.Id
        Level = $Tweak.Level
        IncludeInPreset = $Tweak.IncludeInPreset
    }
    $row.Cells['Description'].ToolTipText = $Tweak.Description
    $riskColor = switch ($Tweak.Risk) {
        'Alto' { [System.Drawing.Color]::FromArgb(236, 138, 132) }
        'Medio' { [System.Drawing.Color]::FromArgb(226, 192, 122) }
        default { [System.Drawing.Color]::FromArgb(130, 200, 158) }
    }
    $row.Cells['Risk'].Style.ForeColor = $riskColor
}

function Update-OtimizaGridFilter {
    if ($null -eq $script:GuiGrid) { return }

    $category = 'Todos'
    if ($null -ne $script:GuiCategoryList -and $null -ne $script:GuiCategoryList.SelectedItem) {
        $category = [string]$script:GuiCategoryList.SelectedItem
    }

    $search = ''
    if ($null -ne $script:GuiSearchBox) {
        $raw = [string]$script:GuiSearchBox.Text
        if ($raw -ne 'Buscar ajuste...') { $search = $raw.Trim() }
    }

    # Reconstruir as linhas evita o bug do DataGridView que nao deixa
    # esconder a linha atual (CurrentRow) ao filtrar.
    $script:GuiGrid.Rows.Clear()
    $shown = 0
    foreach ($tweak in $script:Tweaks) {
        if (Test-OtimizaTweakMatch -Tweak $tweak -Category $category -Search $search) {
            Add-OtimizaGridRow -Tweak $tweak
            $shown++
        }
    }

    # Ao reconstruir as linhas o WinForms deixa a grade rolada no fim.
    try {
        $script:GuiGrid.ClearSelection()
        if ($script:GuiGrid.Rows.Count -gt 0) {
            $script:GuiGrid.FirstDisplayedScrollingRowIndex = 0
        }
    }
    catch { }

    if ($null -ne $script:GuiCountLabel) {
        $script:GuiCountLabel.Text = "$shown de $($script:Tweaks.Count) ajustes"
    }
    Update-OtimizaGuiStatus
}

function Set-OtimizaPresetSelection {
    param([int]$MaxLevel)
    if ($null -eq $script:GuiGrid -or $null -eq $script:GuiSelected) { return }
    foreach ($tweak in $script:Tweaks) {
        $select = ($tweak.Level -le $MaxLevel -and $tweak.IncludeInPreset -ne $false)
        $script:GuiSelected[$tweak.Id] = [bool]$select
    }
    Update-OtimizaGridFilter
}

function New-OtimizaRoundPath {
    param([int]$Width, [int]$Height, [int]$Radius = 8)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $diameter = $Radius * 2
    if ($diameter -gt $Width) { $diameter = $Width }
    if ($diameter -gt $Height) { $diameter = $Height }
    if ($diameter -lt 2) { $diameter = 2 }
    $path.AddArc(0, 0, $diameter, $diameter, 180, 90)
    $path.AddArc(($Width - $diameter), 0, $diameter, $diameter, 270, 90)
    $path.AddArc(($Width - $diameter), ($Height - $diameter), $diameter, $diameter, 0, 90)
    $path.AddArc(0, ($Height - $diameter), $diameter, $diameter, 90, 90)
    $path.CloseFigure()
    return $path
}

function Set-OtimizaRoundedRegion {
    param($Control, [int]$Radius = 8)
    $Control.Add_Resize({
        if ($Control.Width -gt 4 -and $Control.Height -gt 4) {
            $path = New-OtimizaRoundPath -Width $Control.Width -Height $Control.Height -Radius $Radius
            $Control.Region = New-Object System.Drawing.Region($path)
            $path.Dispose()
        }
    }.GetNewClosure())
    if ($Control.Width -gt 4 -and $Control.Height -gt 4) {
        $path = New-OtimizaRoundPath -Width $Control.Width -Height $Control.Height -Radius $Radius
        $Control.Region = New-Object System.Drawing.Region($path)
        $path.Dispose()
    }
}

function Set-OtimizaCardStyle {
    param(
        $Control,
        [int]$Radius = 10,
        [System.Drawing.Color]$BorderColor = [System.Drawing.Color]::FromArgb(58, 61, 67),
        [System.Drawing.Color]$FillColor = [System.Drawing.Color]::FromArgb(43, 45, 49)
    )
    $Control.BackColor = $FillColor
    Set-OtimizaRoundedRegion -Control $Control -Radius $Radius
    $Control.Add_Paint({
        param($sender, $eventArgs)
        $eventArgs.Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $path = New-OtimizaRoundPath -Width ([Math]::Max(2, $sender.Width - 1)) -Height ([Math]::Max(2, $sender.Height - 1)) -Radius $Radius
        $pen = New-Object System.Drawing.Pen($BorderColor, 1)
        $eventArgs.Graphics.DrawPath($pen, $path)
        $pen.Dispose()
        $path.Dispose()
    }.GetNewClosure())
}

function Show-IkariToolsGui {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()

    $uiExceptionLog = Join-Path $env:TEMP 'ikaritools-ui-exception.txt'
    [System.Windows.Forms.Application]::add_ThreadException({
        param($sender, $eventArgs)
        $details = $eventArgs.Exception.ToString()
        try { Set-Content -LiteralPath $uiExceptionLog -Value $details -Encoding UTF8 } catch { }
        Write-Log "erro de interface: $($eventArgs.Exception.Message)" 'ERROR'
    }.GetNewClosure())

    # Paleta sobria (base Windows 10 escuro + um unico azul de destaque).
    $bg = [System.Drawing.Color]::FromArgb(30, 31, 34)
    $nav = [System.Drawing.Color]::FromArgb(38, 40, 44)
    $surface = [System.Drawing.Color]::FromArgb(43, 45, 49)
    $surfaceAlt = [System.Drawing.Color]::FromArgb(38, 40, 44)
    $border = [System.Drawing.Color]::FromArgb(58, 61, 67)
    $text = [System.Drawing.Color]::FromArgb(242, 243, 245)
    $muted = [System.Drawing.Color]::FromArgb(166, 173, 184)
    $accent = [System.Drawing.Color]::FromArgb(59, 130, 246)
    $accentHover = [System.Drawing.Color]::FromArgb(90, 151, 248)
    $hover = [System.Drawing.Color]::FromArgb(52, 55, 61)
    $dangerText = [System.Drawing.Color]::FromArgb(240, 160, 160)
    $dangerHover = [System.Drawing.Color]::FromArgb(64, 48, 50)

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Ikari Tools - Windows 10'
    $form.ClientSize = New-Object System.Drawing.Size(1180, 760)
    $form.MinimumSize = New-Object System.Drawing.Size(1120, 700)
    $form.StartPosition = 'CenterScreen'
    $form.BackColor = $bg
    $form.ForeColor = $text
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)

    # ------------------------------------------------------------------
    # Layout raiz: cabecalho, conteudo, rodape
    # ------------------------------------------------------------------
    $root = New-Object System.Windows.Forms.TableLayoutPanel
    $root.Dock = 'Fill'
    $root.ColumnCount = 1
    $root.RowCount = 3
    $root.BackColor = $bg
    $rootRowHeader = New-Object System.Windows.Forms.RowStyle
    $rootRowHeader.SizeType = 'Absolute'
    $rootRowHeader.Height = 72
    $rootRowContent = New-Object System.Windows.Forms.RowStyle
    $rootRowContent.SizeType = 'Percent'
    $rootRowContent.Height = 100
    $rootRowFooter = New-Object System.Windows.Forms.RowStyle
    $rootRowFooter.SizeType = 'Absolute'
    $rootRowFooter.Height = 104
    [void]$root.RowStyles.Add($rootRowHeader)
    [void]$root.RowStyles.Add($rootRowContent)
    [void]$root.RowStyles.Add($rootRowFooter)
    $form.Controls.Add($root)

    # ------------------------------------------------------------------
    # Cabecalho
    # ------------------------------------------------------------------
    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = 'Fill'
    $header.BackColor = $nav
    $header.Margin = New-Object System.Windows.Forms.Padding(0)
    $root.Controls.Add($header, 0, 0)

    $mark = New-Object System.Windows.Forms.Label
    $mark.Text = [string][char]0xE9D9
    $mark.Font = New-Object System.Drawing.Font('Segoe MDL2 Assets', 16)
    $mark.ForeColor = $accent
    $mark.BackColor = [System.Drawing.Color]::FromArgb(40, 54, 78)
    $mark.TextAlign = 'MiddleCenter'
    $mark.Size = New-Object System.Drawing.Size(38, 38)
    $mark.Location = New-Object System.Drawing.Point(20, 17)
    Set-OtimizaRoundedRegion -Control $mark -Radius 9
    $header.Controls.Add($mark)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'Ikari Tools'
    $title.Font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
    $title.ForeColor = $text
    $title.AutoSize = $true
    $title.Location = New-Object System.Drawing.Point(70, 10)
    $header.Controls.Add($title)

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = 'Ajustes com backup e reversao para Windows 10'
    $subtitle.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)
    $subtitle.ForeColor = $muted
    $subtitle.AutoSize = $true
    $subtitle.Location = New-Object System.Drawing.Point(72, 40)
    $header.Controls.Add($subtitle)

    $adminText = if (Test-IsAdmin) { 'ADMINISTRADOR' } else { 'SEM ELEVACAO' }
    $adminColor = if (Test-IsAdmin) { [System.Drawing.Color]::FromArgb(130, 200, 158) } else { [System.Drawing.Color]::FromArgb(226, 192, 122) }
    $adminHost = New-Object System.Windows.Forms.Panel
    $adminHost.Dock = 'Right'
    $adminHost.Width = 176
    $adminHost.BackColor = $nav
    $header.Controls.Add($adminHost)

    $adminLabel = New-Object System.Windows.Forms.Label
    $adminLabel.Text = $adminText
    $adminLabel.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
    $adminLabel.ForeColor = $adminColor
    $adminLabel.BackColor = [System.Drawing.Color]::FromArgb(46, 49, 55)
    $adminLabel.TextAlign = 'MiddleCenter'
    $adminLabel.Size = New-Object System.Drawing.Size(146, 28)
    $adminLabel.Location = New-Object System.Drawing.Point(15, 22)
    Set-OtimizaRoundedRegion -Control $adminLabel -Radius 14
    $adminHost.Controls.Add($adminLabel)

    $headerLine = New-Object System.Windows.Forms.Panel
    $headerLine.Dock = 'Bottom'
    $headerLine.Height = 1
    $headerLine.BackColor = $border
    $header.Controls.Add($headerLine)
    $headerLine.BringToFront()

    # ------------------------------------------------------------------
    # Rodape: botoes, opcoes, status
    # ------------------------------------------------------------------
    $footer = New-Object System.Windows.Forms.TableLayoutPanel
    $footer.Dock = 'Fill'
    $footer.ColumnCount = 1
    $footer.RowCount = 3
    $footer.BackColor = $nav
    $footer.Margin = New-Object System.Windows.Forms.Padding(0)
    $footerRowButtons = New-Object System.Windows.Forms.RowStyle
    $footerRowButtons.SizeType = 'Absolute'
    $footerRowButtons.Height = 58
    $footerRowOptions = New-Object System.Windows.Forms.RowStyle
    $footerRowOptions.SizeType = 'Absolute'
    $footerRowOptions.Height = 26
    $footerRowStatus = New-Object System.Windows.Forms.RowStyle
    $footerRowStatus.SizeType = 'Absolute'
    $footerRowStatus.Height = 20
    [void]$footer.RowStyles.Add($footerRowButtons)
    [void]$footer.RowStyles.Add($footerRowOptions)
    [void]$footer.RowStyles.Add($footerRowStatus)
    $root.Controls.Add($footer, 0, 2)

    $buttons = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttons.Dock = 'Fill'
    $buttons.Padding = New-Object System.Windows.Forms.Padding(14, 11, 14, 0)
    $buttons.WrapContents = $false
    $buttons.BackColor = $nav
    $buttons.Margin = New-Object System.Windows.Forms.Padding(0)
    $footer.Controls.Add($buttons, 0, 0)

    function New-Button {
        param(
            [string]$Text,
            [System.Drawing.Color]$BackColor,
            [System.Drawing.Color]$ForeColor = [System.Drawing.Color]::White,
            [System.Drawing.Color]$Hover = $BackColor,
            [int]$Width = 0
        )
        $button = New-Object System.Windows.Forms.Button
        $button.Text = $Text
        $button.Height = 34
        if ($Width -gt 0) { $button.Width = $Width } else { $button.AutoSize = $true }
        $button.FlatStyle = 'Flat'
        $button.FlatAppearance.BorderSize = 0
        $button.FlatAppearance.MouseOverBackColor = $Hover
        $button.FlatAppearance.MouseDownBackColor = $Hover
        $button.BackColor = $BackColor
        $button.ForeColor = $ForeColor
        $button.Font = New-Object System.Drawing.Font('Segoe UI', 9)
        $button.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
        $button.Cursor = [System.Windows.Forms.Cursors]::Hand
        $button.UseVisualStyleBackColor = $false
        if ($button.Width -gt 4) {
            Set-OtimizaRoundedRegion -Control $button -Radius 8
        }
        return $button
    }

    $applyButton = New-Button 'Aplicar selecionados' $accent -Hover $accentHover -Width 172
    $safeButton = New-Button 'Preset seguro' $surface -Hover $hover -Width 132
    $balancedButton = New-Button 'Preset equilibrado' $surface -Hover $hover -Width 158
    $extremeButton = New-Button 'Preset extremo' $surface -Hover $hover -Width 138
    $restorePointButton = New-Button 'Criar ponto de restauracao' $surface -Hover $hover -Width 210
    $restoreButton = New-Button 'Restaurar tudo' $surface -ForeColor $dangerText -Hover $dangerHover -Width 140
    $buttons.Controls.AddRange([System.Windows.Forms.Control[]]@(
        $applyButton, $safeButton, $balancedButton, $extremeButton, $restorePointButton, $restoreButton
    ))

    $options = New-Object System.Windows.Forms.TableLayoutPanel
    $options.Dock = 'Fill'
    $options.ColumnCount = 2
    $options.RowCount = 1
    $options.BackColor = $nav
    $options.Margin = New-Object System.Windows.Forms.Padding(0)
    $optionsRow = New-Object System.Windows.Forms.RowStyle
    $optionsRow.SizeType = 'Percent'
    $optionsRow.Height = 100
    [void]$options.RowStyles.Add($optionsRow)
    $optionsColLeft = New-Object System.Windows.Forms.ColumnStyle
    $optionsColLeft.SizeType = 'Percent'
    $optionsColLeft.Width = 100
    $optionsColRight = New-Object System.Windows.Forms.ColumnStyle
    $optionsColRight.SizeType = 'Absolute'
    $optionsColRight.Width = 300
    [void]$options.ColumnStyles.Add($optionsColLeft)
    [void]$options.ColumnStyles.Add($optionsColRight)
    $footer.Controls.Add($options, 0, 1)

    $restorePointCheck = New-Object System.Windows.Forms.CheckBox
    $restorePointCheck.Text = 'Criar ponto de restauracao antes de aplicar'
    $restorePointCheck.Checked = -not $script:SkipRestorePoint
    $restorePointCheck.AutoSize = $true
    $restorePointCheck.Margin = New-Object System.Windows.Forms.Padding(15, 2, 0, 2)
    $restorePointCheck.ForeColor = $muted
    $restorePointCheck.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)
    $options.Controls.Add($restorePointCheck, 0, 0)

    $backupHint = New-Object System.Windows.Forms.Label
    $backupHint.Text = 'Backup automatico em state.json'
    $backupHint.Dock = 'Fill'
    $backupHint.TextAlign = 'MiddleRight'
    $backupHint.Padding = New-Object System.Windows.Forms.Padding(0, 0, 15, 0)
    $backupHint.Margin = New-Object System.Windows.Forms.Padding(0)
    $backupHint.ForeColor = $muted
    $backupHint.Font = New-Object System.Drawing.Font('Segoe UI', 8)
    $options.Controls.Add($backupHint, 1, 0)

    $statusRow = New-Object System.Windows.Forms.TableLayoutPanel
    $statusRow.Dock = 'Fill'
    $statusRow.ColumnCount = 2
    $statusRow.RowCount = 1
    $statusRow.BackColor = $nav
    $statusRow.Margin = New-Object System.Windows.Forms.Padding(0)
    $statusRowRow = New-Object System.Windows.Forms.RowStyle
    $statusRowRow.SizeType = 'Percent'
    $statusRowRow.Height = 100
    [void]$statusRow.RowStyles.Add($statusRowRow)
    $statusColLeft = New-Object System.Windows.Forms.ColumnStyle
    $statusColLeft.SizeType = 'Percent'
    $statusColLeft.Width = 100
    $statusColRight = New-Object System.Windows.Forms.ColumnStyle
    $statusColRight.SizeType = 'Absolute'
    $statusColRight.Width = 220
    [void]$statusRow.ColumnStyles.Add($statusColLeft)
    [void]$statusRow.ColumnStyles.Add($statusColRight)
    $footer.Controls.Add($statusRow, 0, 2)

    $statusLabel = New-Object System.Windows.Forms.Label
    $statusLabel.Dock = 'Fill'
    $statusLabel.TextAlign = 'MiddleLeft'
    $statusLabel.Padding = New-Object System.Windows.Forms.Padding(15, 0, 0, 0)
    $statusLabel.Font = New-Object System.Drawing.Font('Segoe UI', 8)
    $statusLabel.ForeColor = $muted
    $statusLabel.BackColor = $nav
    $statusLabel.Margin = New-Object System.Windows.Forms.Padding(0)
    $statusRow.Controls.Add($statusLabel, 0, 0)

    $osVersion = [System.Environment]::OSVersion.Version
    $osLabel = New-Object System.Windows.Forms.Label
    $osLabel.Text = "Windows 10 (build $($osVersion.Build))"
    $osLabel.Dock = 'Fill'
    $osLabel.TextAlign = 'MiddleRight'
    $osLabel.Padding = New-Object System.Windows.Forms.Padding(0, 0, 15, 0)
    $osLabel.Font = New-Object System.Drawing.Font('Segoe UI', 8)
    $osLabel.ForeColor = $muted
    $osLabel.BackColor = $nav
    $osLabel.Margin = New-Object System.Windows.Forms.Padding(0)
    $statusRow.Controls.Add($osLabel, 1, 0)

    # ------------------------------------------------------------------
    # Conteudo: navegacao lateral + area principal
    # ------------------------------------------------------------------
    $content = New-Object System.Windows.Forms.TableLayoutPanel
    $content.Dock = 'Fill'
    $content.ColumnCount = 2
    $content.RowCount = 1
    $content.BackColor = $bg
    $content.Margin = New-Object System.Windows.Forms.Padding(0)
    $contentColLeft = New-Object System.Windows.Forms.ColumnStyle
    $contentColLeft.SizeType = 'Absolute'
    $contentColLeft.Width = 232
    $contentColRight = New-Object System.Windows.Forms.ColumnStyle
    $contentColRight.SizeType = 'Percent'
    $contentColRight.Width = 100
    [void]$content.ColumnStyles.Add($contentColLeft)
    [void]$content.ColumnStyles.Add($contentColRight)
    $root.Controls.Add($content, 0, 1)

    $left = New-Object System.Windows.Forms.TableLayoutPanel
    $left.Dock = 'Fill'
    $left.ColumnCount = 1
    $left.RowCount = 2
    $left.BackColor = $nav
    $left.Margin = New-Object System.Windows.Forms.Padding(0)
    $leftRowTitle = New-Object System.Windows.Forms.RowStyle
    $leftRowTitle.SizeType = 'Absolute'
    $leftRowTitle.Height = 44
    $leftRowList = New-Object System.Windows.Forms.RowStyle
    $leftRowList.SizeType = 'Percent'
    $leftRowList.Height = 100
    [void]$left.RowStyles.Add($leftRowTitle)
    [void]$left.RowStyles.Add($leftRowList)
    $content.Controls.Add($left, 0, 0)

    $categoryTitle = New-Object System.Windows.Forms.Label
    $categoryTitle.Text = 'CATEGORIAS'
    $categoryTitle.Dock = 'Fill'
    $categoryTitle.TextAlign = 'MiddleLeft'
    $categoryTitle.Padding = New-Object System.Windows.Forms.Padding(18, 0, 0, 0)
    $categoryTitle.ForeColor = $muted
    $categoryTitle.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
    $left.Controls.Add($categoryTitle, 0, 0)

    $categories = @('Todos', 'Performance', 'Privacidade', 'Servicos', 'Rede', 'Limpeza')
    $navIcons = @(
        [string][char]0xE8FD,
        [string][char]0xE9D9,
        [string][char]0xE72E,
        [string][char]0xE713,
        [string][char]0xE968,
        [string][char]0xE74D
    )
    $script:GuiCategoryIcons = $navIcons
    $navState = @{ Hover = -1 }

    $categoryList = New-Object System.Windows.Forms.ListBox
    $categoryList.Dock = 'Fill'
    $categoryList.BorderStyle = 'None'
    $categoryList.BackColor = $nav
    $categoryList.ForeColor = $text
    $categoryList.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $categoryList.ItemHeight = 40
    $categoryList.DrawMode = 'OwnerDrawFixed'
    $categoryList.IntegralHeight = $false
    foreach ($item in $categories) { [void]$categoryList.Items.Add($item) }
    $categoryList.SelectedIndex = 0
    $left.Controls.Add($categoryList, 0, 1)

    $categoryList.Add_MouseMove({
        $point = $categoryList.PointToClient([System.Windows.Forms.Cursor]::Position)
        $index = $categoryList.IndexFromPoint($point)
        if ($index -ne $navState.Hover) {
            $navState.Hover = $index
            $categoryList.Invalidate()
        }
    }.GetNewClosure())

    $categoryList.Add_MouseLeave({
        $navState.Hover = -1
        $categoryList.Invalidate()
    }.GetNewClosure())

    $categoryList.Add_DrawItem({
        param($sender, $e)
        if ($e.Index -lt 0) { return }
        $g = $e.Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

        $selected = ([int]($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0)
        $hovered = ($e.Index -eq $navState.Hover)
        $pillX = $e.Bounds.X + 10
        $pillY = $e.Bounds.Y + 6
        $pillW = $e.Bounds.Width - 20
        $pillH = $e.Bounds.Height - 12

        if ($pillW -gt 4 -and $pillH -gt 4) {
            $pillPath = New-OtimizaRoundPath -Width $pillW -Height $pillH -Radius 8
            if ($selected) {
                $pillBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(44, 59, 84))
            }
            elseif ($hovered) {
                $pillBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(48, 51, 57))
            }
            else {
                $pillBrush = $null
            }
            if ($null -ne $pillBrush) {
                $g.TranslateTransform([float]$pillX, [float]$pillY)
                $g.FillPath($pillBrush, $pillPath)
                $g.ResetTransform()
                $pillBrush.Dispose()
            }
            $pillPath.Dispose()
        }

        $iconColor = if ($selected) { $accent } elseif ($hovered) { $text } else { $muted }
        $iconFont = New-Object System.Drawing.Font('Segoe MDL2 Assets', 11)
        $iconBrush = New-Object System.Drawing.SolidBrush($iconColor)
        $icon = $navIcons[$e.Index]
        $g.DrawString($icon, $iconFont, $iconBrush, ($e.Bounds.X + 24), ($e.Bounds.Y + 12))
        $iconFont.Dispose()
        $iconBrush.Dispose()

        $textColor = if ($selected -or $hovered) { $text } else { [System.Drawing.Color]::FromArgb(205, 211, 220) }
        $textBrush = New-Object System.Drawing.SolidBrush($textColor)
        $g.DrawString([string]$sender.Items[$e.Index], $sender.Font, $textBrush, ($e.Bounds.X + 54), ($e.Bounds.Y + 11))
        $textBrush.Dispose()
    }.GetNewClosure())

    $right = New-Object System.Windows.Forms.TableLayoutPanel
    $right.Dock = 'Fill'
    $right.ColumnCount = 1
    $right.RowCount = 3
    $right.BackColor = $bg
    $right.Margin = New-Object System.Windows.Forms.Padding(0)
    $rightRowSearch = New-Object System.Windows.Forms.RowStyle
    $rightRowSearch.SizeType = 'Absolute'
    $rightRowSearch.Height = 46
    $rightRowGrid = New-Object System.Windows.Forms.RowStyle
    $rightRowGrid.SizeType = 'Percent'
    $rightRowGrid.Height = 100
    $rightRowLog = New-Object System.Windows.Forms.RowStyle
    $rightRowLog.SizeType = 'Absolute'
    $rightRowLog.Height = 180
    [void]$right.RowStyles.Add($rightRowSearch)
    [void]$right.RowStyles.Add($rightRowGrid)
    [void]$right.RowStyles.Add($rightRowLog)
    $content.Controls.Add($right, 1, 0)

    # Barra de busca + contador
    $searchCard = New-Object System.Windows.Forms.Panel
    $searchCard.Dock = 'Fill'
    $searchCard.BackColor = $border
    $searchCard.Padding = New-Object System.Windows.Forms.Padding(1)
    $searchCard.Margin = New-Object System.Windows.Forms.Padding(14, 8, 14, 8)
    Set-OtimizaCardStyle -Control $searchCard -Radius 8 -BorderColor $border -FillColor $surface
    $right.Controls.Add($searchCard, 0, 0)

    $searchHost = New-Object System.Windows.Forms.TableLayoutPanel
    $searchHost.Dock = 'Fill'
    $searchHost.ColumnCount = 3
    $searchHost.RowCount = 1
    $searchHost.BackColor = $surface
    $searchColIcon = New-Object System.Windows.Forms.ColumnStyle
    $searchColIcon.SizeType = 'Absolute'
    $searchColIcon.Width = 32
    $searchColText = New-Object System.Windows.Forms.ColumnStyle
    $searchColText.SizeType = 'Percent'
    $searchColText.Width = 100
    $searchColCount = New-Object System.Windows.Forms.ColumnStyle
    $searchColCount.SizeType = 'Absolute'
    $searchColCount.Width = 140
    [void]$searchHost.ColumnStyles.Add($searchColIcon)
    [void]$searchHost.ColumnStyles.Add($searchColText)
    [void]$searchHost.ColumnStyles.Add($searchColCount)
    $searchCard.Controls.Add($searchHost)

    $searchIcon = New-Object System.Windows.Forms.Label
    $searchIcon.Text = [string][char]0xE721
    $searchIcon.Font = New-Object System.Drawing.Font('Segoe MDL2 Assets', 9)
    $searchIcon.ForeColor = $muted
    $searchIcon.Dock = 'Fill'
    $searchIcon.TextAlign = 'MiddleCenter'
    $searchHost.Controls.Add($searchIcon, 0, 0)

    $searchBox = New-Object System.Windows.Forms.TextBox
    $searchBox.BorderStyle = 'None'
    $searchBox.BackColor = $surface
    $searchBox.ForeColor = $muted
    $searchBox.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
    $searchBox.Dock = 'Fill'
    $searchBox.Text = 'Buscar ajuste...'
    $searchHost.Controls.Add($searchBox, 1, 0)

    $countLabel = New-Object System.Windows.Forms.Label
    $countLabel.Dock = 'Fill'
    $countLabel.TextAlign = 'MiddleRight'
    $countLabel.Padding = New-Object System.Windows.Forms.Padding(0, 0, 12, 0)
    $countLabel.ForeColor = $muted
    $countLabel.Font = New-Object System.Drawing.Font('Segoe UI', 8)
    $searchHost.Controls.Add($countLabel, 2, 0)

    # Grade em um "cartao" com borda de 1px
    $gridCard = New-Object System.Windows.Forms.Panel
    $gridCard.Dock = 'Fill'
    $gridCard.BackColor = $border
    $gridCard.Padding = New-Object System.Windows.Forms.Padding(1)
    $gridCard.Margin = New-Object System.Windows.Forms.Padding(14, 0, 14, 10)
    Set-OtimizaCardStyle -Control $gridCard -Radius 10 -BorderColor $border -FillColor $surface
    $right.Controls.Add($gridCard, 0, 1)

    $grid = New-Object System.Windows.Forms.DataGridView
    $grid.Dock = 'Fill'
    $grid.BackgroundColor = $surface
    $grid.BorderStyle = 'None'
    $grid.GridColor = [System.Drawing.Color]::FromArgb(52, 55, 61)
    $grid.CellBorderStyle = 'SingleHorizontal'
    $grid.RowHeadersVisible = $false
    $grid.AllowUserToAddRows = $false
    $grid.AllowUserToDeleteRows = $false
    $grid.AllowUserToResizeRows = $false
    $grid.AllowUserToOrderColumns = $false
    $grid.SelectionMode = 'FullRowSelect'
    $grid.MultiSelect = $false
    $grid.AutoSizeColumnsMode = 'Fill'
    $grid.EnableHeadersVisualStyles = $false
    $grid.ColumnHeadersHeight = 36
    $grid.ColumnHeadersHeightSizeMode = 'DisableResizing'
    $grid.ColumnHeadersBorderStyle = 'Single'
    $grid.RowTemplate.Height = 40
    $grid.ColumnHeadersDefaultCellStyle.BackColor = $surfaceAlt
    $grid.ColumnHeadersDefaultCellStyle.ForeColor = $muted
    $grid.ColumnHeadersDefaultCellStyle.SelectionBackColor = $surfaceAlt
    $grid.ColumnHeadersDefaultCellStyle.Font = New-Object System.Drawing.Font('Segoe UI', 8.5, [System.Drawing.FontStyle]::Bold)
    $grid.ColumnHeadersDefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(6, 0, 0, 0)
    $grid.DefaultCellStyle.BackColor = $surface
    $grid.DefaultCellStyle.ForeColor = $text
    $grid.DefaultCellStyle.SelectionBackColor = [System.Drawing.Color]::FromArgb(49, 68, 94)
    $grid.DefaultCellStyle.SelectionForeColor = $text
    $grid.DefaultCellStyle.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $grid.DefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(4, 0, 4, 0)
    $grid.AlternatingRowsDefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(46, 48, 53)
    $gridCard.Controls.Add($grid)

    $checkColumn = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
    $checkColumn.Name = 'Selected'
    $checkColumn.HeaderText = ''
    $checkColumn.Width = 40
    $checkColumn.FillWeight = 3
    $checkColumn.SortMode = 'NotSortable'
    $checkColumn.FlatStyle = 'Flat'
    $checkColumn.DefaultCellStyle.Alignment = 'MiddleCenter'
    $nameColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $nameColumn.Name = 'Name'
    $nameColumn.HeaderText = 'Ajuste'
    $nameColumn.FillWeight = 28
    $nameColumn.MinimumWidth = 180
    $nameColumn.ReadOnly = $true
    $categoryColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $categoryColumn.Name = 'Category'
    $categoryColumn.HeaderText = 'Categoria'
    $categoryColumn.FillWeight = 12
    $categoryColumn.MinimumWidth = 115
    $categoryColumn.ReadOnly = $true
    $riskColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $riskColumn.Name = 'Risk'
    $riskColumn.HeaderText = 'Risco'
    $riskColumn.FillWeight = 8
    $riskColumn.MinimumWidth = 75
    $riskColumn.ReadOnly = $true
    $descriptionColumn = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $descriptionColumn.Name = 'Description'
    $descriptionColumn.HeaderText = 'O que faz'
    $descriptionColumn.FillWeight = 52
    $descriptionColumn.MinimumWidth = 220
    $descriptionColumn.ReadOnly = $true
    [void]$grid.Columns.AddRange([System.Windows.Forms.DataGridViewColumn[]]@(
        $checkColumn, $nameColumn, $categoryColumn, $riskColumn, $descriptionColumn
    ))

    # Log em outro "cartao"
    $logCard = New-Object System.Windows.Forms.Panel
    $logCard.Dock = 'Fill'
    $logCard.BackColor = $border
    $logCard.Padding = New-Object System.Windows.Forms.Padding(1)
    $logCard.Margin = New-Object System.Windows.Forms.Padding(14, 0, 14, 12)
    Set-OtimizaCardStyle -Control $logCard -Radius 10 -BorderColor $border -FillColor ([System.Drawing.Color]::FromArgb(27, 29, 33))
    $right.Controls.Add($logCard, 0, 2)

    $logPanel = New-Object System.Windows.Forms.TableLayoutPanel
    $logPanel.Dock = 'Fill'
    $logPanel.ColumnCount = 1
    $logPanel.RowCount = 2
    $logPanel.BackColor = [System.Drawing.Color]::FromArgb(27, 29, 33)
    $logRowTitle = New-Object System.Windows.Forms.RowStyle
    $logRowTitle.SizeType = 'Absolute'
    $logRowTitle.Height = 28
    $logRowBox = New-Object System.Windows.Forms.RowStyle
    $logRowBox.SizeType = 'Percent'
    $logRowBox.Height = 100
    [void]$logPanel.RowStyles.Add($logRowTitle)
    [void]$logPanel.RowStyles.Add($logRowBox)
    $logCard.Controls.Add($logPanel)

    $logHeader = New-Object System.Windows.Forms.TableLayoutPanel
    $logHeader.Dock = 'Fill'
    $logHeader.ColumnCount = 2
    $logHeader.RowCount = 1
    $logHeader.BackColor = $surfaceAlt
    $logColTitle = New-Object System.Windows.Forms.ColumnStyle
    $logColTitle.SizeType = 'Percent'
    $logColTitle.Width = 100
    $logColLink = New-Object System.Windows.Forms.ColumnStyle
    $logColLink.SizeType = 'Absolute'
    $logColLink.Width = 110
    [void]$logHeader.ColumnStyles.Add($logColTitle)
    [void]$logHeader.ColumnStyles.Add($logColLink)
    $logPanel.Controls.Add($logHeader, 0, 0)

    $logTitle = New-Object System.Windows.Forms.Label
    $logTitle.Text = 'LOG'
    $logTitle.Dock = 'Fill'
    $logTitle.TextAlign = 'MiddleLeft'
    $logTitle.Padding = New-Object System.Windows.Forms.Padding(12, 0, 0, 0)
    $logTitle.ForeColor = $muted
    $logTitle.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
    $logHeader.Controls.Add($logTitle, 0, 0)

    $logLink = New-Object System.Windows.Forms.LinkLabel
    $logLink.Text = 'Abrir pasta'
    $logLink.Dock = 'Fill'
    $logLink.TextAlign = 'MiddleRight'
    $logLink.Padding = New-Object System.Windows.Forms.Padding(0, 0, 12, 0)
    $logLink.LinkColor = $accent
    $logLink.ActiveLinkColor = $accentHover
    $logLink.VisitedLinkColor = $accent
    $logLink.LinkBehavior = 'HoverUnderline'
    $logLink.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)
    $logHeader.Controls.Add($logLink, 1, 0)

    $logBox = New-Object System.Windows.Forms.RichTextBox
    $logBox.Dock = 'Fill'
    $logBox.ReadOnly = $true
    $logBox.BackColor = [System.Drawing.Color]::FromArgb(27, 29, 33)
    $logBox.ForeColor = [System.Drawing.Color]::FromArgb(200, 207, 216)
    $logBox.BorderStyle = 'None'
    $logBox.Font = New-Object System.Drawing.Font('Consolas', 8.75)
    $logPanel.Controls.Add($logBox, 0, 1)
    $script:GuiLog = $logBox

    # ------------------------------------------------------------------
    # Estado e eventos
    # ------------------------------------------------------------------
    $script:GuiGrid = $grid
    $script:GuiStatus = $statusLabel
    $script:GuiCategoryList = $categoryList
    $script:GuiSearchBox = $searchBox
    $script:GuiCountLabel = $countLabel

    $script:GuiSelected = @{}
    foreach ($tweak in $script:Tweaks) {
        $script:GuiSelected[$tweak.Id] = $false
    }
    $selectedState = $script:GuiSelected
    $allTweaks = $script:Tweaks
    $logDir = $script:LogDir

    Update-OtimizaGridFilter

    $categoryList.Add_SelectedIndexChanged({
        Update-OtimizaGridFilter
    }.GetNewClosure())

    $searchBox.Add_GotFocus({
        if ($searchBox.Text -eq 'Buscar ajuste...') {
            $searchBox.Text = ''
            $searchBox.ForeColor = $text
        }
    }.GetNewClosure())

    $searchBox.Add_LostFocus({
        if ([string]::IsNullOrWhiteSpace($searchBox.Text)) {
            $searchBox.Text = 'Buscar ajuste...'
            $searchBox.ForeColor = $muted
        }
    }.GetNewClosure())

    $searchBox.Add_TextChanged({
        Update-OtimizaGridFilter
    }.GetNewClosure())

    $grid.Add_CurrentCellDirtyStateChanged({
        if ($grid.IsCurrentCellDirty) {
            $grid.CommitEdit([System.Windows.Forms.DataGridViewDataErrorContexts]::Commit)
        }
    }.GetNewClosure())

    $grid.Add_CellValueChanged({
        # Sincroniza o estado marcado com o dicionario, inclusive apos filtrar.
        foreach ($row in $grid.Rows) {
            if ($null -ne $row.Tag) {
                $selectedState[$row.Tag.Id] = [bool]$row.Cells['Selected'].Value
            }
        }
        Update-OtimizaGuiStatus
    }.GetNewClosure())

    $safeButton.Add_Click({ Set-OtimizaPresetSelection -MaxLevel 1 }.GetNewClosure())
    $balancedButton.Add_Click({ Set-OtimizaPresetSelection -MaxLevel 2 }.GetNewClosure())
    $extremeButton.Add_Click({
        $answer = [System.Windows.Forms.MessageBox]::Show(
            'O preset extremo inclui servicos e ajustes que podem quebrar busca, impressao ou hibernacao. Continuar?',
            'Preset extremo', 'YesNo', 'Warning')
        if ($answer -eq 'Yes') { Set-OtimizaPresetSelection -MaxLevel 3 }
    }.GetNewClosure())

    $applyButton.Add_Click({
        $selectedIds = @($selectedState.Keys | Where-Object { $selectedState[$_] -eq $true })
        if ($selectedIds.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show('Selecione ao menos um ajuste.', 'Ikari Tools')
            return
        }
        $selectedTweaks = @($allTweaks | Where-Object { $selectedIds -contains $_.Id })
        $high = @($selectedTweaks | Where-Object { $_.Risk -eq 'Alto' })
        $pointText = if ($restorePointCheck.Checked) { 'Ponto de restauracao: sera tentado.' } else { 'Ponto de restauracao: DESATIVADO.' }
        $message = "Aplicar $($selectedIds.Count) ajuste(s)?`n`nUm backup sera salvo em state.json.`n$pointText"
        if ($high.Count -gt 0) {
            $message += "`n`nATENCAO: $($high.Count) ajuste(s) de risco alto."
        }
        $answer = [System.Windows.Forms.MessageBox]::Show($message, 'Confirmar', 'YesNo', 'Warning')
        if ($answer -ne 'Yes') { return }

        $logBox.Clear()
        if ($restorePointCheck.Checked) {
            New-OtimizaRestorePoint | Out-Null
        }
        else {
            Write-Log 'ponto de restauracao ignorado (opcao desmarcada)' 'WARN'
        }
        Invoke-Tweaks -Ids $selectedIds | Out-Null
        [System.Windows.Forms.MessageBox]::Show('Concluido. Veja o log.', 'Ikari Tools')
    }.GetNewClosure())

    $restorePointButton.Add_Click({
        New-OtimizaRestorePoint | Out-Null
        [System.Windows.Forms.MessageBox]::Show('Ponto de restauracao solicitado. Veja o log para o resultado.', 'Ikari Tools')
    }.GetNewClosure())

    $restoreButton.Add_Click({
        $answer = [System.Windows.Forms.MessageBox]::Show(
            'Restaurar tudo que o Ikari Tools alterou?', 'Restaurar', 'YesNo', 'Warning')
        if ($answer -eq 'Yes') {
            Restore-All
            [System.Windows.Forms.MessageBox]::Show('Restauracao concluida. Reinicie para aplicar tudo.', 'Ikari Tools')
        }
    }.GetNewClosure())

    $logLink.Add_Click({
        Start-Process -FilePath 'explorer.exe' -ArgumentList $logDir
    }.GetNewClosure())

    Update-OtimizaGuiStatus
    Write-Log 'interface iniciada' 'OK'
    [void]$form.ShowDialog()
}
