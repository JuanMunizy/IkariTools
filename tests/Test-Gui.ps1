$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

. (Join-Path $root 'src\Common.ps1')
. (Join-Path $root 'src\Tweaks.ps1')
. (Join-Path $root 'src\Engine.ps1')
. (Join-Path $root 'src\Gui.ps1')

Add-Type -AssemblyName System.Windows.Forms

# Grade "headless" com as mesmas colunas da GUI real.
$grid = New-Object System.Windows.Forms.DataGridView
$grid.AllowUserToAddRows = $false
$check = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$check.Name = 'Selected'
[void]$grid.Columns.Add($check)
foreach ($name in @('Name', 'Category', 'Risk', 'Description')) {
    $col = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $col.Name = $name
    [void]$grid.Columns.Add($col)
}
$script:GuiGrid = $grid
$script:GuiStatus = New-Object System.Windows.Forms.Label

$list = New-Object System.Windows.Forms.ListBox
foreach ($item in @('Todos', 'Performance', 'Privacidade', 'Servicos', 'Rede', 'Limpeza')) {
    [void]$list.Items.Add($item)
}
$script:GuiCategoryList = $list

$script:GuiSelected = @{}
foreach ($tweak in $script:Tweaks) { $script:GuiSelected[$tweak.Id] = $false }

# 1) Todos mostra o catalogo completo.
$list.SelectedIndex = 0
Update-OtimizaGridFilter
if ($grid.Rows.Count -ne $script:Tweaks.Count) {
    throw "filtro Todos: esperado $($script:Tweaks.Count), obtido $($grid.Rows.Count)"
}

# 2) Cada categoria mostra somente os itens dela.
foreach ($category in @('Performance', 'Privacidade', 'Servicos', 'Rede', 'Limpeza')) {
    $list.SelectedItem = $category
    Update-OtimizaGridFilter
    $expected = @($script:Tweaks | Where-Object { $_.Category -eq $category }).Count
    if ($expected -eq 0) { throw "categoria sem itens no catalogo: $category" }
    if ($grid.Rows.Count -ne $expected) {
        throw "filtro ${category}: esperado $expected, obtido $($grid.Rows.Count)"
    }
    foreach ($row in $grid.Rows) {
        if ($row.Cells['Category'].Value -ne $category) {
            throw "linha de categoria errada em ${category}: $($row.Cells['Category'].Value)"
        }
    }
}

# 3) Preset seguro marca os itens corretos e mantem ao trocar de categoria.
$list.SelectedItem = 'Todos'
Update-OtimizaGridFilter
Set-OtimizaPresetSelection -MaxLevel 1
$safeIds = Get-PresetIds -Preset Safe
$checked = @($script:GuiSelected.Keys | Where-Object { $script:GuiSelected[$_] -eq $true })
if ($checked.Count -ne $safeIds.Count) {
    throw "preset seguro: esperado $($safeIds.Count) marcados, obtido $($checked.Count)"
}
if ($script:GuiSelected['sysmain'] -eq $true) { throw 'preset seguro nao pode marcar sysmain' }
if ($script:GuiSelected['visualfx'] -ne $true) { throw 'preset seguro deve marcar visualfx' }

# 4) Trocar de categoria nao perde a selecao feita.
$list.SelectedItem = 'Servicos'
Update-OtimizaGridFilter
if ($script:GuiSelected['visualfx'] -ne $true) { throw 'selecao perdida ao filtrar categoria' }

# 5) Aplicar usa o dicionario global, nao apenas as linhas visiveis.
$list.SelectedItem = 'Performance'
Update-OtimizaGridFilter
$stillSelected = @($script:GuiSelected.Keys | Where-Object { $script:GuiSelected[$_] -eq $true }).Count
if ($stillSelected -ne $safeIds.Count) {
    throw "selecao total mudou ao filtrar: esperado $($safeIds.Count), obtido $stillSelected"
}

Write-Output 'Test-Gui: OK'
