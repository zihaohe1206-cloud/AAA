# Prototype wide-recall collector for Experiment 2 (zero-login, non-hardcoded-keyword channels). Keep ASCII.
[CmdletBinding()]
param(
    [DateTimeOffset] $Until = [DateTimeOffset]::UtcNow,
    [DateTimeOffset] $Since = $Until.AddDays(-2),
    [string] $OutDir = 'experiments/open-discovery/exp2/live-wide',
    [string] $FeedsFile = 'experiments/open-discovery/exp2/feeds.json',
    [string[]] $Subreddits = @('LocalLLaMA', 'ClaudeAI', 'ChatGPTCoding', 'ClaudeCode', 'AI_Agents', 'GoogleGeminiAI')
)
$ErrorActionPreference = 'Stop'
$start = $Since.ToUniversalTime()
$end = $Until.ToUniversalTime()
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

function Clean-Snippet([string] $Text, [int] $MaxLen = 350) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return '' }
    $s = ($Text -replace '<[^>]+>', ' ')
    $s = [Net.WebUtility]::HtmlDecode($s) -replace '\s+', ' '
    $s = $s.Trim()
    if ($s.Length -gt $MaxLen) { $s = $s.Substring(0, $MaxLen) + '...' }
    $s
}

function Write-Shard([string] $Source, [object[]] $Leads) {
    $slug = ($Source.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    $path = Join-Path $OutDir "discover-$slug.json"
    $doc = [ordered]@{
        source = $Source
        since = $start.ToString('o')
        until = $end.ToString('o')
        fetchedUtc = [DateTimeOffset]::UtcNow.ToString('o')
        leads = @($Leads)
    }
    [IO.File]::WriteAllText("$path.partial", (ConvertTo-Json -InputObject $doc -Depth 5), [Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath "$path.partial" -Destination $path -Force
    Write-Host ("[{0}] saved {1} leads -> {2}" -f $Source, @($Leads).Count, (Split-Path $path -Leaf))
}

function New-WideLead($Source, [DateTimeOffset] $Time, $Title, $Url, $Project, $Snippet = '', $Engagement = '') {
    if ($Time -ge $start -and $Time -lt $end -and $Title -and $Url) {
        [pscustomobject]@{
            Source = $Source
            TimeUtc = $Time.UtcDateTime.ToString('yyyy-MM-ddTHH:mm:ssZ')
            Title = [string]$Title
            Url = [string]$Url
            Project = if ($Project) { [string]$Project } else { $null }
            Snippet = [string]$Snippet
            Engagement = [string]$Engagement
        }
    }
}

# 1. HN Broad (keyword-free, points >= 5)
try {
    $filter = "created_at_i>=$($start.ToUnixTimeSeconds()),created_at_i<$($end.ToUnixTimeSeconds() + 1),points>=5"
    $uri = 'https://hn.algolia.com/api/v1/search_by_date?tags=story&hitsPerPage=120&numericFilters=' + [uri]::EscapeDataString($filter)
    $res = Invoke-RestMethod -Uri $uri -TimeoutSec 20 -MaximumRetryCount 2 -RetryIntervalSec 2
    $hnLeads = @(@(foreach ($item in $res.hits) {
        $t = [DateTimeOffset]::FromUnixTimeSeconds($item.created_at_i)
        New-WideLead 'HN Broad' $t "$($item.title) [$($item.points)]" "https://news.ycombinator.com/item?id=$($item.objectID)" $item.url (Clean-Snippet $item.story_text 300) "pts=$($item.points),c=$($item.num_comments)"
    }) | Select-Object -First 60)
    Write-Shard 'HN Broad' $hnLeads
} catch { Write-Warning "HN Broad failed: $($_.Exception.Message)" }

# 2. Lobsters AI
try {
    $items = Invoke-RestMethod -Uri 'https://lobste.rs/t/ai.json' -TimeoutSec 20 -MaximumRetryCount 2 -RetryIntervalSec 2
    $lobLeads = @(@(foreach ($it in $items) {
        if (!$it.created_at) { continue }
        $t = [DateTimeOffset]::Parse([string]$it.created_at)
        $ext = if ($it.url -and $it.url -ne $it.comments_url) { $it.url } else { $null }
        New-WideLead 'Lobsters' $t "$($it.title) [$($it.score)]" $it.comments_url $ext (Clean-Snippet $it.description_plain 300) "pts=$($it.score),c=$($it.comment_count)"
    }) | Select-Object -First 40)
    Write-Shard 'Lobsters' $lobLeads
} catch { Write-Warning "Lobsters failed: $($_.Exception.Message)" }

# 3. V2EX Latest + Create + Programmer (with content snippet)
try {
    $v2Seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $v2Leads = [Collections.Generic.List[object]]::new()
    foreach ($ep in @(
        'https://www.v2ex.com/api/topics/latest.json',
        'https://www.v2ex.com/api/topics/show.json?node_name=create',
        'https://www.v2ex.com/api/topics/show.json?node_name=programmer'
    )) {
        try {
            $topics = Invoke-RestMethod -Uri $ep -TimeoutSec 15 -MaximumRetryCount 1 -RetryIntervalSec 2
            foreach ($topic in $topics) {
                if (!$topic.url -or !$v2Seen.Add([string]$topic.url)) { continue }
                $t = [DateTimeOffset]::FromUnixTimeSeconds([long]$topic.created)
                $lead = New-WideLead 'V2EX Wide' $t $topic.title $topic.url $null (Clean-Snippet $topic.content 300) "replies=$($topic.replies)"
                if ($lead) { $v2Leads.Add($lead) }
            }
        } catch { Write-Warning "V2EX endpoint $ep failed: $($_.Exception.Message)" }
    }
    Write-Shard 'V2EX Wide' @($v2Leads | Select-Object -First 60)
} catch { Write-Warning "V2EX Wide failed: $($_.Exception.Message)" }

# 4. Reddit Wide (Arctic Shift with selftext, hybrid top-score + substantive text/link)
try {
    $redLeads = [Collections.Generic.List[object]]::new()
    foreach ($sr in $Subreddits) {
        $mine = [Collections.Generic.List[object]]::new()
        $before = $end.ToUnixTimeSeconds() + 1
        for ($page = 0; $page -lt 4; $page++) {
            Start-Sleep -Milliseconds 1100
            $uri = "https://arctic-shift.photon-reddit.com/api/posts/search?subreddit=$sr&after=$($start.ToUnixTimeSeconds())&before=$before&limit=100&sort=desc&fields=id,title,selftext,url,created_utc,score,num_comments"
            try { $posts = @((Invoke-RestMethod -Uri $uri -TimeoutSec 20 -MaximumRetryCount 1 -RetryIntervalSec 2).data) }
            catch { Write-Warning "Reddit r/$sr page $page failed: $($_.Exception.Message)"; break }
            foreach ($p in $posts) { if ($p) { $mine.Add($p) } }
            if ($posts.Count -lt 100) { break }
            $before = [long]$posts[-1].created_utc
        }
        if (!$mine.Count) { continue }
        $pickedSr = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $subOut = [Collections.Generic.List[object]]::new()
        # Top 5 by score
        foreach ($p in @($mine | Sort-Object { [int]$_.score } -Descending | Select-Object -First 5)) {
            if ($pickedSr.Add([string]$p.id)) { $subOut.Add($p) }
        }
        # Top 8 substantive posts (selftext >= 200 chars or external link, newest first)
        foreach ($p in @($mine | Where-Object {
            ($_.selftext -and ([string]$_.selftext).Trim().Length -ge 200) -or
            ($_.url -and $_.url -notmatch '^https?://([a-z]+\.)?(reddit\.com|redd\.it)/')
        } | Select-Object -First 8)) {
            if ($pickedSr.Add([string]$p.id)) { $subOut.Add($p) }
        }
        foreach ($p in $subOut) {
            $permalink = "https://www.reddit.com/r/$sr/comments/$($p.id)/"
            $ext = if ($p.url -and $p.url -notmatch '^https?://([a-z]+\.)?(reddit\.com|redd\.it)/') { $p.url } else { $null }
            $lead = New-WideLead 'Reddit Wide' ([DateTimeOffset]::FromUnixTimeSeconds([long]$p.created_utc)) "$($p.title) [r/$sr $($p.score)]" $permalink $ext (Clean-Snippet $p.selftext 380) "pts=$($p.score),c=$($p.num_comments)"
            if ($lead) { $redLeads.Add($lead) }
        }
    }
    Write-Shard 'Reddit Wide' @($redLeads)
} catch { Write-Warning "Reddit Wide failed: $($_.Exception.Message)" }

# 5. RSS / Atom Official Releases & Engineering Blogs
try {
    $feeds = Get-Content -Raw -LiteralPath $FeedsFile | ConvertFrom-Json
    $rssLeads = [Collections.Generic.List[object]]::new()
    foreach ($f in $feeds) {
        try {
            $resp = Invoke-WebRequest -Uri $f.url -TimeoutSec 15 -MaximumRetryCount 1 -RetryIntervalSec 2 -Headers @{ 'User-Agent' = 'AAA-Discovery/1.0' }
            $xmlText = $resp.Content
            if ($xmlText -is [byte[]]) { $xmlText = [Text.Encoding]::UTF8.GetString($xmlText) }
            [xml]$doc = $xmlText
            $ns = New-Object Xml.XmlNamespaceManager($doc.NameTable)
            $ns.AddNamespace('atom', 'http://www.w3.org/2005/Atom')
            # Atom entries
            $entries = $doc.SelectNodes('//atom:entry', $ns)
            if ($entries -and $entries.Count -gt 0) {
                foreach ($e in $entries) {
                    $title = $e.SelectSingleNode('atom:title', $ns).InnerText
                    $linkNode = $e.SelectSingleNode('atom:link[@rel="alternate"]', $ns)
                    if (!$linkNode) { $linkNode = $e.SelectSingleNode('atom:link', $ns) }
                    $link = if ($linkNode) { $linkNode.GetAttribute('href') } else { '' }
                    $dtNode = $e.SelectSingleNode('atom:updated', $ns)
                    if (!$dtNode) { $dtNode = $e.SelectSingleNode('atom:published', $ns) }
                    if (!$dtNode -or !$link) { continue }
                    $t = [DateTimeOffset]::Parse($dtNode.InnerText)
                    $sumNode = $e.SelectSingleNode('atom:summary', $ns)
                    if (!$sumNode) { $sumNode = $e.SelectSingleNode('atom:content', $ns) }
                    $snip = if ($sumNode) { Clean-Snippet $sumNode.InnerText 350 } else { '' }
                    $lead = New-WideLead 'Feeds' $t "[$($f.name)] $title" $link $link $snip "kind=$($f.kind)"
                    if ($lead) { $rssLeads.Add($lead) }
                }
            } else {
                # RSS 2.0 items
                foreach ($item in $doc.SelectNodes('//item')) {
                    $title = $item.title
                    $link = $item.link
                    $pub = $item.pubDate
                    if (!$pub -or !$link) { continue }
                    try { $t = [DateTimeOffset]::Parse([string]$pub) } catch { continue }
                    $snip = Clean-Snippet ([string]$item.description) 350
                    $lead = New-WideLead 'Feeds' $t "[$($f.name)] $title" $link $link $snip "kind=$($f.kind)"
                    if ($lead) { $rssLeads.Add($lead) }
                }
            }
        } catch {
            Write-Warning "Feed '$($f.name)' failed: $($_.Exception.Message)"
        }
    }
    Write-Shard 'Feeds' @($rssLeads)
} catch { Write-Warning "Feeds failed: $($_.Exception.Message)" }

# 6. Also run standard Show HN, HF Daily Papers, GitHub Trending, Trendshift into the same OutDir
try {
    & (Join-Path $PSScriptRoot '../../../tools/discover.ps1') -Since $start -Until $end -Sources 'Show HN,HF Daily Papers,GitHub Trending,Trendshift' -Limit 15 -OutDir $OutDir | Out-Null
} catch { Write-Warning "Standard sources failed: $($_.Exception.Message)" }
$global:LASTEXITCODE = 0
