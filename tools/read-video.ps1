# Turn a video link into readable text: platform subtitles first, local whisper transcript otherwise.
#   ./tools/read-video.ps1 -Url https://www.youtube.com/watch?v=ID
#   ./tools/read-video.ps1 -Url URL -Lang zh -Frames 6          # also save 6 evenly spaced frames
#   ./tools/read-video.ps1 -Url URL -ForceTranscribe            # ignore platform subtitles
# Output folder (default runs/video/<site>-<id>/): info.json, transcript.srt, transcript.txt, frames/*.jpg
# Needs yt-dlp, ffmpeg, uv on PATH (see DEPENDENCIES.md); first transcribe restores tools/video/.venv and downloads the model.
# Measured 2026-11-27: YouTube OK (auto subs 5 s); Bilibili metadata OK but subtitles need login and media
# CDN returns HTTP 567; Douyin needs fresh cookies. No login, cookie import or anti-bot workaround is attempted.
# Single videos only: playlists and live streams are refused.
# After many requests YouTube answers HTTP 429 for translated auto captions; the script then falls back to whisper.
# Fixes after Codex review 2026-11-27: per-run temp dir, exit codes, language-family subtitle order, --no-playlist,
# whisper language mapping and CPU fallback, SRT-block text extraction (see runs/2026-11-27.md).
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
# Sandboxed or stale processes (Codex workspace-write, sessions started before winget) may lack the user PATH entries:
# fall back to the user-scope WinGet package folders for this process only.
$pkgs = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
foreach ($c in 'yt-dlp', 'ffmpeg', 'ffprobe', 'uv') {
    if (Get-Command $c -ErrorAction SilentlyContinue) { continue }
    $exe = Get-ChildItem -LiteralPath $pkgs -Recurse -Filter "$c.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { $env:PATH = $exe.DirectoryName + [IO.Path]::PathSeparator + $env:PATH }
}
foreach ($c in 'yt-dlp', 'ffmpeg', 'ffprobe') { if (!(Get-Command $c -ErrorAction SilentlyContinue)) { throw "$c not on PATH; see DEPENDENCIES.md" } }
# yt-dlp.exe (PyInstaller) unpacks into TEMP; the Codex sandbox cannot write the user TEMP, so use an ignored repo folder.
try {
    $probe = Join-Path ([IO.Path]::GetTempPath()) ("read-video-probe-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $probe -ErrorAction Stop | Out-Null
    Remove-Item -LiteralPath $probe -Force
} catch {
    $env:TEMP = $env:TMP = (New-Item -ItemType Directory -Force -Path (Join-Path $root '.tmp')).FullName
}

# Native calls run inside `& { $ErrorActionPreference = 'Continue'; ... }`: with Stop, Windows PowerShell 5.1 turns any
# redirected stderr line (e.g. a yt-dlp WARNING) into a terminating NativeCommandError. Exit codes are checked instead.
# Found 2026-11-27 when Codex (5.1 shell) smoke-tested this script.
$infoJson = & { $ErrorActionPreference = 'Continue'; yt-dlp --dump-single-json --no-playlist --skip-download $Url 2>$null }
if ($LASTEXITCODE -ne 0 -or !$infoJson) {
    $err = & { $ErrorActionPreference = 'Continue'; yt-dlp --simulate --no-playlist $Url 2>&1 | Select-String 'ERROR' | Select-Object -First 1 }
    throw "metadata failed: $err"
}
$info = $infoJson | ConvertFrom-Json
if ($info._type -in 'playlist', 'multi_video' -or $info.entries) { throw 'link resolves to a playlist; pass a single video link' }
if ($info.is_live -or $info.live_status -in 'is_live', 'is_upcoming') { throw "live or upcoming stream ($($info.live_status)); not supported" }
$page = if ($info.webpage_url) { $info.webpage_url } else { $Url }

if (!$OutDir) {
    $safeId = ($info.id -replace '[^\w\-]', '_')
    $OutDir = Join-Path $root "runs/video/$($info.extractor_key.ToLower())-$safeId"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path
Set-Content -LiteralPath (Join-Path $OutDir 'info.json') -Value $infoJson -Encoding utf8
$srt = Join-Path $OutDir 'transcript.srt'
# Every download goes into a fresh temp folder; yt-dlp -o gets only a fixed file name inside it.
$work = Join-Path ([IO.Path]::GetTempPath()) ("read-video-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$method = ''

function Get-SubtitleOrder([string[]]$manual, [string[]]$auto, [string]$want, [string]$mediaLang) {
    # Returns @(lang, kind) candidates: requested language family first (manual before auto),
    # then the original-language track, then the media language, then a lone track.
    $out = [Collections.Generic.List[object]]::new()
    $add = { param($l, $k) if ($l -and !($out | Where-Object { $_[0] -eq $l -and $_[1] -eq $k })) { $out.Add(@($l, $k)) } }
    $family = { param($tag, $base) $tag -eq $base -or $tag -like "$base-*" }
    if ($want) {
        $base = $want.Split('-')[0]
        foreach ($l in $manual) { if ($l -eq $want) { & $add $l 'subs' } }
        foreach ($l in $manual) { if (& $family $l $base) { & $add $l 'subs' } }
        foreach ($l in $auto) { if ($l -eq $want -or $l -eq "$want-orig") { & $add $l 'auto' } }
        foreach ($l in $auto) { if (& $family $l $base) { & $add $l 'auto' } }
        return , $out
    }
    foreach ($l in $manual) { & $add $l 'subs' }
    foreach ($l in $auto) { if ($l -like '*-orig') { & $add $l 'auto' } }
    if ($mediaLang) { foreach ($l in $auto) { if ($l -eq $mediaLang) { & $add $l 'auto' } } }
    if ($auto.Count -eq 1) { & $add $auto[0] 'auto' }
    return , $out  # comma keeps a one-item list from being unrolled into its two strings
}

try {
    if (!$ForceTranscribe) {
        $manual = @($info.subtitles.PSObject.Properties.Name | Where-Object { $_ -notin 'danmaku', 'live_chat' })
        $auto = @($info.automatic_captions.PSObject.Properties.Name)
        foreach ($cand in (Get-SubtitleOrder $manual $auto $Lang $info.language)) {
            $l, $kind = $cand
            $flag = if ($kind -eq 'subs') { '--write-subs' } else { '--write-auto-subs' }
            $dir = Join-Path $work "sub-$kind-$l"; New-Item -ItemType Directory -Path $dir | Out-Null
            & { $ErrorActionPreference = 'Continue'; yt-dlp --no-playlist --skip-download $flag --sub-langs $l --convert-subs srt -P $dir -o 'sub.%(ext)s' $page 2>$null | Out-Null }
            $got = Get-ChildItem -LiteralPath $dir -Filter "sub.$l.srt" -ErrorAction SilentlyContinue
            if ($LASTEXITCODE -eq 0 -and $got -and $got.Length -gt 0) {
                Move-Item -LiteralPath $got.FullName -Destination $srt -Force
                $method = "$kind subtitles ($l)"; break
            }
        }
    }

    if (!$method) {
        if (!(Get-Command uv -ErrorAction SilentlyContinue)) { throw 'uv not on PATH; see DEPENDENCIES.md' }
        & { $ErrorActionPreference = 'Continue'; yt-dlp --no-playlist -f 'ba/b' -x --audio-format wav --postprocessor-args 'ffmpeg:-ar 16000 -ac 1' -P $work -o 'audio.%(ext)s' $page 2>&1 | Out-Null }
        $wav = Join-Path $work 'audio.wav'
        if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $wav)) { throw "audio download failed for $page" }
        $venv = Join-Path $PSScriptRoot 'video'
        $env:HF_HOME = Join-Path $venv '.hf'
        $py = Join-Path $venv '.venv/Scripts/python.exe'
        if (!(Test-Path $py)) { Push-Location $venv; uv sync | Out-Null; Pop-Location }
        $tmpSrt = Join-Path $work 'transcript.srt'
        $pyArgs = @('-I', (Join-Path $venv 'transcribe.py'), $wav, $tmpSrt, '--model', $Model)
        # -Lang names the subtitles wanted; force it on whisper only when it is the spoken language (or unknown).
        $spoken = "$($info.language)".Split('-')[0]
        if ($Lang -and (!$spoken -or $spoken -eq $Lang.Split('-')[0])) { $pyArgs += @('--lang', $Lang) }
        if ($Prompt) { $pyArgs += @('--prompt', $Prompt) }
        $log = & { $ErrorActionPreference = 'Continue'; & $py @pyArgs 2>&1 }
        if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $tmpSrt)) { throw "transcribe failed: $($log | Select-Object -Last 3)" }
        Move-Item -LiteralPath $tmpSrt -Destination $srt -Force
        $method = "whisper $(($log | Where-Object { "$_" -like 'model=*' }) -join ' ')"
    }

    # Plain text: parse SRT blocks; drop only consecutive repeats (YouTube auto captions roll each line twice).
    $blocks = (Get-Content -LiteralPath $srt -Raw -Encoding utf8) -split '\r?\n\r?\n'
    $text = [Collections.Generic.List[string]]::new(); $prev = $null
    foreach ($b in $blocks) {
        $ls = @($b -split '\r?\n')
        $i = 0; if ($ls.Count -and $ls[0] -match '^\d+$') { $i = 1 }
        if ($ls.Count -gt $i -and $ls[$i] -match '^\d\d:\d\d:\d\d[,.]\d+ --> ') { $i++ }
        foreach ($l in $ls[$i..($ls.Count - 1)]) {
            $k = "$l".Trim()
            if ($k -and $k -cne $prev) { $text.Add($k); $prev = $k }
        }
    }
    Set-Content -LiteralPath (Join-Path $OutDir 'transcript.txt') -Value $text -Encoding utf8

    if ($Frames -gt 0) {
        $fd = Join-Path $OutDir 'frames'; New-Item -ItemType Directory -Force -Path $fd | Out-Null
        & { $ErrorActionPreference = 'Continue'; yt-dlp --no-playlist -f 'bv*[height<=480][ext=mp4]/b[height<=480]/wv*' -P $work -o 'video.%(ext)s' $page 2>&1 | Out-Null }
        $vid = Get-ChildItem -LiteralPath $work -Filter 'video.*' | Select-Object -First 1
        if ($LASTEXITCODE -eq 0 -and $vid) {
            $dur = [double]$info.duration
            if ($dur -le 0) { $dur = [double](ffprobe -v error -show_entries format=duration -of csv=p=0 $vid.FullName) }
            $made = 0
            for ($i = 1; $i -le $Frames; $i++) {
                $t = [math]::Round($dur * $i / ($Frames + 1), 1)
                $jpg = Join-Path $fd ('{0:D2}-{1}s.jpg' -f $i, $t)
                ffmpeg -loglevel error -y -ss $t -i $vid.FullName -frames:v 1 $jpg | Out-Null
                if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $jpg)) { $made++ }
            }
            if ($made -lt $Frames) { Write-Warning "only $made of $Frames frames written" }
        } else { Write-Warning 'video download failed; no frames' }
    }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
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
