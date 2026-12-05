# Gera assets\ikaritools.ico (BMP nos frames pequenos e PNG nos grandes).
# Compativel com Windows, csc /win32icon e NSIS.

[CmdletBinding()]
param(
    [string]$Path
)

$ErrorActionPreference = 'Stop'
if (-not $Path) {
    $Path = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\ikaritools.ico'
}
$folder = Split-Path -Parent $Path
if ($folder -and -not (Test-Path -LiteralPath $folder)) {
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
}

Add-Type -AssemblyName System.Drawing

function New-IconBitmap {
    param([int]$Size)
    $bitmap = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
    $graphics.Clear([System.Drawing.Color]::Transparent)

    $inset = [Math]::Max(1, [int]($Size * 0.05))
    $rectSize = $Size - ($inset * 2)
    $radius = [Math]::Max(2, [int]($Size * 0.22))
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
    $font = New-Object System.Drawing.Font('Segoe MDL2 Assets', [float]($Size * 0.5), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'
    $format.LineAlignment = 'Center'
    $textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $rectF = New-Object System.Drawing.RectangleF(0, 0, $Size, $Size)
    $graphics.DrawString($glyph, $font, $textBrush, $rectF, $format)
    $textBrush.Dispose()
    $font.Dispose()
    $format.Dispose()
    $graphics.Dispose()
    return $bitmap
}

function ConvertTo-IconDib {
    param([System.Drawing.Bitmap]$Bitmap)
    $size = $Bitmap.Width
    $stride = $size * 4
    $maskStride = [int]([Math]::Ceiling($size / 32.0) * 4)
    $xorSize = $stride * $size
    $maskSize = $maskStride * $size

    $stream = New-Object System.IO.MemoryStream
    $writer = New-Object System.IO.BinaryWriter($stream)

    # BITMAPINFOHEADER
    $writer.Write([int]40)
    $writer.Write([int]$size)
    $writer.Write([int]($size * 2))
    $writer.Write([UInt16]1)
    $writer.Write([UInt16]32)
    $writer.Write([int]0)
    $writer.Write([int]($xorSize + $maskSize))
    $writer.Write([int]0)
    $writer.Write([int]0)
    $writer.Write([int]0)
    $writer.Write([int]0)

    # Pixels BGRA, de baixo para cima
    for ($y = $size - 1; $y -ge 0; $y--) {
        for ($x = 0; $x -lt $size; $x++) {
            $color = $Bitmap.GetPixel($x, $y)
            $writer.Write([byte]$color.B)
            $writer.Write([byte]$color.G)
            $writer.Write([byte]$color.R)
            $writer.Write([byte]$color.A)
        }
    }

    # AND mask: 1 onde for totalmente transparente
    for ($y = $size - 1; $y -ge 0; $y--) {
        $row = New-Object byte[] $maskStride
        for ($x = 0; $x -lt $size; $x++) {
            $color = $Bitmap.GetPixel($x, $y)
            if ($color.A -lt 16) {
                $index = [Math]::Floor($x / 8)
                $row[$index] = $row[$index] -bor (0x80 -shr ($x % 8))
            }
        }
        $writer.Write($row)
    }

    $writer.Flush()
    $bytes = $stream.ToArray()
    $writer.Dispose()
    $stream.Dispose()
    # Virgula evita que o PowerShell "desenrole" o byte[] na saida.
    return ,$bytes
}

function ConvertTo-IconPng {
    param([System.Drawing.Bitmap]$Bitmap)
    $stream = New-Object System.IO.MemoryStream
    $Bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $bytes = $stream.ToArray()
    $stream.Dispose()
    # Virgula evita que o PowerShell "desenrole" o byte[] na saida.
    return ,$bytes
}

# Frames pequenos em BMP (compatibilidade) e grandes em PNG (muito menores).
# Windows Vista+ e NSIS 3.x aceitam PNG dentro do .ico.
$sizes = @(16, 24, 32, 48, 64, 128, 256)
$images = New-Object System.Collections.ArrayList
foreach ($size in $sizes) {
    $bitmap = New-IconBitmap -Size $size
    if ($size -ge 64) {
        $bytes = ConvertTo-IconPng -Bitmap $bitmap
    }
    else {
        $bytes = ConvertTo-IconDib -Bitmap $bitmap
    }
    $bitmap.Dispose()
    [void]$images.Add([pscustomobject]@{ Size = $size; Bytes = $bytes })
}

$output = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter($output)
$writer.Write([UInt16]0)
$writer.Write([UInt16]1)
$writer.Write([UInt16]$images.Count)
$offset = 6 + (16 * $images.Count)
foreach ($image in $images) {
    $dimension = if ($image.Size -ge 256) { 0 } else { $image.Size }
    $writer.Write([byte]$dimension)
    $writer.Write([byte]$dimension)
    $writer.Write([byte]0)
    $writer.Write([byte]0)
    $writer.Write([UInt16]1)
    $writer.Write([UInt16]32)
    $writer.Write([UInt32]$image.Bytes.Length)
    $writer.Write([UInt32]$offset)
    $offset += $image.Bytes.Length
}
foreach ($image in $images) { $writer.Write([byte[]]$image.Bytes) }
$writer.Flush()
[System.IO.File]::WriteAllBytes($Path, $output.ToArray())
$writer.Dispose()
$output.Dispose()

Write-Output "icone: $Path"
