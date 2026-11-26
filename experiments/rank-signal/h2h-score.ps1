# Sum head-to-head judge scores for last30days (l30) vs this project (site), 12 items each.
$here = $PSScriptRoot
$key = Get-Content (Join-Path $here 'h2h-key.json') -Raw | ConvertFrom-Json
$tables = @{}
foreach ($f in Get-ChildItem $here -Filter 'h2h-scores-*.json') {
    $name = $f.BaseName -replace '^h2h-scores-'
    $map = @{}; foreach ($r in (Get-Content $f.FullName -Raw | ConvertFrom-Json)) { $map[[string]$r.id] = [int]$r.score }
    $tables[$name] = $map
    foreach ($side in 'l30', 'site') {
        $vals = @($key | Where-Object { $side -in $_.from } | ForEach-Object { $map[[string]$_.key] })
        [pscustomobject]@{ judge = $name; side = $side; n = $vals.Count; sum = ($vals | Measure-Object -Sum).Sum; twos = @($vals | Where-Object { $_ -eq 2 }).Count; zeros = @($vals | Where-Object { $_ -eq 0 }).Count; missing = @($key | Where-Object { $side -in $_.from -and !$map.ContainsKey([string]$_.key) }).Count }
    }
}
if ($tables.Count -eq 2) {
    $a, $b = @($tables.Keys); $ids = @($key | ForEach-Object { [string]$_.key })
    "agreement: exact $(@($ids | Where-Object { $tables[$a][$_] -eq $tables[$b][$_] }).Count)/$($ids.Count), opposite $(@($ids | Where-Object { [math]::Abs($tables[$a][$_] - $tables[$b][$_]) -eq 2 }).Count)"
}
