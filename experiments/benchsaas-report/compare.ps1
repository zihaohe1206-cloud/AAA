# Read the publisher's published result table as text. Never execute the module.
$ErrorActionPreference = 'Stop'
$file = Join-Path $PSScriptRoot 'reportData.v1.js'
$expected = 'D3576C53BDA6887C6A4101B53FC89C87F22CC610E8B7D4211DC5BE7AE8914DB2'
if (!(Test-Path -LiteralPath $file)) {
    Invoke-WebRequest 'https://www.nocoly.com/landing/benchsaas/scripts/data/reportData.js' -OutFile $file
}
if ((Get-FileHash -LiteralPath $file).Hash -ne $expected) { throw 'Publisher snapshot has changed.' }
$source = [IO.File]::ReadAllText($file)
$table = [regex]::Match($source, '(?s)export const DOMAIN_LEADERBOARDS\s*=\s*\{\s*overall:\s*\[(.*?)\]').Groups[1].Value
$pattern = "row\(\d+, '([^']+)', '(low|mid|high)', ([\d.]+), (\d+), (\d+)\)"
$rows = @(foreach ($m in [regex]::Matches($table,$pattern)) {
    [pscustomobject]@{ Model=$m.Groups[1].Value; Tier=$m.Groups[2].Value
        ReportedPercent=[double]$m.Groups[3].Value; Solved=[int]$m.Groups[4].Value; Valid=[int]$m.Groups[5].Value }
})
if ($rows.Count -ne 30 -or ($rows.Valid | Measure-Object -Sum).Sum -ne 8850) { throw 'Unexpected table or denominator.' }
$groups = @($rows | Group-Object Model)
if ($groups.Count -ne 10) { throw 'Unexpected model count.' }
foreach ($g in $groups) {
    if (($g.Group.Tier | Sort-Object -Unique) -join ',' -ne 'high,low,mid') { throw "Missing tier for $($g.Name)." }
    $ranked = @($g.Group | Sort-Object ReportedPercent -Descending)
    if ($ranked[0].ReportedPercent -eq $ranked[1].ReportedPercent) { throw "Tie for $($g.Name)." }
    [pscustomobject]@{Model=$g.Name; HighestObservedTier=$ranked[0].Tier; Percent=$ranked[0].ReportedPercent}
}
