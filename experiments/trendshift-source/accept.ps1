# Acceptance for -Trendshift in tools/discover.ps1. Run from the repo root. Keep ASCII.
$ErrorActionPreference = 'Stop'
$bad = 0
function Fail($m) { "FAIL $m"; $script:bad++ }
$src = Get-Content -Raw tools/discover.ps1
if ($src -notmatch '\[switch\]\s*\$Trendshift') { Fail 'no -Trendshift switch' }
foreach ($f in 'tools/discover.ps1', 'tools/test-discover.ps1') {
    if (@([IO.File]::ReadAllBytes($f) | Where-Object { $_ -gt 127 }).Count) { Fail "$f not ASCII" }
}
$t7 = (& pwsh -NoProfile -File tools/test-discover.ps1 2>&1 | Out-String)
if ($LASTEXITCODE -or $t7 -match '(?m)^FAIL') { Fail 'test-discover under pwsh'; ($t7 -split "`n" | Select-String '^FAIL') }
$t5 = (& powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1 2>&1 | Out-String)
if ($LASTEXITCODE -or $t5 -match '(?m)^FAIL') { Fail 'test-discover under 5.1'; ($t5 -split "`n" | Select-String '^FAIL') }
if ($t7 -notmatch '(?i)trendshift') { Fail 'no test mentions Trendshift' }
# Live smoke on both shells: the Trendshift homepage lists 25 repos; expect at least 15 github links in the shard.
$out = Join-Path ([IO.Path]::GetTempPath()) ('ts-accept-' + [guid]::NewGuid().ToString('N'))
foreach ($sh in 'pwsh', 'powershell') {
    $dir = "$out-$sh"
    & $sh -NoProfile -ExecutionPolicy Bypass -File tools/discover.ps1 -Since ([DateTimeOffset]::UtcNow.AddDays(-1).ToString('o')) -Trendshift -Limit 40 -OutDir $dir 2>&1 | Out-Null
    $shard = Get-ChildItem $dir -Filter 'discover-*.json' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)trendshift' } | Select-Object -First 1
    if (!$shard) { Fail "$sh wrote no trendshift shard"; continue }
    $j = [IO.File]::ReadAllText($shard.FullName, [Text.Encoding]::UTF8)
    if (@([regex]::Matches($j, 'https://github\.com/[^"/]+/[^"/]+')).Count -lt 15) { Fail "$sh shard has fewer than 15 github links" }
    $doc = $j | ConvertFrom-Json
    $leads = @($doc.Leads)
    if (!$leads.Count) { $leads = @($doc) }
    if (@($leads | Where-Object { !$_.TimeUtc -or !$_.Title -or !$_.Url }).Count) { Fail "$sh lead missing TimeUtc/Title/Url" }
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
}
if ($bad) { "FAIL $bad"; exit 1 } else { 'PASS'; exit 0 }

