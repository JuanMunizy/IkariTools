# Gera dist\IkariTools-Setup-1.1.0.exe (instalador NSIS).
#
# Uso (apenas para desenvolvimento):
#   powershell -ExecutionPolicy Bypass -File tools\Build-Installer.ps1
#
# Na primeira execucao baixa o makensis (NSIS) e o 7zr para tools\.
# O instalador final nao precisa de nada disso.

[CmdletBinding()]
param(
    [switch]$RebuildApp,
    [switch]$SkipApp
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$installerDir = Join-Path $root 'installer'
$appExe = Join-Path $dist 'IkariTools.exe'
$version = '1.1.0'
$setupExe = Join-Path $dist "IkariTools-Setup-$version.exe"
$buildTools = Join-Path $root 'tools\buildtools'

New-Item -ItemType Directory -Path $dist -Force | Out-Null
New-Item -ItemType Directory -Path $buildTools -Force | Out-Null

function Find-Makensis {
    $candidates = @(
        (Join-Path $root 'tools\nsis\Bin\makensis.exe'),
        (Join-Path $root 'tools\nsis\makensis.exe')
    )
    return $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

function Install-Nsis {
    $sevenZip = Join-Path $buildTools '7zr.exe'
    if (-not (Test-Path -LiteralPath $sevenZip)) {
        Write-Output 'baixando 7zr...'
        Invoke-WebRequest -Uri 'https://www.7-zip.org/a/7zr.exe' -OutFile $sevenZip -UseBasicParsing -TimeoutSec 120
    }

    $archive = Join-Path $buildTools 'nsis-3.0.4.1.7z'
    if (-not (Test-Path -LiteralPath $archive)) {
        Write-Output 'baixando NSIS...'
        $url = 'https://github.com/electron-userland/electron-builder-binaries/releases/download/nsis-3.0.4.1/nsis-3.0.4.1.7z'
        Invoke-WebRequest -Uri $url -OutFile $archive -UseBasicParsing -TimeoutSec 180
    }

    $destination = Join-Path $root 'tools\nsis'
    if (Test-Path -LiteralPath $destination) {
        Remove-Item -LiteralPath $destination -Recurse -Force
    }
    Write-Output 'extraindo NSIS...'
    & $sevenZip x $archive ("-o" + $destination) -y | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "7zr falhou com codigo $LASTEXITCODE" }
}

if (-not $SkipApp) {
    if ($RebuildApp -or -not (Test-Path -LiteralPath $appExe)) {
        Write-Output 'gerando o aplicativo (IkariTools.exe)...'
        & (Join-Path $root 'tools\Build-Exe.ps1')
        if ($LASTEXITCODE -ne 0) { throw "Build-Exe falhou com codigo $LASTEXITCODE" }
    }
}
if (-not (Test-Path -LiteralPath $appExe)) {
    throw "aplicativo ausente: $appExe"
}

$makensis = Find-Makensis
if (-not $makensis) {
    Install-Nsis
    $makensis = Find-Makensis
}
if (-not $makensis) {
    throw 'makensis.exe nao encontrado apos a instalacao do NSIS.'
}

if (Test-Path -LiteralPath $setupExe) {
    Remove-Item -LiteralPath $setupExe -Force
}

Write-Output 'gerando arte do instalador...'
& (Join-Path $PSHOME 'powershell.exe') -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'tools\New-InstallerArt.ps1')
if ($LASTEXITCODE -ne 0) { throw "New-InstallerArt falhou com codigo $LASTEXITCODE" }

Write-Output "compilando instalador com $makensis"
Push-Location $installerDir
try {
    & $makensis /V2 'IkariTools.nsi'
    $exitCode = $LASTEXITCODE
}
finally {
    Pop-Location
}
if ($exitCode -ne 0) {
    throw "makensis falhou com codigo $exitCode"
}
if (-not (Test-Path -LiteralPath $setupExe)) {
    throw "instalador nao gerado: $setupExe"
}

$info = Get-Item -LiteralPath $setupExe
Write-Output ''
Write-Output ("OK: {0}" -f $info.FullName)
Write-Output ("Tamanho: {0:N0} bytes" -f $info.Length)
