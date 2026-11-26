# One-pixel GIF fixtures isolate cut timing from text, image quality, and codecs.
[CmdletBinding()]
param([Parameter(Mandatory)][string] $OutputDirectory)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dir = [IO.Directory]::CreateDirectory($OutputDirectory).FullName
$times = @(0.1, 1.9, 2.1, 4.9)
foreach ($cut in 2,3) {
    $path = Join-Path $dir "cut-at-${cut}s.gif"
    $out = [IO.File]::Open($path,[IO.FileMode]::CreateNew)
    $writer = [IO.BinaryWriter]::new($out)
    try {
        $writer.Write([Text.Encoding]::ASCII.GetBytes('GIF89a'))
        # Logical screen 1x1, global table with navy and gold.
        $writer.Write([byte[]](1,0,1,0,128,0,0,0,0,128,255,215,0))
        foreach ($index in 0,1) {
            $seconds = if ($index) { 5 - $cut } else { $cut }
            $writer.Write([byte[]](0x21,0xF9,4,0))
            $writer.Write([uint16]($seconds * 100))
            $writer.Write([byte[]](0,0,0x2C,0,0,0,0,1,0,1,0,0))
            # Single LZW block containing clear, palette index, end of image.
            $code = 0x44 + 8 * $index
            $writer.Write([byte[]](2,2,$code,1,0))
        }
        $writer.Write([byte]0x3B)
    } finally { $writer.Dispose() }

    # Decode the saved asset with a different API. Derive timestamps from its delay table.
    $gif = [Drawing.Image]::FromFile($path)
    try {
        $dimension = [Drawing.Imaging.FrameDimension]::Time
        $delays = $gif.GetPropertyItem(0x5100).Value
        $ends = @()
        $elapsed = 0
        for ($i = 0; $i -lt $gif.GetFrameCount($dimension); $i++) {
            $elapsed += [BitConverter]::ToInt32($delays,4 * $i)
            $ends += $elapsed
        }
        $observed = foreach ($t in $times) {
            $frame = @($ends | Where-Object { $_ -le $t * 100 }).Count
            $null = $gif.SelectActiveFrame($dimension,$frame)
            $pixel = $gif.GetPixel(0,0)
            '{0:X2}{1:X2}{2:X2}' -f $pixel.R,$pixel.G,$pixel.B
        }
        [pscustomobject]@{ File = [IO.Path]::GetFileName($path); Duration = $elapsed / 100
            Colors = $observed -join '/'; EndsPass = $observed[0] -eq '000080' -and $observed[3] -eq 'FFD700'
            CutPass = $observed[1] -eq '000080' -and $observed[2] -eq 'FFD700' }
    } finally { $gif.Dispose() }
}
