# Acceptance test for tools/notify.ps1 (dry runs only: nothing is shown). Keep ASCII (5.1 and 7).
#   pwsh -NoProfile -File tools/test-notify.ps1 ; powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-notify.ps1
# Written by the lead before the implementation (2026-11-29 personal-agent build); do not weaken it to pass.
$ErrorActionPreference = 'Stop'
$n = Join-Path $PSScriptRoot 'notify.ps1'
$script:failures = 0; $script:total = 0
function Check([string] $Name, [scriptblock] $Body) {
    $script:total++
    try { $ok = [bool](& $Body) } catch { $ok = $false; "  error: $($_.Exception.Message)" }
    if ($ok) { "PASS $Name" } else { $script:failures++; "FAIL $Name" }
}
# Chinese built from code points so this file stays ASCII.
$title = -join ([char[]] @(0x65E5, 0x62A5, 0x5DF2, 0x53D1, 0x5E03))
$body = 'A < B & "C" ' + (-join ([char[]] @(0x6709, 0x7528)))
$link = 'C:\Users\x\Desktop\AI report.html'

Check 'dry run prints toast XML that parses, with escaped text and the Chinese title intact' {
    $out = (& $n -Title $title -Message $body -DryRun | Out-String).Trim()
    $x = [xml] $out
    $texts = @($x.toast.visual.binding.text | ForEach-Object { if ($_ -is [string]) { $_ } else { $_.'#text' } })
    $texts[0] -eq $title -and $texts[1] -eq $body
}

Check 'a -Link makes the toast open it on click (protocol activation with a file URI)' {
    $x = [xml] ((& $n -Title 't' -Message 'm' -Link $link -DryRun | Out-String).Trim())
    $x.toast.activationType -eq 'protocol' -and $x.toast.launch -eq ([uri] $link).AbsoluteUri
}

Check 'from PowerShell 7 the Chinese text survives the hop to Windows PowerShell 5.1' {
    # notify.ps1 must run the WinRT part under powershell.exe when started from pwsh; -DryRun goes through the same hop.
    $out = (& pwsh -NoProfile -File $n -Title $title -Message 'x' -DryRun | Out-String).Trim()
    $x = [xml] $out
    $t = $x.toast.visual.binding.text[0]; if ($t -isnot [string]) { $t = $t.'#text' }
    $t -eq $title
}

Check 'missing -Title is an error, not a blank toast' {
    $threw = $false
    try { & $n -Message 'm' -DryRun -ErrorAction Stop | Out-Null } catch { $threw = $true }
    $threw
}

Check 'notify.ps1 and this test are ASCII' {
    @('notify.ps1', 'test-notify.ps1' | Where-Object { @([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $_)) | Where-Object { $_ -gt 127 }).Count }).Count -eq 0
}

if ($script:failures) { throw "$script:failures of $script:total checks failed" }
"all $script:total checks passed"
