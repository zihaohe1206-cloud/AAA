# Count right vs wrong spellings of key terms in SRT files (Chinese glossary test).
param([Parameter(Mandatory)][string[]]$Files)
$rows = foreach ($f in $Files) {
    $t = Get-Content $f -Raw -Encoding utf8
    $c = { param($p) ([regex]::Matches($t, $p)).Count }
    [pscustomobject]@{
        file      = Split-Path $f -Leaf
        Claude    = & $c 'Claude'
        Cloud误   = & $c '(?i)cloud'
        Anthropic = & $c 'Anthropic'
        A误       = (& $c '(?i)\ban[a-z]*(ro|thro)[a-z]*ic\b') - (& $c 'Anthropic')
        会话      = & $c '会话'
        绘画误    = & $c '绘画'
        segments  = & $c '-->'
    }
}
$rows | Format-Table -AutoSize | Out-String -Width 200
