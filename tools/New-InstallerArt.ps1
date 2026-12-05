# Gera as imagens do instalador a partir de assets\ikari-tools.png.
# Saida: installer\art\welcome.bmp (164x314) e installer\art\header.bmp (150x57).
# NSIS/MUI2 exige BMP de 24 bits nesses tamanhos.

[CmdletBinding()]
param(
    [string]$Source,
    [string]$OutDir
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
if (-not $Source) { $Source = Join-Path $root 'assets\ikari-tools.png' }
if (-not $OutDir) { $OutDir = Join-Path $root 'installer\art' }
if (-not (Test-Path -LiteralPath $Source)) { throw "imagem ausente: $Source" }
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$img = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $Source).Path)

function New-Canvas {
    param([int]$Width, [int]$Height)
    return New-Object System.Drawing.Bitmap($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
}

function New-UiGraphics {
    param([System.Drawing.Bitmap]$Bitmap)
    $g = [System.Drawing.Graphics]::FromImage($Bitmap)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    return $g
}

# ----------------------------------------------------------------------
# welcome.bmp: imagem + marca, retrato 164x314
# ----------------------------------------------------------------------
$welcome = New-Canvas -Width 164 -Height 314
$g = New-UiGraphics -Bitmap $welcome

$bgRect = New-Object System.Drawing.Rectangle(0, 0, 164, 314)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $bgRect,
    [System.Drawing.ColorTranslator]::FromHtml('#081419'),
    [System.Drawing.ColorTranslator]::FromHtml('#123039'),
    90.0
)
$g.FillRectangle($bg, $bgRect)
$bg.Dispose()

# Imagem quadrada ajustada com margem.
$pad = 8
$box = 148
$scale = [Math]::Min($box / $img.Width, $box / $img.Height)
$dw = [int][Math]::Round($img.Width * $scale)
$dh = [int][Math]::Round($img.Height * $scale)
$dx = [int](($164 - $dw) / 2)
$dy = $pad
$g.DrawImage($img, (New-Object System.Drawing.Rectangle($dx, $dy, $dw, $dh)))

# Linha de destaque.
$accent = New-Object System.Drawing.Pen([System.Drawing.ColorTranslator]::FromHtml('#FF7A00'), 2)
$g.DrawLine($accent, 20, 168, 144, 168)
$accent.Dispose()

function Draw-Centered {
    param(
        [System.Drawing.Graphics]$Graphics,
        [string]$Text,
        [System.Drawing.Font]$Font,
        [System.Drawing.Brush]$Brush,
        [int]$Y,
        [int]$Height
    )
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = [System.Drawing.StringAlignment]::Center
    $format.LineAlignment = [System.Drawing.StringAlignment]::Center
    $rect = New-Object System.Drawing.RectangleF(0, $Y, 164, $Height)
    $Graphics.DrawString($Text, $Font, $Brush, $rect, $format)
    $format.Dispose()
}

$white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$orange = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#FF8A1E'))
$muted = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml('#A9C0C8'))

$fontBrand = New-Object System.Drawing.Font('Segoe UI', 19, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontTools = New-Object System.Drawing.Font('Arial Black', 27, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontTag = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$fontVer = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)

Draw-Centered -Graphics $g -Text 'IKARI' -Font $fontBrand -Brush $white -Y 174 -Height 26
Draw-Centered -Graphics $g -Text 'TOOLS' -Font $fontTools -Brush $orange -Y 198 -Height 36
Draw-Centered -Graphics $g -Text "OTIMIZACAO`nPARA WINDOWS 10" -Font $fontTag -Brush $muted -Y 244 -Height 36
Draw-Centered -Graphics $g -Text 'v1.1.0' -Font $fontVer -Brush $muted -Y 286 -Height 16

$fontBrand.Dispose(); $fontTools.Dispose(); $fontTag.Dispose(); $fontVer.Dispose()
$white.Dispose(); $orange.Dispose(); $muted.Dispose()
$g.Dispose()
$welcomePath = Join-Path $OutDir 'welcome.bmp'
$welcome.Save($welcomePath, [System.Drawing.Imaging.ImageFormat]::Bmp)
$welcome.Dispose()

# ----------------------------------------------------------------------
# header.bmp: recorte central 150x57
# ----------------------------------------------------------------------
$header = New-Canvas -Width 150 -Height 57
$g = New-UiGraphics -Bitmap $header

$targetRatio = 150.0 / 57.0
$sourceRatio = $img.Width / $img.Height
if ($sourceRatio -gt $targetRatio) {
    $cropH = $img.Height
    $cropW = [int][Math]::Round($cropH * $targetRatio)
}
else {
    $cropW = $img.Width
    $cropH = [int][Math]::Round($cropW / $targetRatio)
}
$srcRect = New-Object System.Drawing.Rectangle(
    [int](($img.Width - $cropW) / 2),
    [int](($img.Height - $cropH) / 2),
    $cropW,
    $cropH
)
$dstRect = New-Object System.Drawing.Rectangle(0, 0, 150, 57)
$g.DrawImage($img, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)

$shade = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(70, 0, 0, 0))
$g.FillRectangle($shade, $dstRect)
$shade.Dispose()

$line = New-Object System.Drawing.Pen([System.Drawing.ColorTranslator]::FromHtml('#FF7A00'), 2)
$g.DrawLine($line, 0, 55, 150, 55)
$line.Dispose()

$g.Dispose()
$headerPath = Join-Path $OutDir 'header.bmp'
$header.Save($headerPath, [System.Drawing.Imaging.ImageFormat]::Bmp)
$header.Dispose()

$img.Dispose()
Write-Output "arte do instalador: $welcomePath"
Write-Output "arte do instalador: $headerPath"
