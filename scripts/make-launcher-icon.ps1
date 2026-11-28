# Generate Android launcher icons: brand-blue rounded square with a white
# subscription glyph (U+8BA2), one PNG per density under mipmap/ic_launcher.png,
# plus the transparent adaptive foreground layer (ic_launcher_foreground.png,
# 108 dp canvas) used from API 26.
# The adaptive icon XML (mipmap-anydpi-v26/ic_launcher.xml) and its gradient
# background (drawable/ic_launcher_background.xml) are static resources and are
# not rewritten here.
# Usage: powershell -NoProfile -File scripts/make-launcher-icon.ps1
param([string]$OutRoot = "app/android/app/src/main/res")
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# Android density buckets: legacy icon edge and adaptive foreground canvas.
$densities = [ordered]@{
  'mipmap-mdpi'    = @{ Icon = 48;  Foreground = 108 }
  'mipmap-hdpi'    = @{ Icon = 72;  Foreground = 162 }
  'mipmap-xhdpi'   = @{ Icon = 96;  Foreground = 216 }
  'mipmap-xxhdpi'  = @{ Icon = 144; Foreground = 324 }
  'mipmap-xxxhdpi' = @{ Icon = 192; Foreground = 432 }
}
$glyph = [string][char]0x8BA2

function New-RoundedPath([single]$w, [single]$h, [single]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc(0, 0, $d, $d, 180, 90)
  $p.AddArc($w - $d, 0, $d, $d, 270, 90)
  $p.AddArc($w - $d, $h - $d, $d, $d, 0, 90)
  $p.AddArc(0, $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

function Draw-Glyph($graphics, [single]$size, [single]$scale) {
  $font = New-Object System.Drawing.Font('Microsoft YaHei', [single]($size * $scale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $fmt = New-Object System.Drawing.StringFormat
  $fmt.Alignment = [System.Drawing.StringAlignment]::Center
  $fmt.LineAlignment = [System.Drawing.StringAlignment]::Center
  $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
  $box = New-Object System.Drawing.RectangleF(0, 0, $size, $size)
  $graphics.DrawString($glyph, $font, $white, $box, $fmt)
  $white.Dispose()
  $font.Dispose()
}

function New-Bitmap([int]$size) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.Clear([System.Drawing.Color]::Transparent)
  return @($bmp, $g)
}

foreach ($k in $densities.Keys) {
  $iconSize = [int]$densities[$k].Icon
  $dir = Join-Path $OutRoot $k
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }

  # Legacy launcher icon (API 24-25): rounded gradient square with the glyph.
  $parts = New-Bitmap $iconSize
  $bmp = $parts[0]
  $g = $parts[1]
  $path = New-RoundedPath $iconSize $iconSize ([single]($iconSize * 0.22))
  $rect = New-Object System.Drawing.Rectangle(0, 0, $iconSize, $iconSize)
  $c1 = [System.Drawing.Color]::FromArgb(255, 36, 56, 88)
  $c2 = [System.Drawing.Color]::FromArgb(255, 24, 51, 93)
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $c1, $c2, 45.0)
  $g.FillPath($brush, $path)
  Draw-Glyph $g $iconSize 0.52
  $g.Dispose()
  $out = Join-Path $dir 'ic_launcher.png'
  $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  Write-Host "wrote $out ($iconSize x $iconSize)"

  # Adaptive foreground (API 26+): transparent, glyph inside the 66 dp safe zone.
  $fgSize = [int]$densities[$k].Foreground
  $parts = New-Bitmap $fgSize
  $fgBmp = $parts[0]
  $fg = $parts[1]
  Draw-Glyph $fg $fgSize 0.44
  $fg.Dispose()
  $out = Join-Path $dir 'ic_launcher_foreground.png'
  $fgBmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
  $fgBmp.Dispose()
  Write-Host "wrote $out ($fgSize x $fgSize)"
}
