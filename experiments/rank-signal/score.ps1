# Sum blind judge scores per ranking method (top 12 each) and report judge agreement.
$here = $PSScriptRoot
$m = Get-Content (Join-Path $here 'methods.json') -Raw | ConvertFrom-Json
$judges = @(Get-ChildItem $here -Filter 'scores-*.json')
$table = @{}
foreach ($j in $judges) {
    $name = $j.BaseName -replace '^scores-'
    $map = @{}
    foreach ($r in (Get-Content $j.FullName -Raw | ConvertFrom-Json)) { $map[($r.hn -replace '.*id=')] = [int]$r.score }
    $table[$name] = $map
    foreach ($method in 'heuristic', 'newest', 'points') {
        $ids = @($m.$method)
        $vals = @($ids | ForEach-Object { $map[$_] })
        $missing = @($ids | Where-Object { !$map.ContainsKey($_) }).Count
        [pscustomobject]@{ judge = $name; method = $method; sum = ($vals | Measure-Object -Sum).Sum; twos = @($vals | Where-Object { $_ -eq 2 }).Count; zeros = @($vals | Where-Object { $_ -eq 0 }).Count; missing = $missing }
    }
}
if ($table.Count -eq 2) {
    $a, $b = @($table.Keys)
    $ids = @($table[$a].Keys | Where-Object { $table[$b].ContainsKey($_) })
    $same = @($ids | Where-Object { $table[$a][$_] -eq $table[$b][$_] }).Count
    $off2 = @($ids | Where-Object { [math]::Abs($table[$a][$_] - $table[$b][$_]) -eq 2 }).Count
    "agreement $a vs $b : exact $same / $($ids.Count), opposite (0 vs 2) $off2"
}
