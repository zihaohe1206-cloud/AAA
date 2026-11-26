# Build blind judging inputs for the video-triage experiment.
#   pwsh ./build.ps1
# items.json: neutral ids (V01..) in seeded random order with title, channel-in-title, duration. No URLs: the judges
# must not open the page, so title-only and transcript-only stay separate conditions.
# clip/<V..>.txt: first 2000 + last 300 words of tx/<youtube id>/transcript.txt (transcripts are gitignored).
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$leads = (Get-Content (Join-Path $here 'discover-youtube.json') -Raw | ConvertFrom-Json).leads
$rng = [Random]::new(20261127)
$order = $leads | Sort-Object { $rng.Next() }
$clip = Join-Path $here 'clip'; New-Item -ItemType Directory -Force $clip | Out-Null
$i = 0
$items = foreach ($v in $order) {
    $i++
    $vid = 'V{0:D2}' -f $i
    $yt = ([uri]$v.Url).Query -replace '.*v=([^&]+).*', '$1'
    $info = Get-Content (Join-Path $here "tx/$yt/info.json") -Raw | ConvertFrom-Json
    $w = (Get-Content (Join-Path $here "tx/$yt/transcript.txt") -Raw) -split '\s+' | Where-Object { $_ }
    $text = if ($w.Count -le 2300) { $w -join ' ' } else { ($w[0..1999] -join ' ') + "`n[... middle omitted ...]`n" + ($w[($w.Count - 300)..($w.Count - 1)] -join ' ') }
    Set-Content (Join-Path $clip "$vid.txt") $text -Encoding utf8
    [pscustomobject]@{ id = $vid; yt = $yt; title = $v.Title; minutes = [math]::Round([double]$info.duration / 60, 1); words = $w.Count }
}
# Judges see id/title/minutes only; the key (yt) is kept in key.json.
$items | Select-Object id, yt | ConvertTo-Json | Set-Content (Join-Path $here 'key.json') -Encoding utf8
$items | Select-Object id, title, minutes | ConvertTo-Json | Set-Content (Join-Path $here 'items.json') -Encoding utf8
"items=$($items.Count)"
