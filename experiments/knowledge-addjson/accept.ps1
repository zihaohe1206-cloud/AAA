# Acceptance for knowledge.ps1 -AddJson. Run from the repo root. Keep ASCII.
$ErrorActionPreference = 'Stop'
$bad = 0
function Fail($m) { "FAIL $m"; $script:bad++ }
foreach ($f in 'tools/knowledge.ps1', 'tools/test-knowledge.ps1') {
    if (@([IO.File]::ReadAllBytes($f) | Where-Object { $_ -gt 127 }).Count) { Fail "$f not ASCII" }
}
foreach ($sh in 'pwsh', 'powershell') {
    $out = (& $sh -NoProfile -ExecutionPolicy Bypass -File tools/test-knowledge.ps1 2>&1 | Out-String)
    if ($LASTEXITCODE -or $out -match '(?m)^FAIL') { Fail "test-knowledge under $sh"; ($out -split "`n" | Select-String '^FAIL') }
}
$root = Join-Path ([IO.Path]::GetTempPath()) ('kaj-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory $root | Out-Null
try {
    $json = '{"url":"https://github.com/example/addjson","source":"GitHub","status":"read","note":"cross-process accept"}'
    & powershell -NoProfile -ExecutionPolicy Bypass -File tools/knowledge.ps1 -Root $root -AddJson $json 2>&1 | Out-Null
    $line = Get-Content (Join-Path $root 'ledger.jsonl') -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($line -notmatch 'gh:example/addjson') { Fail "cross-process -AddJson did not write: $line" }
    $json2 = '{"url":"https://github.com/example/stdin","source":"GitHub","status":"read","note":"stdin accept"}'
    $json2 | & pwsh -NoProfile -File tools/knowledge.ps1 -Root $root -AddJson - 2>&1 | Out-Null
    $line2 = Get-Content (Join-Path $root 'ledger.jsonl') | Select-Object -Last 1
    if ($line2 -notmatch 'gh:example/stdin') { Fail "-AddJson - from stdin did not write: $line2" }
} finally { Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue }
if ($bad) { "FAIL $bad"; exit 1 } else { 'PASS'; exit 0 }
