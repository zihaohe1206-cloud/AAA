# Acceptance for -SkillsTrending in tools/discover.ps1. Run from the repo root. Keep ASCII.
$ErrorActionPreference = 'Stop'
$bad = 0
function Fail($m) { "FAIL $m"; $script:bad++ }
$src = Get-Content -Raw tools/discover.ps1
if ($src -notmatch '\[switch\]\s*\$SkillsTrending') { Fail 'no -SkillsTrending switch' }
foreach ($f in 'tools/discover.ps1', 'tools/test-discover.ps1') {
    if (@([IO.File]::ReadAllBytes($f) | Where-Object { $_ -gt 127 }).Count) { Fail "$f not ASCII" }
}
$t7 = (& pwsh -NoProfile -File tools/test-discover.ps1 2>&1 | Out-String)
if ($LASTEXITCODE -or $t7 -match '(?m)^FAIL') { Fail 'test-discover under pwsh'; ($t7 -split "`n" | Select-String '^FAIL') }
$t5 = (& powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1 2>&1 | Out-String)
if ($LASTEXITCODE -or $t5 -match '(?m)^FAIL') { Fail 'test-discover under 5.1'; ($t5 -split "`n" | Select-String '^FAIL') }
if ($t7 -notmatch '(?i)skills\.sh') { Fail 'no test mentions skills.sh' }
# Live smoke on both shells: skills.sh trending on 2026-11-29 ranks vercel-labs/skills (find-skills) 14th.
$out = Join-Path ([IO.Path]::GetTempPath()) ('st-accept-' + [guid]::NewGuid().ToString('N'))
foreach ($sh in 'pwsh', 'powershell') {
    $dir = "$out-$sh"
    & $sh -NoProfile -ExecutionPolicy Bypass -File tools/discover.ps1 -Since ([DateTimeOffset]::UtcNow.AddDays(-1).ToString('o')) -SkillsTrending -Limit 40 -OutDir $dir 2>&1 | Out-Null
    $shard = Get-ChildItem $dir -Filter 'discover-*.json' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)skills' } | Select-Object -First 1
    if (!$shard) { Fail "$sh wrote no skills shard"; continue }
    $j = [IO.File]::ReadAllText($shard.FullName, [Text.Encoding]::UTF8)
    if ($j -notmatch '(?i)vercel-labs/skills') { Fail "$sh shard lacks vercel-labs/skills" }
    $doc = $j | ConvertFrom-Json
    $leads = @($doc.Leads)
    if (!$leads.Count) { $leads = @($doc) }
    if (@($leads | Where-Object { !$_.TimeUtc -or !$_.Title -or !$_.Url }).Count) { Fail "$sh lead missing TimeUtc/Title/Url" }
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
}
if ($bad) { "FAIL $bad"; exit 1 } else { 'PASS'; exit 0 }

