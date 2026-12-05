# IkariTools - aplicativo de otimizacao para Windows 10.
# Este arquivo e iniciado pelo atalho instalado (IkariTools.exe), que abre a GUI
# sem console. Os modos extras abaixo existem apenas para desenvolvimento e
# testes; o usuario final nao precisa deles.
#
# Desenvolvimento:
#   powershell -ExecutionPolicy Bypass -File IkariTools.ps1                (GUI)
#   powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode List
#   powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Status
#   powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Apply -Preset Balanced
#   powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Restore

[CmdletBinding()]
param(
    [ValidateSet('Gui', 'List', 'Status', 'Apply', 'Restore')]
    [string]$Mode = 'Gui',

    [ValidateSet('Safe', 'Balanced', 'Extreme')]
    [string]$Preset = 'Balanced',

    [string[]]$Tweak,

    [switch]$DryRun,
    [switch]$NoRestorePoint,
    [switch]$NoElevate,
    [switch]$Elevated
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSCommandPath

. (Join-Path $root 'src\Common.ps1')
. (Join-Path $root 'src\Tweaks.ps1')
. (Join-Path $root 'src\Engine.ps1')

$requiresAdmin = $Mode -in @('Gui', 'Apply', 'Restore')
if ($requiresAdmin -and -not (Test-IsAdmin) -and -not $NoElevate -and -not $Elevated) {
    $powerShell = Join-Path $PSHOME 'powershell.exe'
    $arguments = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-WindowStyle', 'Hidden',
        '-File', "`"$PSCommandPath`"",
        '-Mode', $Mode,
        '-Preset', $Preset,
        '-Elevated'
    )
    if ($NoRestorePoint) { $arguments += '-NoRestorePoint' }
    if ($DryRun) { $arguments += '-DryRun' }
    foreach ($id in $Tweak) {
        $arguments += @('-Tweak', "`"$id`"")
    }

    Write-Host 'Solicitando elevacao (UAC)...' -ForegroundColor Yellow
    Start-Process -FilePath $powerShell -Verb RunAs -ArgumentList $arguments
    return
}

Initialize-State
$script:SkipRestorePoint = [bool]$NoRestorePoint

switch ($Mode) {
    'List' {
        Show-TweakList
    }
    'Status' {
        Show-Status
    }
    'Apply' {
        if (-not $DryRun -and -not $NoRestorePoint) {
            New-OtimizaRestorePoint | Out-Null
        }
        if ($Tweak.Count -gt 0) {
            Invoke-Tweaks -Ids $Tweak -DryRun:$DryRun | Out-Null
        }
        else {
            Invoke-Tweaks -Preset $Preset -DryRun:$DryRun | Out-Null
        }
    }
    'Restore' {
        Restore-All
    }
    'Gui' {
        . (Join-Path $root 'src\Gui.ps1')
        Show-IkariToolsGui
    }
}
