# Recall and result count of inventory.ps1 -Query for each task in tasks.json with the terms in the given file.
param([string] $Terms = 'terms.json')
$here = $PSScriptRoot
$tasks = Get-Content -Raw (Join-Path $here 'tasks.json') | ConvertFrom-Json
$termRows = Get-Content -Raw (Join-Path $here $Terms) | ConvertFrom-Json
$inv = Join-Path $here '../../../tools/inventory.ps1'
$hit = 0; $total = 0
foreach ($t in $tasks) {
    $q = ($termRows | Where-Object id -eq $t.id).query
    $rows = @(& $inv -Query ([string[]]$q))
    $names = @($rows | ForEach-Object Name)
    $ok = @($t.expected | Where-Object { $names -contains $_ }).Count -gt 0
    if ($ok) { $hit++ }; $total += $rows.Count
    '{0} {1} n={2} {3}' -f $t.id, $(if ($ok) { 'HIT ' } else { 'MISS' }), $rows.Count, (($t.expected) -join ',')
}
"recall $hit/$($tasks.Count), rows $total"
