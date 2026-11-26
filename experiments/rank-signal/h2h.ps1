# Head-to-head, same window and 12-item budget: last30days 7-day top 12 vs this project's merged top 12
# (discover.ps1 all default sources + -HNStories, merged and ranked by merge-leads.ps1). Writes h2h-blind.json.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $root = Split-Path (Split-Path $here -Parent) -Parent
$l30 = Get-Content (Join-Path $root 'experiments/last30days/out/topic-7d.stdout') -Raw | ConvertFrom-Json
$A = @($l30.clusters | Select-Object -First 12 | ForEach-Object { [pscustomobject]@{ title = $_.title; url = [string]$_.representative_ids } })
$dir = Join-Path ([IO.Path]::GetTempPath()) 'h2h-site'
if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
$null = & (Join-Path $root 'tools/discover.ps1') -Since '2026-11-19T17:43:50Z' -Until '2026-11-26T17:43:50Z' -Interest agent, skill, mcp, claude, codex -Limit 12 -HNStories -OutDir $dir
# Ledger as of the window end would be fairer; use an empty ledger so neither side is penalised for being known.
$merged = @(& (Join-Path $root 'tools/merge-leads.ps1') -Dir $dir -Ledger (Join-Path $dir 'none.jsonl'))
$B = @($merged | Select-Object -First 12 | ForEach-Object { [pscustomobject]@{ title = $_.Title; url = $(if ($_.Project) { $_.Project } else { $_.Url }) } })
. (Join-Path $root 'tools/lead-key.ps1')
$union = [ordered]@{}
foreach ($pair in @(@('l30', $A), @('site', $B))) {
    foreach ($r in $pair[1]) {
        $k = Get-LeadKey $r.url
        if (!$union.Contains($k)) { $union[$k] = [pscustomobject]@{ key = $k; title = $r.title; url = $r.url; from = @() } }
        $union[$k].from += $pair[0]
    }
}
$rng = [Random]::new(1127)
$items = @($union.Values | Sort-Object { $rng.Next() })
$items | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $here 'h2h-key.json') -Encoding utf8
$items | ForEach-Object { [pscustomobject]@{ id = $_.key; title = $_.title; url = $_.url } } | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $here 'h2h-blind.json') -Encoding utf8
"l30 $($A.Count), site $($B.Count), union $($items.Count), overlap $(@($items | Where-Object { $_.from.Count -gt 1 }).Count)"
"--- site top 12"; $B | ForEach-Object { "$($_.title) | $($_.url)" }
