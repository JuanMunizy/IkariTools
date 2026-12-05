$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failed = $false
$files = Get-ChildItem -Path $root -Recurse -Filter *.ps1
foreach ($file in $files) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) {
        $failed = $true
        Write-Output "ERRO: $($file.Name)"
        $errors | ForEach-Object {
            Write-Output ("  linha {0}: {1}" -f $_.Extent.StartLineNumber, $_.Message)
        }
    }
    else {
        Write-Output "OK: $($file.Name)"
    }
}
if ($failed) { exit 1 }
Write-Output 'Test-Parser: OK'
