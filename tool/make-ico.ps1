param(
    [string]$PngPath = (Join-Path $PSScriptRoot "..\windows\runner\resources\app_icon.png"),
    [string]$IcoPath = (Join-Path $PSScriptRoot "..\windows\runner\resources\app_icon.ico")
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$sizes = 256, 128, 64, 48, 32, 16
$src = [System.Drawing.Image]::FromFile($PngPath)

try {
    $pngStreams = @()
    foreach ($size in $sizes) {
        $bmp = New-Object System.Drawing.Bitmap($size, $size)
        try {
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.DrawImage($src, 0, 0, $size, $size)
            } finally { $g.Dispose() }
            $ms = New-Object System.IO.MemoryStream
            $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
            $pngStreams += ,$ms
        } finally { $bmp.Dispose() }
    }

    $fs = [System.IO.File]::Create($IcoPath)
    try {
        $bw = New-Object System.IO.BinaryWriter($fs)
        # ICONDIR
        $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$sizes.Count)
        $offset = 6 + 16 * $sizes.Count
        for ($i = 0; $i -lt $sizes.Count; $i++) {
            $size = $sizes[$i]
            $bw.Write([byte]($(if ($size -ge 256) { 0 } else { $size })))  # width
            $bw.Write([byte]($(if ($size -ge 256) { 0 } else { $size })))  # height
            $bw.Write([byte]0)      # palette
            $bw.Write([byte]0)      # reserved
            $bw.Write([UInt16]1)    # planes
            $bw.Write([UInt16]32)   # bpp
            $bw.Write([UInt32]$pngStreams[$i].Length)
            $bw.Write([UInt32]$offset)
            $offset += $pngStreams[$i].Length
        }
        foreach ($ms in $pngStreams) {
            $bw.Write($ms.ToArray())
            $ms.Dispose()
        }
        $bw.Flush()
    } finally { $fs.Dispose() }

    Write-Host "Wrote $IcoPath"
} finally {
    $src.Dispose()
}
