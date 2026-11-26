# Turn a video link into readable text: platform subtitles first, local whisper transcript otherwise.
#   ./tools/read-video.ps1 -Url https://www.youtube.com/watch?v=ID
#   ./tools/read-video.ps1 -Url URL -Lang zh -Frames 6          # also save 6 evenly spaced frames
#   ./tools/read-video.ps1 -Url URL -ForceTranscribe            # ignore platform subtitles
# Output folder (default runs/video/<site>-<id>/): info.json, transcript.srt, transcript.txt, frames/*.jpg
# Needs yt-dlp, ffmpeg, uv on PATH (see DEPENDENCIES.md); first transcribe restores tools/video/.venv and downloads the model.
# Measured 2026-11-27: YouTube OK (auto subs 5 s); Bilibili metadata OK but subtitles need login and media
# CDN returns HTTP 567; Douyin needs fresh cookies. No login, cookie import or anti-bot workaround is attempted.
param(
    [Parameter(Mandatory)][string]$Url,
    [string]$Lang = '',
    [string]$OutDir = '',
    [string]$Model = 'large-v3-turbo',
    [string]$Prompt = '',
    [int]$Frames = 0,
    [switch]$ForceTranscribe
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
foreach ($c in 'yt-dlp', 'ffmpeg') { if (!(Get-Command $c -ErrorAction SilentlyContinue)) { throw "$c not on PATH; see DEPENDENCIES.md" } }

$infoJson = yt-dlp --dump-single-json --no-playlist --skip-download $Url 2>$null
if ($LASTEXITCODE -ne 0 -or !$infoJson) {
    $err = (yt-dlp --simulate --no-playlist $Url 2>&1 | Select-String 'ERROR' | Select-Object -First 1)
    throw "metadata failed: $err"
}
$info = $infoJson | ConvertFrom-Json
if (!$OutDir) { $OutDir = Join-Path $root "runs/video/$($info.extractor_key.ToLower())-$($info.id)" }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$infoJson | Set-Content (Join-Path $OutDir 'info.json') -Encoding utf8
$srt = Join-Path $OutDir 'transcript.srt'
$method = ''

if (!$ForceTranscribe) {
    # Prefer uploaded subtitles, then auto captions in the requested or original language.
    $subs = @($info.subtitles.PSObject.Properties.Name | Where-Object { $_ -ne 'danmaku' -and $_ -ne 'live_chat' })
    $auto = @($info.automatic_captions.PSObject.Properties.Name)
    $want = if ($Lang) { @($Lang, "$Lang-orig", "$Lang-Hans") } else { @() }
    $pick = $null; $kind = ''
    foreach ($l in $want) { if ($subs -contains $l) { $pick = $l; $kind = 'subs'; break } }
    if (!$pick -and $subs.Count) { $pick = $subs[0]; $kind = 'subs' }
    if (!$pick) {
        $orig = $auto | Where-Object { $_ -like '*-orig' } | Select-Object -First 1
        foreach ($l in $want) { if ($auto -contains $l) { $pick = $l; break } }
        if (!$pick) { $pick = $orig }
        if ($pick) { $kind = 'auto' }
    }
    if ($pick) {
        $flag = if ($kind -eq 'subs') { '--write-subs' } else { '--write-auto-subs' }
        $tmpl = Join-Path $OutDir 'sub.%(ext)s'
        yt-dlp --skip-download $flag --sub-langs $pick --convert-subs srt -o $tmpl $Url 2>$null | Out-Null
        $got = Get-ChildItem $OutDir -Filter 'sub*.srt' | Select-Object -First 1
        if ($got) { Move-Item $got.FullName $srt -Force; $method = "$kind subtitles ($pick)" }
    }
}

if (!$method) {
    if (!(Get-Command uv -ErrorAction SilentlyContinue)) { throw 'uv not on PATH; see DEPENDENCIES.md' }
    $wav = Join-Path $OutDir 'audio.wav'
    yt-dlp -f 'ba/b' -x --audio-format wav --postprocessor-args 'ffmpeg:-ar 16000 -ac 1' -o (Join-Path $OutDir 'audio.%(ext)s') $Url 2>&1 | Out-Null
    if (!(Test-Path $wav)) { throw "audio download failed for $Url" }
    $venv = Join-Path $PSScriptRoot 'video'
    $env:HF_HOME = Join-Path $venv '.hf'
    $py = Join-Path $venv '.venv/Scripts/python.exe'
    if (!(Test-Path $py)) { Push-Location $venv; uv sync | Out-Null; Pop-Location }
    $args2 = @('-I', (Join-Path $venv 'transcribe.py'), $wav, $srt, '--model', $Model)
    $hasGpu = [bool](Get-Command nvidia-smi -ErrorAction SilentlyContinue)
    $args2 += @('--device', $(if ($hasGpu) { 'cuda' } else { 'cpu' }))
    if ($Lang) { $args2 += @('--lang', $Lang) }
    if ($Prompt) { $args2 += @('--prompt', $Prompt) }
    $log = & $py @args2 2>&1 | Select-Object -Last 1
    if (!(Test-Path $srt)) { throw "transcribe failed: $log" }
    Remove-Item $wav
    $method = "whisper $log"
}

# Plain text: drop indices/timestamps and the rolling duplicates of YouTube auto captions.
$lines = Get-Content $srt -Encoding utf8 | Where-Object { $_ -and $_ -notmatch '^\d+$' -and $_ -notmatch '-->' }
$seen = @{}; $text = foreach ($l in $lines) { $k = $l.Trim(); if ($k -and !$seen[$k]) { $seen[$k] = 1; $k } }
$text | Set-Content (Join-Path $OutDir 'transcript.txt') -Encoding utf8

if ($Frames -gt 0) {
    $fd = Join-Path $OutDir 'frames'; New-Item -ItemType Directory -Force $fd | Out-Null
    $vid = Join-Path $OutDir 'video.mp4'
    yt-dlp -f 'bv*[height<=480][ext=mp4]/b[height<=480]/wv*' -o $vid $Url 2>&1 | Out-Null
    if (Test-Path $vid) {
        $dur = [double]$info.duration
        for ($i = 1; $i -le $Frames; $i++) {
            $t = [math]::Round($dur * $i / ($Frames + 1), 1)
            ffmpeg -loglevel error -y -ss $t -i $vid -frames:v 1 (Join-Path $fd ('{0:D2}-{1}s.jpg' -f $i, $t)) | Out-Null
        }
        Remove-Item $vid
    } else { Write-Warning 'video download failed; no frames' }
}

[pscustomobject]@{
    title    = $info.title
    uploader = $info.uploader
    date     = $info.upload_date
    seconds  = $info.duration
    method   = $method
    chars    = ($text -join '').Length
    out      = $OutDir
}
