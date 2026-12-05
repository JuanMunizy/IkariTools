# Ikari Tools - funcoes comuns, backup e log.
# Nao desativa Defender, Windows Update, firewall ou aliases de seguranca.

$script:Root = Split-Path -Parent $PSScriptRoot
$script:StatePath = Join-Path $script:Root 'state.json'
$script:LogDir = Join-Path $script:Root 'logs'
$script:BackupDir = Join-Path $script:Root 'backups'
$script:LogPath = Join-Path $script:LogDir ("ikaritools-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$script:GuiLog = $null
$script:State = $null

New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null
New-Item -ItemType Directory -Path $script:BackupDir -Force | Out-Null

function Test-IsAdmin {
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-HashtableDeep {
    param($InputObject)
    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [System.Collections.IDictionary]) {
        $result = @{}
        foreach ($key in $InputObject.Keys) {
            $result[$key] = ConvertTo-HashtableDeep $InputObject[$key]
        }
        return $result
    }
    if ($InputObject -is [System.Management.Automation.PSCustomObject]) {
        $result = @{}
        foreach ($property in $InputObject.PSObject.Properties) {
            $result[$property.Name] = ConvertTo-HashtableDeep $property.Value
        }
        return $result
    }
    if ($InputObject -is [System.Collections.IEnumerable] -and $InputObject -isnot [string]) {
        return @($InputObject | ForEach-Object { ConvertTo-HashtableDeep $_ })
    }
    return $InputObject
}

function Initialize-State {
    if (Test-Path -LiteralPath $script:StatePath) {
        try {
            $raw = Get-Content -LiteralPath $script:StatePath -Raw -Encoding UTF8 | ConvertFrom-Json
            $script:State = ConvertTo-HashtableDeep $raw
        }
        catch {
            $script:State = $null
        }
    }
    if ($null -eq $script:State) {
        $script:State = @{
            version = 1
            createdAt = (Get-Date).ToString('o')
            registry = @{}
            services = @{}
            tasks = @{}
            power = @{}
        }
    }
    foreach ($key in @('registry', 'services', 'tasks', 'power')) {
        if (-not $script:State.ContainsKey($key) -or $null -eq $script:State[$key]) {
            $script:State[$key] = @{}
        }
    }
}

function Save-State {
    $script:State | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $script:StatePath -Encoding UTF8
}

function Write-Log {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR')][string]$Level = 'INFO'
    )
    $line = "[{0}] [{1}] {2}" -f (Get-Date -Format 'HH:mm:ss'), $Level, $Message
    $color = switch ($Level) {
        'OK' { 'Green' }
        'WARN' { 'Yellow' }
        'ERROR' { 'Red' }
        default { 'Gray' }
    }
    Write-Host $line -ForegroundColor $color
    Add-Content -LiteralPath $script:LogPath -Value $line -Encoding UTF8
    if ($null -ne $script:GuiLog -and -not $script:GuiLog.IsDisposed) {
        $script:GuiLog.SelectionColor = [Drawing.Color]::FromName($color)
        $script:GuiLog.AppendText($line + [Environment]::NewLine)
        $script:GuiLog.ScrollToCaret()
    }
}

function Set-RegValue {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)]$Value,
        [ValidateSet('DWord', 'String', 'ExpandString', 'QWord', 'Binary', 'MultiString')][string]$Type = 'DWord'
    )
    $key = "$Path|$Name"
    if (-not $script:State.registry.ContainsKey($key)) {
        $exists = Test-Path -LiteralPath $Path
        $hasValue = $false
        $oldValue = $null
        $oldType = $Type
        if ($exists) {
            $property = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
            if ($null -ne $property) {
                $hasValue = $true
                $oldValue = $property.$Name
                try {
                    $oldType = (Get-Item -LiteralPath $Path).GetValueKind($Name).ToString()
                }
                catch { $oldType = $Type }
            }
        }
        $script:State.registry[$key] = @{
            Path = $Path; Name = $Name; Exists = $exists
            HasValue = $hasValue; OldValue = $oldValue; Type = $oldType
        }
        Save-State
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

function Restore-RegValue {
    param([string]$Path, [string]$Name)
    $key = "$Path|$Name"
    if (-not $script:State.registry.ContainsKey($key)) { return }
    $backup = $script:State.registry[$key]
    try {
        if ($backup.HasValue) {
            if (-not (Test-Path -LiteralPath $backup.Path)) { New-Item -Path $backup.Path -Force | Out-Null }
            New-ItemProperty -LiteralPath $backup.Path -Name $backup.Name -Value $backup.OldValue -PropertyType $backup.Type -Force | Out-Null
        }
        else {
            Remove-ItemProperty -LiteralPath $backup.Path -Name $backup.Name -ErrorAction SilentlyContinue
        }
        Write-Log "restaurado registro: $Name" 'OK'
    }
    catch {
        Write-Log "falha ao restaurar $Name : $($_.Exception.Message)" 'WARN'
    }
    $script:State.registry.Remove($key)
    Save-State
}

function Set-ServiceState {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][ValidateSet('Automatic', 'Manual', 'Disabled')][string]$StartupType
    )
    $service = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $service) {
        Write-Log "servico ausente: $Name" 'WARN'
        return
    }
    if (-not $script:State.services.ContainsKey($Name)) {
        $script:State.services[$Name] = @{
            Name = $Name
            Status = $service.Status.ToString()
            StartType = $service.StartType.ToString()
        }
        Save-State
    }
    Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
    Set-Service -Name $Name -StartupType $StartupType
}

