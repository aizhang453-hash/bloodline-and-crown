# 将 Natural Earth 的灰阶地形 TIFF 解为一像素一字节的原始栅格，供 detail_map.cjs 重建地图。
param([Parameter(Mandatory=$true)][string]$Source)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$im = [Drawing.Bitmap]::FromFile((Join-Path $Source 'SR_50M.tif'))
try {
    if ($im.Width -ne 10800 -or $im.Height -ne 5400 -or $im.PixelFormat -ne 'Format8bppIndexed') {throw 'Expected Natural Earth shaded relief 50M'}
    $bits = $im.LockBits([Drawing.Rectangle]::new(0,0,10800,5400),'ReadOnly',$im.PixelFormat)
    try {
        $pixels = [byte[]]::new($bits.Stride * $bits.Height)
        [Runtime.InteropServices.Marshal]::Copy($bits.Scan0,$pixels,0,$pixels.Length)
        [IO.File]::WriteAllBytes((Join-Path $Source 'SR_50M.gray'),$pixels)
    } finally {$im.UnlockBits($bits)}
} finally {$im.Dispose()}
