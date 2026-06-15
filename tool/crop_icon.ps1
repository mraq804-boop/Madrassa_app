param(
  [string]$Source = "$env:USERPROFILE\Desktop\Gemini_Generated_Image_6emx4v6emx4v6emx.png",
  [string]$Destination = "d:\Projects\madrassa_app\assets\icon\app_icon.png",
  [int]$OutSize  = 1024,
  # Anything with all three channels above this is treated as white background.
  # Higher = stricter (only near-pure-white counts), so the bbox extends further
  # into the soft anti-aliased edge of the rounded card — leaving white halo.
  # Lower threshold catches the soft edge so we crop inside the icon's solid color.
  [int]$WhiteThreshold = 220
)

Add-Type -AssemblyName System.Drawing
$bmp = [System.Drawing.Bitmap]::FromFile($Source)
$w = $bmp.Width; $h = $bmp.Height
Write-Output "Source: ${w}x${h}"

$rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
$data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly,
                      [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$stride = $data.Stride
$bytesLen = $stride * $h
$bytes = [byte[]]::new($bytesLen)
[System.Runtime.InteropServices.Marshal]::Copy([System.IntPtr]$data.Scan0, $bytes, 0, [int]$bytesLen)
$bmp.UnlockBits($data)

$minX = $w; $minY = $h; $maxX = -1; $maxY = -1
for ($y = 0; $y -lt $h; $y++) {
  $row = $y * $stride
  for ($x = 0; $x -lt $w; $x++) {
    $idx = $row + ($x * 4)
    $b = $bytes[$idx]
    $g = $bytes[$idx + 1]
    $r = $bytes[$idx + 2]
    if ($b -lt $WhiteThreshold -or $g -lt $WhiteThreshold -or $r -lt $WhiteThreshold) {
      if ($x -lt $minX) { $minX = $x }
      if ($x -gt $maxX) { $maxX = $x }
      if ($y -lt $minY) { $minY = $y }
      if ($y -gt $maxY) { $maxY = $y }
    }
  }
}

Write-Output "Non-white bounds: ($minX,$minY) - ($maxX,$maxY)"
$bw = $maxX - $minX + 1
$bh = $maxY - $minY + 1
$side = [Math]::Max($bw, $bh)
$cx = [int](($minX + $maxX) / 2)
$cy = [int](($minY + $maxY) / 2)
# Negative padding: bite a few pixels INTO the rounded edge so we don't keep
# the soft anti-aliased halo. With our 240→220 threshold change this is small.
$inset = -4
$half = [int]($side / 2) + $inset
$left = [Math]::Max(0, $cx - $half)
$top  = [Math]::Max(0, $cy - $half)
$cropSide = [Math]::Min($w - $left, [Math]::Min($h - $top, $side + (2 * $inset)))
Write-Output "Crop: ($left,$top) size ${cropSide}x${cropSide}"

$out = New-Object System.Drawing.Bitmap $OutSize, $OutSize
$gfx = [System.Drawing.Graphics]::FromImage($out)
$gfx.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$gfx.SmoothingMode     = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$gfx.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$srcRect = New-Object System.Drawing.Rectangle $left, $top, $cropSide, $cropSide
$dstRect = New-Object System.Drawing.Rectangle 0, 0, $OutSize, $OutSize
$gfx.DrawImage($bmp, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
$gfx.Dispose()
$bmp.Dispose()

$out.Save($Destination, [System.Drawing.Imaging.ImageFormat]::Png)
$out.Dispose()
Write-Output "Saved $Destination at ${OutSize}x${OutSize}"
