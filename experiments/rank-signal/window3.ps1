# Third window (UTC 2026-11-05 17:43:50 to 11-12 17:43:50): merge-leads Score with the topic term (current),
# Score without it (-Topic ''), and newest-first; top 12 each, blind union for strict-rubric judges.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $root = Split-Path (Split-Path $here -Parent) -Parent
$dir = Join-Path $here 'w3-shards'
if (!(Test-Path (Join-Path $dir 'discover-reddit.json'))) {
    $null = & (Join-Path $root 'tools/discover.ps1') -Since '2026-11-05T17:43:50Z' -Until '2026-11-12T17:43:50Z' -Interest agent, skill, mcp, claude, codex -Limit 12 -HNStories -Reddit -OutDir $dir
}
$none = Join-Path $dir 'none.jsonl'
$merged = @(& (Join-Path $root 'tools/merge-leads.ps1') -Dir $dir -Ledger $none)
$plain = @(& (Join-Path $root 'tools/merge-leads.ps1') -Dir $dir -Ledger $none -Topic '')
$sets = [ordered]@{
    topic  = @($merged | Select-Object -First 12)
    plain  = @($plain | Select-Object -First 12)
    newest = @($merged | Sort-Object TimeUtc -Descending | Select-Object -First 12)
}
$union = [ordered]@{}
foreach ($name in $sets.Keys) {
    foreach ($r in $sets[$name]) {
        if (!$union.Contains($r.Key)) { $union[$r.Key] = [pscustomobject]@{ key = $r.Key; title = ($r.Title -replace ' \[(r/\w+ )?\d+\]$', ''); url = $(if ($r.Project) { $r.Project } else { $r.Url }); disc = $r.Url; from = @() } }
        $union[$r.Key].from += $name
    }
}
$rng = [Random]::new(1105)
$items = @($union.Values | Sort-Object { $rng.Next() })
$out = Join-Path $here 'w3'; New-Item -ItemType Directory -Force $out | Out-Null
$items | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $out 'key.json') -Encoding utf8
$items | ForEach-Object { [pscustomobject]@{ id = $_.key; title = $_.title; url = $_.url; discussion = $_.disc } } | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $out 'pool.json') -Encoding utf8
"merged $($merged.Count); union $($items.Count); topic&plain overlap $(@($items | Where-Object { 'topic' -in $_.from -and 'plain' -in $_.from }).Count)"
$merged | Group-Object { $_.Sources[0] } | ForEach-Object { "  $($_.Name) $($_.Count)" }
