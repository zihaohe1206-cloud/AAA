# Re-score the head-to-head and window-2 rankings with strict-rubric judgments (experiments/video-triage showed the
# loose rubric let judges disagree on relevance).   pwsh ./score.ps1
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$up = Split-Path $here -Parent
$s = @{}
foreach ($a in 'codex', 'claude') {
    $m = @{}; foreach ($r in (Get-Content (Join-Path $here "scores-$a.json") -Raw | ConvertFrom-Json)) { $m[[string]$r.id] = [int]$r.score }
    $s[$a] = $m
    $opened = @((Get-Content (Join-Path $here "scores-$a.json") -Raw | ConvertFrom-Json) | Where-Object opened).Count
    "$a rows=$($m.Count) opened=$opened"
}
$h2h = Get-Content (Join-Path $up 'h2h-key.json') -Raw | ConvertFrom-Json
$w2 = Get-Content (Join-Path $up 'w2-key.json') -Raw | ConvertFrom-Json
$sets = [ordered]@{
    'h2h last30days'        = @($h2h | Where-Object { 'l30' -in $_.from } | ForEach-Object key)
    'h2h site (heuristic)'  = @($h2h | Where-Object { 'site' -in $_.from } | ForEach-Object key)
    'h2h site (+topic)'     = @((Get-Content (Join-Path $up 'topic-top12.json') -Raw | ConvertFrom-Json) | ForEach-Object key)
    'w2 Score'              = @($w2 | Where-Object { 'score' -in $_.from } | ForEach-Object key)
    'w2 newest'             = @($w2 | Where-Object { 'newest' -in $_.from } | ForEach-Object key)
}
foreach ($n in $sets.Keys) {
    $line = "$n".PadRight(22) + " n=$($sets[$n].Count)"
    foreach ($a in 'codex', 'claude') {
        $v = @($sets[$n] | ForEach-Object { $s[$a][[string]$_] })
        $miss = @($sets[$n] | Where-Object { !$s[$a].ContainsKey([string]$_) }).Count
        $line += " | $a {0} / 2x{1} / 0x{2}" -f ($v | Measure-Object -Sum).Sum, @($v | Where-Object { $_ -eq 2 }).Count, @($v | Where-Object { $_ -eq 0 }).Count
        if ($miss) { $line += " (missing $miss)" }
    }
    $line
}
$ids = @($s['codex'].Keys)
"agreement: exact $(@($ids | Where-Object { $s['codex'][$_] -eq $s['claude'][$_] }).Count)/$($ids.Count), opposite $(@($ids | Where-Object { [math]::Abs($s['codex'][$_] - $s['claude'][$_]) -eq 2 }).Count)"
