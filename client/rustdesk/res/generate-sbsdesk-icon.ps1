Add-Type -AssemblyName System.Drawing

function New-PngBytes([int]$size) {
  $bitmap = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $graphics.Clear([System.Drawing.Color]::Transparent)

  $bounds = New-Object System.Drawing.RectangleF(0, 0, $size, $size)
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $radius = [single]($size * 0.24)
  $diameter = $radius * 2
  $path.AddArc(0, 0, $diameter, $diameter, 180, 90)
  $path.AddArc($size - $diameter, 0, $diameter, $diameter, 270, 90)
  $path.AddArc($size - $diameter, $size - $diameter, $diameter, $diameter, 0, 90)
  $path.AddArc(0, $size - $diameter, $diameter, $diameter, 90, 90)
  $path.CloseFigure()
  $background = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 15, 31, 57))
  $graphics.FillPath($background, $path)

  $accent = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 53, 202, 216))
  $accentRect = New-Object System.Drawing.RectangleF(($size * 0.19), ($size * 0.68), ($size * 0.62), ($size * 0.075))
  $graphics.FillRectangle($accent, $accentRect)
  $font = New-Object System.Drawing.Font('Segoe UI', ($size * 0.57), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $format = New-Object System.Drawing.StringFormat
  $format.Alignment = [System.Drawing.StringAlignment]::Center
  $format.LineAlignment = [System.Drawing.StringAlignment]::Center
  $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
  $textRect = New-Object System.Drawing.RectangleF(0, ($size * 0.05), $size, ($size * 0.78))
  $graphics.DrawString('S', $font, $white, $textRect, $format)

  $stream = New-Object System.IO.MemoryStream
  $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
  $bytes = $stream.ToArray()
  $stream.Dispose(); $white.Dispose(); $font.Dispose(); $format.Dispose()
  $accent.Dispose(); $background.Dispose(); $path.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
  return ,$bytes
}

function Write-Ico([string]$path, [int[]]$sizes) {
  $images = @($sizes | ForEach-Object { New-PngBytes $_ })
  $stream = New-Object System.IO.MemoryStream
  $writer = New-Object System.IO.BinaryWriter($stream)
  $writer.Write([UInt16]0); $writer.Write([UInt16]1); $writer.Write([UInt16]$sizes.Length)
  $offset = 6 + (16 * $sizes.Length)
  for ($i = 0; $i -lt $sizes.Length; $i++) {
    $size = $sizes[$i]; $data = $images[$i]
    $writer.Write([byte]$(if ($size -eq 256) { 0 } else { $size }))
    $writer.Write([byte]$(if ($size -eq 256) { 0 } else { $size }))
    $writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([UInt16]1); $writer.Write([UInt16]32)
    $writer.Write([UInt32]$data.Length); $writer.Write([UInt32]$offset)
    $offset += $data.Length
  }
  foreach ($data in $images) { $writer.Write([byte[]]$data) }
  [System.IO.File]::WriteAllBytes($path, $stream.ToArray())
  $writer.Dispose(); $stream.Dispose()
}

$repo = Split-Path -Parent $PSScriptRoot
Write-Ico (Join-Path $repo 'flutter/windows/runner/resources/app_icon.ico') @(16, 32, 48, 256)
Write-Ico (Join-Path $PSScriptRoot 'icon.ico') @(16, 32, 48, 256)
Write-Ico (Join-Path $PSScriptRoot 'tray-icon.ico') @(16, 32, 48)
