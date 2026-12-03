import json, os, random, re

DAYS = {
    "2026-12-01": "runs/2026-12-01/merged.json",
    "2026-12-02": "runs/2026-12-02/merged.json",
    "2026-12-03": "experiments/open-discovery/exp1/day-03/merged.json",
}

# Pre-registered gold set from CONSENSUS.md (key/substring matchers)
GOLD = {
    "2026-12-01": [
        ("G01", "official", "gpt-5, gpt-5-mini, o3 stop working"),
        ("G02", "official", "opt-out from training ai models on your search"),
        ("G03", "official", "antigravity acp \"custom-agent\" reverts 4x"),
        ("G04", "experience", "1,000 hours of claude code taught me"),
    ],
    "2026-12-02": [
        ("G05", "experience", "giving an llm agent 15 tools instead of 3"),
        ("G06", "official", "use of the official agy cli from claude code is now explicitly allowed"),
        ("G07", "experience", "bleed 90% of their prompt cache"),
    ],
    "2026-12-03": [
        ("G08", "experience", "antigravity 的 5h 和周额度到底砍了多少"),
        ("G09", "experience", "measured cost per finished coding task instead of per token"),
        ("G10", "experience", "three claude code multi-agent tools vs. one plain session on web-bench"),
        ("G11", "official", "common flaw in mcp server authentication may allow account takeovers"),
        ("G12", "tool", "google-labs-code/stitch-skills"),
        ("G13", "tool", "linger：我们做了一个比 grok bot 还好用的本地个人 agent"),
        ("G14", "tool", "pipiti. pi coding agent"),
    ],
}

def band_engagement(title, sources):
    # Extract rough engagement from title tags without exposing exact platform bias
    m_pts = re.search(r'\[(\d+)\]\s*$', title)
    m_red = re.search(r'\[r/\w+\s+(\d+)\]\s*$', title)
    m_stars = re.search(r'\[\+(\d+)\s+stars\s+(today|this week|this month)\]', title)
    m_ts = re.search(r'\[Trendshift\s+#(\d+)\]', title)
    m_inst = re.search(r'\[(\d+)\s+installs', title)
    val = None
    if m_pts:
        v = int(m_pts.group(1))
        val = "high" if v >= 50 else ("med" if v >= 10 else "low")
    elif m_red:
        v = int(m_red.group(1))
        val = "high" if v >= 200 else ("med" if v >= 30 else "low")
    elif m_stars:
        v = int(m_stars.group(1))
        per = m_stars.group(2)
        daily = v / (1 if per == "today" else 7 if per == "this week" else 30)
        val = "high" if daily >= 500 else ("med" if daily >= 150 else "low")
    elif m_ts:
        r = int(m_ts.group(1))
        val = "high" if r <= 5 else ("med" if r <= 15 else "low")
    elif m_inst:
        v = int(m_inst.group(1))
        val = "high" if v >= 3000 else ("med" if v >= 800 else "low")
    else:
        val = "unknown"
    return val

def clean_title(title):
    # Strip trailing engagement/source tags so LLM judges substance, not raw upvote numbers
    t = re.sub(r'\s*\[(?:r/\w+\s+\d+|\d+|\+\d+\s+stars\s+[^\]]+|Trendshift\s+#\d+|\d+\s+installs[^\]]*)\]\s*$', '', title).strip()
    return t

def rule_track(lead):
    srcs = set(lead.get("Sources") or [])
    if srcs == {"HF Daily Papers"}:
        return "research"
    if srcs & {"Reddit", "V2EX", "YouTube"} and not (srcs & {"GitHub Trending", "Trendshift", "Show HN"}):
        return "experience"
    if "HN" in srcs and not (srcs & {"Show HN", "GitHub Trending", "Trendshift"}):
        if not lead.get("Project") or "github.com" not in (lead.get("Project") or ""):
            return "experience"
    return "tool"

