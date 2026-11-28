# Count the published rubric data and compare citation-marker coverage on actual project rewrites.
$ErrorActionPreference = 'Stop'
$file = Join-Path $PSScriptRoot 'cases.jsonl'
$url = 'https://raw.githubusercontent.com/ZJU-REAL/DRBenchPro/951f187b7e7120b63973926928865294d25d3629/data/benchmark/cases.jsonl'
if (!(Test-Path -LiteralPath $file)) { Invoke-WebRequest $url -OutFile $file }
if ((Get-FileHash -LiteralPath $file).Hash -ne '87585A6A62995F16BD4295C4455CC5482F7DFFD012B730CFB0C8A2E033863722') {
    throw 'Unexpected dataset hash.'
}
$cases = foreach ($line in [IO.File]::ReadLines($file)) {
    $case = $line | ConvertFrom-Json
    [pscustomobject]@{ Id = $case.case_id; Domain = $case.domain; Criteria = $case.rubrics.Count }
}
$rewrites = Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '../pstack-writing/fact') -Filter 'R*.md' -File
$withMarker = @($rewrites | Where-Object { [IO.File]::ReadAllText($_.FullName) -match '\[\d+\]' })
[pscustomobject]@{
    Cases = @($cases.Id | Sort-Object -Unique).Count
    Domains = @($cases.Domain | Sort-Object -Unique).Count
    Criteria = ($cases.Criteria | Measure-Object -Sum).Sum
    LocalRewrites = $rewrites.Count
    WithNumberedMarker = $withMarker.Count
}
