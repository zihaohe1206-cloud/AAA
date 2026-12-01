# Exercise start.ps1 and inventory.ps1 in a disposable project. Runs on PowerShell 5.1 and 7.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$lab = Join-Path ([IO.Path]::GetTempPath()) ('aaa-start-' + [guid]::NewGuid())
$start = Join-Path $PSScriptRoot 'start.ps1'
$script:results = @()
function Add-Check($Case, $Passed) { $script:results += [pscustomobject]@{ Case = $Case; Passed = [bool]$Passed } }
function New-Skill($Dir, $Name) {
    $null = New-Item -ItemType Directory -Force $Dir
    [IO.File]::WriteAllText("$Dir/SKILL.md", "---`nname: $Name`ndescription: probe`n---`n")
}
function Get-ProjectSkill { @(& "$lab/tools/inventory.ps1" | Where-Object { $_.Scope -like 'project*' }) }

New-Skill "$lab/.agents/skills/one" 'one'
$null = New-Item -ItemType Directory -Force "$lab/tools"
Copy-Item (Join-Path $PSScriptRoot 'inventory.ps1'), (Join-Path $PSScriptRoot 'platform.ps1') "$lab/tools"
$found = @(Get-ProjectSkill)
Add-Check 'unlinked skill is codex and agy' ($found.Count -eq 1 -and $found[0].ExpectedFor -eq 'codex,agy')

$null = & $start -ProjectRoot $lab
# Junction on Windows, symbolic link on macOS/Linux (platform.ps1 New-AaaDirLink). Paths use / so .NET writes real
# subdirectories on Unix too; PowerShell and .NET accept / on Windows (2026-12-02 Mac port).
$linkType = if ($PSVersionTable.PSVersion.Major -lt 6 -or $IsWindows) { 'Junction' } else { 'SymbolicLink' }
Add-Check 'link created' ((Get-Item "$lab/.claude/skills/one" -Force).LinkType -eq $linkType)
$null = & $start -ProjectRoot $lab
$found = @(Get-ProjectSkill)
Add-Check 'rerun is idempotent; listed once for all three' ($found.Count -eq 1 -and $found[0].ExpectedFor -eq 'codex,claude,agy')

New-Skill "$lab/.claude/skills/mine" 'mine'
Rename-Item "$lab/.agents/skills/one" 'renamed'
$null = & $start -ProjectRoot $lab
Add-Check 'stale link replaced' (!(Test-Path "$lab/.claude/skills/one") -and (Test-Path "$lab/.claude/skills/renamed/SKILL.md"))
Add-Check 'target and real Claude skill kept' ((Test-Path "$lab/.agents/skills/renamed/SKILL.md") -and (Test-Path "$lab/.claude/skills/mine/SKILL.md"))

New-Skill "$lab/.agents/skills/mine" 'mine'
$threw = $false
try { $null = & $start -ProjectRoot $lab } catch { $threw = "$_" -match 'left untouched' }
Add-Check 'name conflict reported, not overwritten' ($threw -and !(Get-Item "$lab/.claude/skills/mine").LinkType)

$old = $env:AAA_PWSH
$threw = $false
try { $env:AAA_PWSH = "$lab/missing.exe"; $null = & $start -ProjectRoot $lab }
catch { $threw = "$_" -match 'not found' }
finally { $env:AAA_PWSH = $old }
Add-Check 'missing runner stops the run' $threw

$script:results
$failed = @($script:results | Where-Object { !$_.Passed } | ForEach-Object { $_.Case })
if ($failed.Count) { throw "Failed: $($failed -join ', ')" }
