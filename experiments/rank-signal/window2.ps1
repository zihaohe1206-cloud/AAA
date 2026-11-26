# Second window (UTC 2026-11-12 17:43:50 to 11-19 17:43:50), all sources that can look back (YouTube cannot):
# merge-leads Score order vs newest-first, top 12 each, blind union for the judges.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $root = Split-Path (Split-Path $here -Parent) -Parent
$dir = Join-Path $here 'w2-shards'
if (!(Test-Path (Join-Path $dir 'discover-reddit.json'))) {
    $null = & (Join-Path $root 'tools/discover.ps1') -Since '2026-11-12T17:43:50Z' -Until '2026-11-19T17:43:50Z' -Interest agent, skill, mcp, claude, codex -Limit 12 -HNStories -Reddit -OutDir $dir
}
$merged = @(& (Join-Path $root 'tools/merge-leads.ps1') -Dir $dir -Ledger (Join-Path $dir 'none.jsonl'))
$S = @($merged | Select-Object -First 12)
$N = @($merged | Sort-Object TimeUtc -Descending | Select-Object -First 12)
$union = [ordered]@{}
foreach ($pair in @(@('score', $S), @('newest', $N))) {
    foreach ($r in $pair[1]) {
        if (!$union.Contains($r.Key)) { $union[$r.Key] = [pscustomobject]@{ key = $r.Key; title = ($r.Title -replace ' \[(r/\w+ )?\d+\]$', ''); url = $(if ($r.Project) { $r.Project } else { $r.Url }); disc = $r.Url; from = @() } }
        $union[$r.Key].from += $pair[0]
    }
}
$rng = [Random]::new(1112)
$items = @($union.Values | Sort-Object { $rng.Next() })
$items | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $here 'w2-key.json') -Encoding utf8
$items | ForEach-Object { [pscustomobject]@{ id = $_.key; title = $_.title; url = $_.url; discussion = $_.disc } } | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $here 'w2-blind.json') -Encoding utf8
"merged $($merged.Count); union $($items.Count); overlap $(@($items | Where-Object { $_.from.Count -gt 1 }).Count)"
$merged | Group-Object { $_.Sources[0] } | ForEach-Object { "  $($_.Name) $($_.Count)" }
"--- score top 12"; $S | ForEach-Object { "[$($_.Score)] [$($_.Sources -join '+')] $($_.Title)" }
