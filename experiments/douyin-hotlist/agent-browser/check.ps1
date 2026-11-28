# Acceptance check for the agent-browser Douyin trial. Keep ASCII.
# Pass = out/note1.txt, out/video2.txt, out/note3.txt exist and each holds its key strings.
$ErrorActionPreference = 'Stop'
$need = @{
    'out/note1.txt'  = @('hallmark', 'security-audit-skill', 'plannotator')
    'out/video2.txt' = @('TOP10')
    'out/note3.txt'  = @('nectarlink', 'openfilm', 'VoiceStudio')
}
$bad = 0
foreach ($f in $need.Keys) {
    if (!(Test-Path $f)) { "MISSING $f"; $bad++; continue }
    $t = Get-Content -Raw $f
    foreach ($k in $need[$f]) { if ($t -notmatch [regex]::Escape($k)) { "NOKEY $f $k"; $bad++ } }
}
if ($bad) { "FAIL $bad"; exit 1 } else { 'PASS'; exit 0 }
