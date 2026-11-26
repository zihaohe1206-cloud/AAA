from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import json
from pathlib import Path
import re
from urllib.request import Request, urlopen


root = Path(__file__).resolve().parent
out = root / "out"


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def read_public(url):
    request = Request(url, headers={"User-Agent": "AAA-last30days-comparison/1.0"})
    with urlopen(request, timeout=12) as response:
        return json.load(response)


start, end = map(datetime.fromisoformat, (out / "window.txt").read_text().splitlines())
ledger = [
    json.loads(line)
    for line in (root.parent.parent / "ledger.jsonl").read_text(encoding="utf-8-sig").splitlines()
    if line.strip()
]
repo_pattern = re.compile(r"https?://github\.com/([\w.-]+/[\w.-]+)", re.I)
aliases = {
    "50586292": ["https://github.com/Ricapar/ClawDOS"],
    "50625336": ["https://github.com/spltek/harny", "https://marketplace.visualstudio.com/items?itemName=spltek.harny", "harny"],
    "50653477": ["https://workspaceupdates.googleblog.com/2026/11/mcp-servers-cli-standardized-usage-tiers-now-available.html"],
    "n3": ["https://huggingface.co/ai-sage/GigaChat4-37B-A4B", "https://huggingface.co/ai-sage/GigaChat4-708B-A41B"],
    "n4": ["https://github.com/google-research/google-research/tree/4a7bc8ab0bc770e71a259b7966c500496b99010a/cogentic_research_papers", "cogentic_research_papers"],
}


def ledger_matches(urls):
    needles = {re.sub(r"^https?://", "", url.lower()).rstrip("/") for url in urls}
    needles.update(repo.lower() for url in urls for repo in repo_pattern.findall(url))
    return [
        {k: row.get(k) for k in ("date", "key", "url")}
        for row in ledger
        if any(
            re.search(r"(?<![\w.-])" + re.escape(needle) + r"(?![\w.-])", json.dumps(row).lower())
            for needle in needles
        )
    ]


def ranked_sample(path):
    result = read_json(path)
    rows = []
    for rank, candidate in enumerate(result["ranked_candidates"], start=1):
        item = candidate["source_items"][0]
        item_id = item["item_id"]
        row = {
            "rank": rank,
            "title": item["title"],
            "source": item["source"],
            "item_id": item_id,
            "url": item["url"],
            "published_date": item["published_at"],
            "engagement": item["engagement"],
        }
        row["metadata_url"] = item["metadata"].get("hn_url")
        urls = [url for url in [row["url"], row["metadata_url"], *aliases.get(item_id, [])] if url]
        row["ledger_matches"] = ledger_matches(urls)
        rows.append(row)
    return rows


def verify_date(row):
    if row["source"] == "hackernews":
        try:
            item = read_public(f"https://hacker-news.firebaseio.com/v0/item/{row['item_id']}.json")
            published = datetime.fromtimestamp(item["time"], timezone.utc)
            row["published_utc"] = published.isoformat()
            row["in_exact_window"] = start <= published < end
        except (OSError, ValueError, KeyError, TypeError) as error:
            row["date_error"] = str(error)
    elif row["published_date"] is not None and row["published_date"] < start.date().isoformat():
        row["in_exact_window"] = False


samples = {name: ranked_sample(out / f"{name}.stdout") for name in ("topic", "topic-7d")}
unique = {row["item_id"]: row for rows in samples.values() for row in rows}
with ThreadPoolExecutor(max_workers=8) as executor:
    list(executor.map(verify_date, unique.values()))
for rows in samples.values():
    for row in rows:
        exact = unique[row["item_id"]]
        for key in ("published_utc", "in_exact_window", "date_error"):
            if key in exact:
                row[key] = exact[key]
nominations = []
for nomination in read_json(out / "engine/discover-nominations.json")["nominations"]:
    identifier = nomination["id"]
    for item in nomination["nomination"]["items"]:
        urls = [item["url"], *aliases.get(identifier, [])]
        if item["metadata"].get("hn_url"):
            urls.append(item["metadata"]["hn_url"])
        nominations.append({
            "id": identifier,
            "title": item["title"],
            "url": item["url"],
            "published_date": item["published_at"],
            "ledger_matches": ledger_matches(urls),
        })
output = {"start": start.isoformat(), "end": end.isoformat(), "ledger_rows": len(ledger), **samples,
          "discovery_nominations": nominations}
(out / "sample-audit.json").write_text(json.dumps(output, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
for name, rows in samples.items():
    for row in rows:
        print(name, row["rank"], row.get("published_utc"), row.get("in_exact_window"), row["title"], row["ledger_matches"])
for row in nominations:
    if row["ledger_matches"]:
        print(row["id"], row["ledger_matches"])