def select_b1(leads):
    unseen = [l for l in leads if not l.get("Known")]
    # Caps: tool <= 4, experience <= 6, research <= 2 (total 12, backfill remaining)
    caps = {"tool": 4, "experience": 6, "research": 2}
    counts = {k: 0 for k in caps}
    picked = []
    picked_keys = set()
    # First pass: take highest Score per track up to cap
    for l in unseen:
        tr = rule_track(l)
        if counts[tr] < caps[tr]:
            picked.append(l)
            picked_keys.add(l["Key"])
            counts[tr] += 1
        if len(picked) >= 12:
            break
    # Backfill if < 12
    for l in unseen:
        if len(picked) >= 12:
            break
        if l["Key"] not in picked_keys:
            picked.append(l)
            picked_keys.add(l["Key"])
    return picked

os.makedirs("experiments/open-discovery/exp1/batches", exist_ok=True)
summary = {}

for day, path in DAYS.items():
    data = json.load(open(path))
    leads = data["leads"]
    unseen = [l for l in leads if not l.get("Known")]
    top12_a = unseen[:12]
    top12_b1 = select_b1(leads)

    print(f"\n================ {day} (total={len(leads)}, unseen={len(unseen)}) ================")
    a_keys = {l["Key"] for l in top12_a}
    b1_keys = {l["Key"] for l in top12_b1}
    gold_found = []
    for gid, gcat, pat in GOLD[day]:
        matches = [(i+1, l) for i, l in enumerate(unseen) if pat in l["Title"].lower()]
        if matches:
            rank, l = matches[0]
            in_a = l["Key"] in a_keys
            in_b1 = l["Key"] in b1_keys
            gold_found.append({"gid": gid, "cat": gcat, "key": l["Key"], "rank_a": rank, "score_a": l["Score"], "in_a": in_a, "in_b1": in_b1, "title": l["Title"][:90]})
            print(f"  [{gid}/{gcat:10s}] rank_A=#{rank:03d} Score={l['Score']:+d} | A={'HIT ' if in_a else 'miss'} | B1={'HIT ' if in_b1 else 'miss'} | {l['Title'][:85]}")
        else:
            print(f"  [{gid}/{gcat:10s}] NOT FOUND in unseen pool! pat={pat}")

    # Build shuffled batch for B2 (all unseen items)
    rng = random.Random(42)
    indexed = list(unseen)
    rng.shuffle(indexed)
    batch = []
    id_map = {}
    for idx, l in enumerate(indexed, 1):
        iid = f"L{idx:03d}"
        id_map[iid] = l
        srcs = l.get("Sources") or []
        kind = "paper" if "HF Daily Papers" in srcs else (
            "repo_chart" if (set(srcs) & {"GitHub Trending", "Trendshift", "skills.sh Trending"}) else (
            "video" if "YouTube" in srcs else "community"
        ))
        batch.append({
            "id": iid,
            "title": clean_title(l["Title"]),
            "kind": kind,
            "has_code_link": bool(l.get("Project") and any(d in (l.get("Project") or "") for d in ["github.com", "huggingface.co", "arxiv.org"])),
            "engagement": band_engagement(l["Title"], srcs),
            "cross_source": len(srcs) >= 2,
            "skills_only": srcs == ["skills.sh Trending"],
        })
    json.dump(batch, open(f"experiments/open-discovery/exp1/batches/b2-input-{day}.json", "w"), ensure_ascii=False, indent=2)
    json.dump(id_map, open(f"experiments/open-discovery/exp1/batches/b2-map-{day}.json", "w"), ensure_ascii=False, indent=2)
    json.dump({"top12_a": top12_a, "top12_b1": top12_b1, "gold": gold_found}, open(f"experiments/open-discovery/exp1/batches/ab1-{day}.json", "w"), ensure_ascii=False, indent=2)
    summary[day] = {
        "unseen": len(unseen),
        "gold_total": len(gold_found),
        "gold_a": sum(1 for g in gold_found if g["in_a"]),
        "gold_b1": sum(1 for g in gold_found if g["in_b1"]),
    }

print("\n=== SUMMARY (A vs B1) ===")
tot_g = sum(v["gold_total"] for v in summary.values())
tot_a = sum(v["gold_a"] for v in summary.values())
tot_b1 = sum(v["gold_b1"] for v in summary.values())
for d, v in summary.items():
    print(f"  {d}: unseen={v['unseen']:3d} | Gold A={v['gold_a']}/{v['gold_total']} | Gold B1={v['gold_b1']}/{v['gold_total']}")
print(f"  TOTAL     : Gold A={tot_a}/{tot_g} | Gold B1={tot_b1}/{tot_g}")
