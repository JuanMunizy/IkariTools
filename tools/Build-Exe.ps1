# Gera dist\Otimiza10.exe usando o compilador C# que ja vem no Windows.
# Sem modulos externos, sem instalacao.
#
# Uso:
#   powershell -ExecutionPolicy Bypass -File tools\Build-Exe.ps1
#
# O .exe embute os .ps1 (extraidos em %LOCALAPPDATA%\Otimiza10\app) e inicia
# o PowerShell escondido. O proprio script pede elevacao quando necessario.

[CmdletBinding()]
param(
    [switch]$NoIcon
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$outExe = Join-Path $dist 'Otimiza10.exe'
$tempDir = Join-Path $env:TEMP 'otimiza10-build'
$csPath = Join-Path $tempDir 'Otimiza10Launcher.cs'
$iconPath = Join-Path $tempDir 'otimiza10.ico'

New-Item -ItemType Directory -Path $dist -Force | Out-Null
if (Test-Path -LiteralPath $tempDir) { Remove-Item -LiteralPath $tempDir -Recurse -Force }
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

# ----------------------------------------------------------------------
# Compilador do .NET Framework (presente no Windows 10)
# ----------------------------------------------------------------------
$cscCandidates = @(
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'),
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe')
)
$csc = $cscCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $csc) {
    throw 'csc.exe (.NET Framework 4) nao encontrado. Instale o .NET Framework 4.x.'
}

# ----------------------------------------------------------------------
# Arquivos embutidos: nome do recurso => caminho relativo no app
# ----------------------------------------------------------------------
$payload = @(
    @{ Resource = 'payload.Otimiza10.ps1'; Path = 'Otimiza10.ps1' },
    @{ Resource = 'payload.src.Common.ps1'; Path = 'src\Common.ps1' },
    @{ Resource = 'payload.src.Tweaks.ps1'; Path = 'src\Tweaks.ps1' },
    @{ Resource = 'payload.src.Engine.ps1'; Path = 'src\Engine.ps1' },
    @{ Resource = 'payload.src.Gui.ps1'; Path = 'src\Gui.ps1' }
)
foreach ($item in $payload) {
    $full = Join-Path $root $item.Path
    if (-not (Test-Path -LiteralPath $full)) { throw "arquivo ausente: $full" }
}

# ----------------------------------------------------------------------
# Icone (opcional). Frames PNG montados manualmente no formato ICO.
# ----------------------------------------------------------------------
if (-not $NoIcon) {
    try {
        Add-Type -AssemblyName System.Drawing
        $sizes = @(16, 24, 32, 48, 64, 128, 256)
        $entries = New-Object System.Collections.ArrayList

        foreach ($size in $sizes) {
            $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $graphics = [System.Drawing.Graphics]::FromImage($bmp)
            $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
            $graphics.Clear([System.Drawing.Color]::Transparent)

            $inset = [Math]::Max(1, [int]($size * 0.05))
            $rectSize = $size - ($inset * 2)
            $radius = [Math]::Max(2, [int]($size * 0.22))
            $diameter = $radius * 2
            $path = New-Object System.Drawing.Drawing2D.GraphicsPath
            $path.AddArc($inset, $inset, $diameter, $diameter, 180, 90)
            $path.AddArc(($inset + $rectSize - $diameter), $inset, $diameter, $diameter, 270, 90)
            $path.AddArc(($inset + $rectSize - $diameter), ($inset + $rectSize - $diameter), $diameter, $diameter, 0, 90)
            $path.AddArc($inset, ($inset + $rectSize - $diameter), $diameter, $diameter, 90, 90)
            $path.CloseFigure()
            $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(59, 130, 246))
            $graphics.FillPath($brush, $path)
            $brush.Dispose()
            $path.Dispose()

            $glyph = [string][char]0xE945
            $font = New-Object System.Drawing.Font('Segoe MDL2 Assets', [float]($size * 0.5), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
            $format = New-Object System.Drawing.StringFormat
            $format.Alignment = 'Center'
            $format.LineAlignment = 'Center'
            $textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
            $rectF = New-Object System.Drawing.RectangleF(0, 0, $size, $size)
            $graphics.DrawString($glyph, $font, $textBrush, $rectF, $format)
            $textBrush.Dispose()
            $font.Dispose()
            $format.Dispose()
            $graphics.Dispose()

            $stream = New-Object System.IO.MemoryStream
            $bmp.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Dispose()
            [void]$entries.Add([pscustomobject]@{ Size = $size; Bytes = $stream.ToArray() })
            $stream.Dispose()
        }

        $icoStream = New-Object System.IO.MemoryStream
        $writer = New-Object System.IO.BinaryWriter($icoStream)
        $writer.Write([UInt16]0)
        $writer.Write([UInt16]1)
        $writer.Write([UInt16]$entries.Count)
        $offset = 6 + (16 * $entries.Count)
        foreach ($entry in $entries) {
            $dimension = if ($entry.Size -ge 256) { 0 } else { $entry.Size }
            $writer.Write([byte]$dimension)
            $writer.Write([byte]$dimension)
            $writer.Write([byte]0)
            $writer.Write([byte]0)
            $writer.Write([UInt16]1)
            $writer.Write([UInt16]32)
            $writer.Write([UInt32]$entry.Bytes.Length)
            $writer.Write([UInt32]$offset)
            $offset += $entry.Bytes.Length
        }
        foreach ($entry in $entries) { $writer.Write($entry.Bytes) }
        $writer.Flush()
        [System.IO.File]::WriteAllBytes($iconPath, $icoStream.ToArray())
        $writer.Dispose()
        $icoStream.Dispose()
        Write-Output 'icone gerado'
    }
    catch {
        Write-Output "aviso: nao foi possivel gerar o icone ($($_.Exception.Message)); seguindo sem icone"
        $NoIcon = $true
    }
}

