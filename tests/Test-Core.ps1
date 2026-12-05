$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

. (Join-Path $root 'src\Common.ps1')
. (Join-Path $root 'src\Tweaks.ps1')
. (Join-Path $root 'src\Engine.ps1')

$testState = Join-Path $env:TEMP 'IkariTools-test-state.json'
$script:StatePath = $testState
$script:State = $null
Remove-Item -LiteralPath $testState -Force -ErrorAction SilentlyContinue
Initialize-State

$testPath = 'HKCU:\Software\IkariToolsTest'
Remove-Item -LiteralPath $testPath -Recurse -Force -ErrorAction SilentlyContinue

Set-RegValue -Path $testPath -Name 'Foo' -Value 1 -Type DWord
$value = (Get-ItemProperty -LiteralPath $testPath -Name 'Foo').Foo
if ($value -ne 1) { throw 'Set-RegValue nao gravou o valor' }
if (-not $script:State.registry.ContainsKey("$testPath|Foo")) { throw 'backup de registro nao foi criado' }

Restore-RegValue -Path $testPath -Name 'Foo'
$remaining = Get-ItemProperty -LiteralPath $testPath -Name 'Foo' -ErrorAction SilentlyContinue
if ($null -ne $remaining) { throw 'Restore-RegValue nao removeu o valor' }

Remove-Item -LiteralPath $testPath -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $testState -Force -ErrorAction SilentlyContinue

$safe = Get-PresetIds -Preset Safe
if ($safe -notcontains 'visualfx') { throw 'preset Safe nao contem visualfx' }
if ($safe -contains 'sysmain') { throw 'preset Safe nao pode conter sysmain' }

$extreme = Get-PresetIds -Preset Extreme
if ($extreme -notcontains 'sysmain') { throw 'preset Extreme deve conter sysmain' }
if ($extreme -contains 'spooler') { throw 'spooler deve ficar fora do preset' }

Write-Output 'Test-Core: OK'
