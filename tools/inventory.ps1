# Run from any directory. Return objects so agents can filter or export the snapshot.
# ExpectedFor is inferred from location; confirm in the live session.
# Codex/Claude built-in skills are not on disk; agy built-in skills live under ~/.gemini/antigravity/builtin/skills.
# Verified 2026-11-29 via live agy smoke: agy loads .agents/skills, ~/.agents/skills, and agy-builtin. Keep ASCII.
[CmdletBinding()]
param([string[]] $Query = @(''), [switch] $NoStem)

$ErrorActionPreference = 'Stop'
# 2026-11-27 held-out test (experiments/inventory-zh, 12 Chinese tasks): Chinese-only queries found 0/12 because most
# descriptions are English; agent-written Chinese+English terms found 9/12; also searching each whole English term
# without a common suffix ("transcription" -> "transcript") found 10/12 with about the same number of rows.
# A fixed Chinese->English word map reached 12/12 only with five times the rows, so it was not kept.
$terms = @($Query | Where-Object { $_ })
if ($terms.Count -and !@($terms | Where-Object { $_ -match '[A-Za-z]' }).Count) {
    Write-Warning 'No English term in -Query: most descriptions are English, so add English synonyms (e.g. -Query video,transcribe).'
}
if (!$NoStem -and $terms.Count) {
    $expanded = [Collections.Generic.List[string]]::new()
    foreach ($term in $Query) {
        if (!$expanded.Contains($term)) { $expanded.Add($term) }
        if ($term -notmatch '^[A-Za-z][A-Za-z -]+$') { continue }   # whole term only: splitting phrases added noise
        $stem = $term -replace '(?i)(ations?|ions?|ings?|ers?|ed|es|s)$', ''
        if ($stem.Length -ge 4 -and !$expanded.Contains($stem)) { $expanded.Add($stem) }
    }
    $Query = $expanded.ToArray()
}
$projectRoot = Split-Path $PSScriptRoot -Parent
$codexRoot = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$claudeRoot = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$agyRoot = Join-Path $HOME '.gemini/antigravity'
$roots = [ordered]@{
    'project'      = Join-Path $projectRoot '.agents/skills'
    'user-agents'  = Join-Path $HOME '.agents/skills'
    'user-codex'   = Join-Path $codexRoot 'skills'
    'system'       = Join-Path $codexRoot 'skills/.system'
    'plugin-cache' = Join-Path $codexRoot 'plugins/cache'
    'project-claude' = Join-Path $projectRoot '.claude/skills'
    'user-claude'    = Join-Path $claudeRoot 'skills'
    'claude-synced'  = Join-Path $claudeRoot 'skills/synced'
    'claude-plugin-cache' = Join-Path $claudeRoot 'plugins/cache'
    'agy-builtin'         = Join-Path $agyRoot 'builtin/skills'
}

foreach ($scope in $roots.Keys) {
    $root = $roots[$scope]
    $hasRoot = $false
    try { $hasRoot = Test-Path -LiteralPath $root -PathType Container -ErrorAction Stop } catch { continue }
    if (!$hasRoot) { continue }
    $pattern = if ($scope -like '*plugin-cache') { '*/*/*/skills/*/SKILL.md' }
        elseif ($scope -eq 'claude-synced') { '*/*/SKILL.md' }
        else { '*/SKILL.md' }
    $skillFiles = @()
    try { $skillFiles = @(Get-ChildItem -Path (Join-Path $root $pattern) -File -ErrorAction SilentlyContinue | Sort-Object FullName) } catch { continue }
    foreach ($file in $skillFiles) {
        $for = if ($scope -eq 'agy-builtin') { 'agy' }
            elseif ($scope -like '*claude*') { 'claude' }
            elseif ($scope -in 'project', 'user-agents') { 'codex,agy' }
            else { 'codex' }
        if ($scope -like 'project*') {
            $link = Get-Item -LiteralPath (Join-Path $projectRoot ".claude/skills/$($file.Directory.Name)") -Force -ErrorAction SilentlyContinue
            $target = if ($link.LinkType -eq 'Junction') { [IO.Path]::GetFullPath([string](@($link.Target)[0])).TrimEnd('\') }
            $shared = [IO.Path]::GetFullPath((Join-Path $projectRoot ".agents/skills/$($file.Directory.Name)"))
            if ($target -eq $shared) {
                if ($scope -eq 'project-claude') { continue }   # same skill, already listed under 'project'
                $for = 'codex,claude,agy'
            }
        }
        try { $raw = Get-Content -LiteralPath $file.FullName -Raw -Encoding utf8 -ErrorAction Stop } catch { continue }
        $header = [regex]::Match($raw, '(?ms)^---\r?\n(.*?)^---\s*$').Groups[1].Value
        $name = [regex]::Match($header, '(?m)^name:[ \t]*(.+)$').Groups[1].Value.Trim().Trim('"', "'")
        if (!$name) { $name = $file.Directory.Name }
        $description = [regex]::Match($header, '(?m)^description:[ \t]*([^\r\n]*(?:\r?\n[ \t]+[^\r\n]+)*)').Groups[1].Value.Trim()
        $description = ($description -replace '^[>|][+-]?\s+', '' -replace '\s+', ' ').Trim('"', "'")
        $text = "$name $description"
        if (!@($Query | Where-Object { $text.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { continue }
        [pscustomobject]@{ Scope = $scope; ExpectedFor = $for; Name = $name; Description = $description; Path = $file.FullName }
    }
}

# Project scripts are capabilities too (2026-11-27: a "video" search found nothing while tools/read-video.ps1 existed).
# Their leading comment block is the description; test-*.ps1 are skipped. Any agent can run them.
$toolFiles = @()
try { $toolFiles = @(Get-ChildItem -Path (Join-Path $projectRoot 'tools/*.ps1') -File -ErrorAction SilentlyContinue | Where-Object Name -notlike 'test-*' | Sort-Object Name) } catch { }
foreach ($file in $toolFiles) {
    try { $lines = @(Get-Content -LiteralPath $file.FullName -Encoding utf8 -TotalCount 12 -ErrorAction Stop) } catch { continue }
    $comment = @($lines | ForEach-Object { if ($_ -match '^\s*#\s?(.*)$') { $Matches[1] } else { $null } } | Where-Object { $_ -ne $null })
    $description = (($comment | Select-Object -First 4) -join ' ' -replace '\s+', ' ').Trim()
    $name = $file.BaseName
    $text = "$name $description"
    if (!@($Query | Where-Object { $text.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { continue }
    [pscustomobject]@{ Scope = 'repo-tools'; ExpectedFor = 'codex,claude,agy'; Name = $name; Description = $description; Path = $file.FullName }
}
