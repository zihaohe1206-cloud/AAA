# Run from any directory. Return objects so agents can filter or export the snapshot.
# ExpectedFor is inferred from location; confirm in the live session. Built-in skills are not on disk.
[CmdletBinding()]
param([string[]] $Query = @(''))

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$codexRoot = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$claudeRoot = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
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
}

foreach ($scope in $roots.Keys) {
    $root = $roots[$scope]
    if (!(Test-Path -LiteralPath $root -PathType Container)) { continue }
    $pattern = if ($scope -like '*plugin-cache') { '*/*/*/skills/*/SKILL.md' }
        elseif ($scope -eq 'claude-synced') { '*/*/SKILL.md' }
        else { '*/SKILL.md' }
    foreach ($file in (Get-ChildItem -Path (Join-Path $root $pattern) -File | Sort-Object FullName)) {
        $for = if ($scope -like '*claude*') { 'claude' } else { 'codex' }
        if ($scope -like 'project*') {
            $link = Get-Item -LiteralPath (Join-Path $projectRoot ".claude/skills/$($file.Directory.Name)") -Force -ErrorAction SilentlyContinue
            $target = if ($link.LinkType -eq 'Junction') { [IO.Path]::GetFullPath([string](@($link.Target)[0])).TrimEnd('\') }
            $shared = [IO.Path]::GetFullPath((Join-Path $projectRoot ".agents/skills/$($file.Directory.Name)"))
            if ($target -eq $shared) {
                if ($scope -eq 'project-claude') { continue }   # same skill, already listed under 'project'
                $for = 'codex,claude'
            }
        }
        $raw = Get-Content -LiteralPath $file.FullName -Raw -Encoding utf8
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
foreach ($file in (Get-ChildItem -Path (Join-Path $projectRoot 'tools/*.ps1') -File | Where-Object Name -notlike 'test-*' | Sort-Object Name)) {
    $lines = @(Get-Content -LiteralPath $file.FullName -Encoding utf8 -TotalCount 12)
    $comment = @($lines | ForEach-Object { if ($_ -match '^\s*#\s?(.*)$') { $Matches[1] } else { $null } } | Where-Object { $_ -ne $null })
    $description = (($comment | Select-Object -First 4) -join ' ' -replace '\s+', ' ').Trim()
    $name = $file.BaseName
    $text = "$name $description"
    if (!@($Query | Where-Object { $text.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { continue }
    [pscustomobject]@{ Scope = 'repo-tools'; ExpectedFor = 'codex,claude'; Name = $name; Description = $description; Path = $file.FullName }
}