# ----------------------------------------------------------------------
# Codigo C# do lancador
# ----------------------------------------------------------------------
$launcher = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Reflection;

[assembly: AssemblyTitle("Otimiza10")]
[assembly: AssemblyProduct("Otimiza10")]
[assembly: AssemblyDescription("Otimizador para Windows 10 com backup e reversao")]
[assembly: AssemblyCompany("Otimiza10")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

class Program
{
    static readonly Dictionary<string, string> Files = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        { "payload.Otimiza10.ps1", "Otimiza10.ps1" },
        { "payload.src.Common.ps1", @"src\Common.ps1" },
        { "payload.src.Tweaks.ps1", @"src\Tweaks.ps1" },
        { "payload.src.Engine.ps1", @"src\Engine.ps1" },
        { "payload.src.Gui.ps1", @"src\Gui.ps1" }
    };

    static int Main(string[] args)
    {
        string dataDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Otimiza10");
        string appDir = Path.Combine(dataDir, "app");
        string errorLog = Path.Combine(dataDir, "launcher-error.txt");

        try
        {
            Directory.CreateDirectory(appDir);
            Assembly assembly = Assembly.GetExecutingAssembly();

            foreach (KeyValuePair<string, string> pair in Files)
            {
                using (Stream stream = assembly.GetManifestResourceStream(pair.Key))
                {
                    if (stream == null)
                    {
                        throw new InvalidOperationException("Recurso ausente: " + pair.Key);
                    }
                    string target = Path.Combine(appDir, pair.Value);
                    string folder = Path.GetDirectoryName(target);
                    if (!string.IsNullOrEmpty(folder))
                    {
                        Directory.CreateDirectory(folder);
                    }
                    using (FileStream file = new FileStream(target, FileMode.Create, FileAccess.Write, FileShare.Read))
                    {
                        stream.CopyTo(file);
                    }
                }
            }

            string powershell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), @"System32\WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(powershell))
            {
                powershell = "powershell.exe";
            }

            string scriptPath = Path.Combine(appDir, "Otimiza10.ps1");
            List<string> arguments = new List<string>
            {
                "-NoProfile",
                "-ExecutionPolicy", "Bypass",
                "-WindowStyle", "Hidden",
                "-File", Quote(scriptPath)
            };
            foreach (string arg in args)
            {
                arguments.Add(Quote(arg));
            }

            ProcessStartInfo startInfo = new ProcessStartInfo
            {
                FileName = powershell,
                Arguments = string.Join(" ", arguments.ToArray()),
                WorkingDirectory = appDir,
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            Process.Start(startInfo);
            return 0;
        }
        catch (Exception ex)
        {
            try
            {
                Directory.CreateDirectory(dataDir);
                File.WriteAllText(errorLog, ex.ToString());
            }
            catch { }
            return 1;
        }
    }

    static string Quote(string value)
    {
        return "\"" + value.Replace("\"", "\\\"") + "\"";
    }
}
'@
Set-Content -LiteralPath $csPath -Value $launcher -Encoding UTF8

# ----------------------------------------------------------------------
# Compilacao
# ----------------------------------------------------------------------
$cscArgs = @(
    '/nologo',
    '/target:winexe',
    '/platform:anycpu',
    '/optimize+',
    "/out:$outExe"
)
if (-not $NoIcon -and (Test-Path -LiteralPath $iconPath)) {
    $cscArgs += "/win32icon:$iconPath"
}
foreach ($item in $payload) {
    $cscArgs += "/resource:$(Join-Path $root $item.Path),$($item.Resource)"
}
$cscArgs += $csPath

Write-Output "compilando com $csc"
& $csc @cscArgs
if ($LASTEXITCODE -ne 0) {
    throw "csc falhou com codigo $LASTEXITCODE"
}
if (-not (Test-Path -LiteralPath $outExe)) {
    throw "executavel nao gerado: $outExe"
}

$info = Get-Item -LiteralPath $outExe
Write-Output ''
Write-Output ("OK: {0}" -f $info.FullName)
Write-Output ("Tamanho: {0:N0} bytes" -f $info.Length)
Write-Output ''
Write-Output 'Execute com duplo clique. O UAC sera solicitado para aplicar ajustes.'
Write-Output 'Dados/backup/logs ficam em %LOCALAPPDATA%\Otimiza10\app.'
