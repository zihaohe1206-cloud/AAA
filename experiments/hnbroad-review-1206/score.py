#!/usr/bin/env python3
"""Score 3-day HN Broad vs Show HN blinded review."""
import json
from pathlib import Path

D = Path(__file__).resolve().parent
key = {x["id"]: x for x in json.loads((D / "key.json").read_text(encoding="utf-8"))}
judges = {}
for j in ("agy", "claude"):
    p = D / j / "triage.json"
    if p.exists():
        judges[j] = {x["id"]: x for x in json.loads(p.read_text(encoding="utf-8"))}

print("| 来源 | 抽样 | " + " | ".join(f"{j} 均分 / 2分 / 1分 / 0分" for j in judges) + " | 两家都 ≥1 |")
print("| --- | ---: | " + " | ".join("---" for _ in judges) + " | ---: |")
for s in ("HN Broad", "Show HN"):
    ids = [i for i, x in key.items() if x["source"] == s]
    cells = []
    for j, r in judges.items():
        sc = [r[i]["score"] for i in ids if i in r]
        cells.append(f"{sum(sc)/len(sc):.2f} / {sc.count(2)} / {sc.count(1)} / {sc.count(0)}" if sc else "n/a")
    both = sum(all(r.get(i, {}).get("score", 0) >= 1 for r in judges.values()) for i in ids)
    print(f"| {s} | {len(ids)} | " + " | ".join(cells) + f" | {both} |")

if len(judges) == 2:
    a, b = judges["agy"], judges["claude"]
    ids = sorted(set(a) & set(b))
    same = sum(a[i]["score"] == b[i]["score"] for i in ids)
    opp = sum(abs(a[i]["score"] - b[i]["score"]) == 2 for i in ids)
    print(f"\n一致 {same}/{len(ids)} ({same/len(ids)*100:.1f}%)，相反（0 对 2）{opp}/{len(ids)}")

# Stratified by HN Broad points
print("\nHN Broad 按 points 分层：")
for label, pred in [("points < 30", lambda p: p < 30), ("points >= 30", lambda p: p >= 30)]:
    ids = [i for i, x in key.items() if x["source"] == "HN Broad" and pred(x.get("points", 0))]
    if not ids:
        continue
    parts = []
    for j, r in judges.items():
        sc = [r[i]["score"] for i in ids if i in r]
        parts.append(f"{j}={sum(sc)/len(sc):.2f} (0分:{sc.count(0)}/{len(sc)})")
    print(f"  {label} (n={len(ids)}): " + ", ".join(parts))

print("\n任一家 ≥1 的条目：")
for i, x in sorted(key.items()):
    s = {j: r[i]["score"] for j, r in judges.items() if i in r}
    if s and max(s.values()) >= 1:
        print(f"  {i} [{x['source']} pts={x.get('points',0)}] {s} {x['title'][:60]}")
        for j, r in judges.items():
            if i in r:
                print(f"      {j}: {r[i]['note'][:110]}")