function Restore-ServiceState {
    param([string]$Name)
    if (-not $script:State.services.ContainsKey($Name)) { return }
    $backup = $script:State.services[$Name]
    try {
        Set-Service -Name $backup.Name -StartupType $backup.StartType
        if ($backup.Status -eq 'Running') {
            Start-Service -Name $backup.Name -ErrorAction SilentlyContinue
        }
        Write-Log "restaurado servico: $Name" 'OK'
    }
    catch {
        Write-Log "falha ao restaurar servico $Name : $($_.Exception.Message)" 'WARN'
    }
    $script:State.services.Remove($Name)
    Save-State
}

function Disable-ScheduledTaskSafe {
    param([Parameter(Mandatory = $true)][string]$TaskPath)
    $task = Get-ScheduledTask -TaskPath (Split-Path -Parent $TaskPath) -TaskName (Split-Path -Leaf $TaskPath) -ErrorAction SilentlyContinue
    if ($null -eq $task) {
        Write-Log "tarefa ausente: $TaskPath" 'WARN'
        return
    }
    if (-not $script:State.tasks.ContainsKey($TaskPath)) {
        $script:State.tasks[$TaskPath] = @{ Path = $TaskPath; State = $task.State.ToString() }
        Save-State
    }
    Disable-ScheduledTask -TaskPath $task.TaskPath -TaskName $task.TaskName | Out-Null
}

function Restore-ScheduledTaskState {
    param([string]$TaskPath)
    if (-not $script:State.tasks.ContainsKey($TaskPath)) { return }
    $backup = $script:State.tasks[$TaskPath]
    try {
        $task = Get-ScheduledTask -TaskPath (Split-Path -Parent $backup.Path) -TaskName (Split-Path -Leaf $backup.Path) -ErrorAction SilentlyContinue
        if ($null -ne $task -and $backup.State -ne 'Disabled') {
            Enable-ScheduledTask -TaskPath $task.TaskPath -TaskName $task.TaskName | Out-Null
        }
        Write-Log "restaurada tarefa: $TaskPath" 'OK'
    }
    catch {
        Write-Log "falha ao restaurar tarefa $TaskPath : $($_.Exception.Message)" 'WARN'
    }
    $script:State.tasks.Remove($TaskPath)
    Save-State
}

function Enable-UltimatePerformancePlan {
    $current = (powercfg /getactivescheme) -join ' '
    if (-not $script:State.power.ContainsKey('previous')) {
        $script:State.power['previous'] = $current
        Save-State
    }

    $guid = $null
    if ($script:State.power.ContainsKey('ultimateGuid')) {
        $candidate = [string]$script:State.power['ultimateGuid']
        if ((powercfg /list | Out-String) -match [regex]::Escape($candidate)) {
            $guid = $candidate
        }
    }

    if (-not $guid) {
        $dup = powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>&1 | Out-String
        if ($dup -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
            $guid = $Matches[1]
            $script:State.power['ultimateGuid'] = $guid
            $script:State.power['createdUltimate'] = $true
            Save-State
        }
        else {
            throw 'Nao foi possivel criar o plano Ultimate Performance.'
        }
    }

    powercfg /setactive $guid | Out-Null
    Write-Log "plano de energia ativo: Ultimate Performance ($guid)" 'OK'
}

function Restore-PowerPlan {
    if ($script:State.power.ContainsKey('previous')) {
        $previous = [string]$script:State.power['previous']
        if ($previous -match '([0-9a-fA-F-]{36})') {
            powercfg /setactive $Matches[1] | Out-Null
            Write-Log 'plano de energia anterior restaurado' 'OK'
        }
        $script:State.power.Remove('previous')
    }

    if ($script:State.power.ContainsKey('createdUltimate') -and $script:State.power.ContainsKey('ultimateGuid')) {
        $created = [string]$script:State.power['ultimateGuid']
        powercfg /delete $created 2>&1 | Out-Null
        $script:State.power.Remove('ultimateGuid')
        $script:State.power.Remove('createdUltimate')
        Write-Log 'plano Ultimate criado pelo Ikari Tools removido' 'OK'
    }
    Save-State
}

function New-OtimizaRestorePoint {
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        Checkpoint-Computer -Description 'Ikari Tools' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        Write-Log 'ponto de restauracao criado' 'OK'
        return $true
    }
    catch {
        Write-Log "nao foi possivel criar ponto de restauracao: $($_.Exception.Message)" 'WARN'
        return $false
    }
}

function Invoke-TempCleanup {
    $targets = @($env:TEMP, "$env:SystemRoot\Temp")
    $removed = 0
    $failed = 0
    foreach ($target in $targets) {
        if (-not (Test-Path -LiteralPath $target)) { continue }
        Get-ChildItem -LiteralPath $target -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction Stop
                $removed++
            }
            catch { $failed++ }
        }
    }
    Write-Log "limpeza de temporarios: $removed itens removidos, $failed bloqueados" 'OK'
}

function Clear-RecycleBinSafe {
    try {
        Clear-RecycleBin -Force -ErrorAction Stop
        Write-Log 'lixeira esvaziada' 'OK'
    }
    catch {
        Write-Log "falha ao esvaziar lixeira: $($_.Exception.Message)" 'WARN'
    }
}
