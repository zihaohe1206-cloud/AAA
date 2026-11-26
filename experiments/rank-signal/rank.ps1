# Ranking-signal experiment: which order puts reproducible, author-original leads into a 12-item review budget?
#   pwsh ./rank.ps1            # fetch (once) HN keyword stories for the fixed window, rank three ways, write blind.json
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$s = [DateTimeOffset]'2026-11-19T17:43:50Z'; $e = [DateTimeOffset]'2026-11-26T17:43:50Z'
$pool = Join-Path $here 'pool.json'
if (!(Test-Path $pool)) {
    $f = "created_at_i>=$($s.ToUnixTimeSeconds()),created_at_i<$($e.ToUnixTimeSeconds()),points>=3"
    $seen = @{}
    $rows = foreach ($q in 'coding agent', 'AI agents', 'claude code', 'codex', 'MCP', 'agent skills') {
        $u = 'https://hn.algolia.com/api/v1/search?tags=story&hitsPerPage=200&query=' + [uri]::EscapeDataString($q) + '&numericFilters=' + [uri]::EscapeDataString($f)
        foreach ($h in (Invoke-RestMethod $u -TimeoutSec 30).hits) {
            if ($seen[$h.objectID]) { continue }; $seen[$h.objectID] = 1
            [pscustomobject]@{ id = $h.objectID; t = $h.created_at_i; points = [int]$h.points; comments = [int]$h.num_comments; title = $h.title; url = $h.url }
        }
    }
    $rows | ConvertTo-Json -Depth 3 | Set-Content $pool -Encoding utf8
}
$rows = Get-Content $pool -Raw | ConvertFrom-Json

# Heuristic H (written before looking at judge scores): author-original link + first-hand / measured title.
$news = 'techcrunch|theverge|bloomberg|reuters|wsj|nytimes|ft\.com|cnbc|businessinsider|zdnet|theregister|arstechnica|wired|forbes|axios|spectrum\.ieee|venturebeat|siliconangle|infoq|404media|engadget|fortune|economist|bbc|theguardian|youtube\.com|x\.com|twitter\.com|linkedin\.com|reddit\.com'
$code = 'github\.com|gitlab\.com|codeberg\.org|huggingface\.co|arxiv\.org|sr\.ht'
function Get-H($r) {
    $h = 0
    $hostName = if ($r.url) { ([uri]$r.url).Host -replace '^www\.' } else { '' }
    if (!$hostName) { $h -= 1 }                              # text-only Ask/Tell
    elseif ($hostName -match $news) { $h -= 2 }
    elseif ($hostName -match $code) { $h += 2 }
    elseif ($hostName.Split('.').Count -le 3) { $h += 1 }    # small own site / blog
    if ($r.title -match '(?i)^show hn') { $h += 1 }
    if ($r.title -match '(?i)\b(i|we|my|our)\b|what broke|lessons|learned|how i|postmortem|benchmark|measured|tested|\bvs\.?\b|compar|experiment|study|open[- ]source|released?\b|v\d+\.\d') { $h += 1 }
    if ($r.title -match '(?i)announc|introduc|launch|funding|raises|acquir|lawsuit|ceo|stock') { $h -= 1 }
    $h
}
$H = @($rows | Sort-Object @{ e = { Get-H $_ }; Descending = $true }, @{ e = { $_.t }; Descending = $true } | Select-Object -First 12)
$T = @($rows | Sort-Object t -Descending | Select-Object -First 12)
$P = @($rows | Sort-Object points -Descending | Select-Object -First 12)
$known = 'jurajb', 'ethanflow', 'harny', 'kudelski', 'ClawDOS', 'protocolis'
foreach ($set in @(@('heuristic', $H), @('newest', $T), @('points', $P))) {
    $txt = ($set[1] | ForEach-Object { "$($_.title) $($_.url)" }) -join "`n"
    "{0,-9} known-in-top12: {1}" -f $set[0], (($known | Where-Object { $txt -match $_ }) -join ',')
}
# Blind file for the judge: union, shuffled, no method labels.
$union = @{}; foreach ($r in $H + $T + $P) { $union[$r.id] = $r }
$rng = [Random]::new(20261127)
$blind = @($union.Values | Sort-Object { $rng.Next() } | ForEach-Object {
    [pscustomobject]@{ hn = "https://news.ycombinator.com/item?id=$($_.id)"; title = $_.title; url = $_.url; posted = [DateTimeOffset]::FromUnixTimeSeconds($_.t).ToString('yyyy-MM-dd') } })
$blind | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $here 'blind.json') -Encoding utf8
@{ heuristic = @($H.id); newest = @($T.id); points = @($P.id) } | ConvertTo-Json | Set-Content (Join-Path $here 'methods.json') -Encoding utf8
"pool $($rows.Count), blind items $($blind.Count)"
