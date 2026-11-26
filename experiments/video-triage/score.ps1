# Score the video-triage experiment.
#   pwsh ./score.ps1
# For each ranking, take the top 12 (ties broken by the seeded V-id order) and add up a judge's transcript scores.
# A judge's own rankings are graded by the OTHER judge's transcript scores, so no ranking grades itself.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
function Load($f) { $m = @{}; foreach ($r in (Get-Content (Join-Path $here $f) -Raw | ConvertFrom-Json)) { $m[$r.id] = [int]$r.score }; $m }
$key = Get-Content (Join-Path $here 'key.json') -Raw | ConvertFrom-Json
$ids = @($key.id)
$byYt = @{}; foreach ($k in $key) { $byYt[$k.yt] = $k.id }
$s = @{}
foreach ($a in 'codex', 'claude') { foreach ($st in 'title', 'tx') { $s["$st-$a"] = Load "scores-$st-$a.json" } }

# Reference orders: discover's own order (YouTube search buckets, newest first within the shard) and merge-leads Score.
$leads = (Get-Content (Join-Path $here 'discover-youtube.json') -Raw | ConvertFrom-Json).leads
$discover = @($leads | ForEach-Object { $byYt[(([uri]$_.Url).Query -replace '.*v=([^&]+).*', '$1')] })
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('vt-merge-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $tmp | Out-Null
Copy-Item (Join-Path $here 'discover-youtube.json') $tmp
$merged = & (Join-Path $here '../../tools/merge-leads.ps1') -Dir $tmp -Ledger (Join-Path $tmp 'none.jsonl')
Remove-Item $tmp -Recurse -Force
$mergeOrder = @($merged | ForEach-Object { $byYt[(([uri]$_.Url).Query -replace '.*v=([^&]+).*', '$1')] })

function Top([hashtable]$sc) { @($ids | Sort-Object @{ e = { $sc[$_] }; Descending = $true }, @{ e = { [array]::IndexOf($ids, $_) } } | Select-Object -First 12) }
$rankings = [ordered]@{
    'discover order'    = @($discover | Select-Object -First 12)
    'merge-leads Score' = @($mergeOrder | Select-Object -First 12)
    'title / codex'     = Top $s['title-codex']
    'title / claude'    = Top $s['title-claude']
    'transcript / codex'  = Top $s['tx-codex']
    'transcript / claude' = Top $s['tx-claude']
}
$rows = foreach ($n in $rankings.Keys) {
    $top = $rankings[$n]
    $row = [ordered]@{ ranking = $n }
    foreach ($g in 'codex', 'claude') {
        if ($n -like "*/ $g") { $row["by $g"] = '(self)'; continue }
        $v = @($top | ForEach-Object { $s["tx-$g"][$_] })
        $row["by $g"] = '{0} / {1}x2 / {2}x0' -f ($v | Measure-Object -Sum).Sum, @($v | Where-Object { $_ -eq 2 }).Count, @($v | Where-Object { $_ -eq 0 }).Count
    }
    [pscustomobject]$row
}
$rows | Format-Table -AutoSize | Out-String -Width 200

# Agreement and title-vs-transcript shift.
$agree = @($ids | Where-Object { $s['tx-codex'][$_] -eq $s['tx-claude'][$_] }).Count
$opp = @($ids | Where-Object { [math]::Abs($s['tx-codex'][$_] - $s['tx-claude'][$_]) -eq 2 }).Count
"transcript agreement codex vs claude: $agree/49 exact, $opp opposite (0 vs 2)"
foreach ($a in 'codex', 'claude') {
    $same = @($ids | Where-Object { $s["title-$a"][$_] -eq $s["tx-$a"][$_] }).Count
    $up = @($ids | Where-Object { $s["tx-$a"][$_] -gt $s["title-$a"][$_] }).Count
    $down = @($ids | Where-Object { $s["tx-$a"][$_] -lt $s["title-$a"][$_] }).Count
    $dist = 0..2 | ForEach-Object { $k = $_; "{0}:{1}/{2}" -f $k, @($ids | Where-Object { $s["title-$a"][$_] -eq $k }).Count, @($ids | Where-Object { $s["tx-$a"][$_] -eq $k }).Count }
    "$a title->transcript: same $same, up $up, down $down; counts title/tx $($dist -join ' ')"
}
$both2 = @($ids | Where-Object { $s['tx-codex'][$_] -eq 2 -and $s['tx-claude'][$_] -eq 2 })
"both judges gave 2 on transcript: $($both2 -join ', ')"
