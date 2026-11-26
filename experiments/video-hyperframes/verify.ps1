param(
    [Parameter(Mandatory)]
    [ValidateSet('v1', 'v2')]
    [string]$Version
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/environment.ps1"
$ffmpeg = $env:HYPERFRAMES_FFMPEG_PATH
$ffprobe = $env:HYPERFRAMES_FFPROBE_PATH
$video = Join-Path $PSScriptRoot "out/observation-$Version.mp4"

function Invoke-VerificationCommand {
    param([string]$Executable, [string[]]$CommandArguments)

    ">> $(Split-Path $Executable -Leaf) $($CommandArguments -join ' ')"
    & $Executable @CommandArguments
    "exit=$LASTEXITCODE"
    if ($LASTEXITCODE -ne 0) { throw "Verification command failed for $Version." }
}

Invoke-VerificationCommand $ffprobe @(
    '-v', 'error', '-count_frames', '-select_streams', 'v:0',
    '-show_entries', 'stream=codec_name,width,height,pix_fmt,r_frame_rate,avg_frame_rate,nb_read_frames:format=duration,format_name',
    '-of', 'json', $video
)
Invoke-VerificationCommand $ffmpeg @(
    '-hide_banner', '-v', 'error', '-xerror', '-i', $video,
    '-map', '0:v:0', '-f', 'null', '-'
)

Add-Type -AssemblyName System.Drawing
$timestamps = [ordered]@{'1.9' = 'blue'; '2.1' = 'gold'; '3.0' = 'gold'}
foreach ($time in $timestamps.Keys) {
    $png = Join-Path $PSScriptRoot "out/$Version-${time}s.png"
    Invoke-VerificationCommand $ffmpeg @(
        '-hide_banner', '-v', 'error', '-xerror', '-y', '-ss', $time,
        '-i', $video, '-map', '0:v:0', '-frames:v', '1', '-update', '1', $png
    )
    $bitmap = [Drawing.Bitmap]::new($png)
    try {
        $pixel = $bitmap.GetPixel(16, 16)
        $hex = '#{0:X2}{1:X2}{2:X2}' -f $pixel.R, $pixel.G, $pixel.B
        "time=$time expected=$($timestamps[$time]) rgb(16,16)=$hex"
        $blue = $pixel.R -lt 32 -and $pixel.G -lt 64 -and $pixel.B -gt 64
        $gold = $pixel.R -gt 190 -and $pixel.G -gt 140 -and $pixel.B -lt 70
        if (($timestamps[$time] -eq 'blue' -and !$blue) -or
            ($timestamps[$time] -eq 'gold' -and !$gold)) {
            throw "Unexpected background at $time seconds in $Version."
        }
    } finally {
        $bitmap.Dispose()
    }
}
