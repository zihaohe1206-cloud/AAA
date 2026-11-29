"""Local vs reference (fal) wins per judge and question, split by local seed (0 = their seed, 1 = seed 11),
plus a three-judge majority on overall.  python -I tally.py"""
import glob, json, os, re
from collections import Counter
H = os.path.dirname(os.path.abspath(__file__))
key = json.load(open(os.path.join(H, "key.json")))
Q = ["fidelity", "defects", "aesthetics", "overall"]


def load(prefix):
    v = {}
    for f in sorted(glob.glob(os.path.join(H, prefix + "*.json"))):
        for r in json.loads(re.search(r"\[.*\]", open(f, encoding="utf-8").read(), re.S).group(0)):
            if r.get("id") in key:
                v[r["id"]] = r
    return v


def side(pid, ans):
    return "tie" if ans not in ("A", "B") else key[pid][ans]


votes = {}
for j in ("codex-b", "claude-b", "agy-b"):
    v = load(j); votes[j] = v
    print(f"\n== {j[:-2]} ({len(v)})  local : ref : tie")
    for q in Q:
        row = []
        for k in (0, 1):
            c = Counter(side(p, r[q]) for p, r in v.items() if key[p]["local_seed_index"] == k)
            row.append(f"seed{'theirs' if k == 0 else '11'} {c['local']}:{c['ref']}:{c['tie']}")
        print(f"  {q:<11}" + "   ".join(row))
print("\n== majority overall (>=2 of 3 judges)")
for k in (0, 1):
    c = Counter()
    for p in key:
        if key[p]["local_seed_index"] != k:
            continue
        s = Counter(side(p, votes[j][p]["overall"]) for j in votes if p in votes[j])
        top, n = s.most_common(1)[0] if s else ("none", 0)
        c[top if n >= 2 else "none"] += 1
    print(f"  seed{'theirs' if k == 0 else '11'}: local {c['local']} : ref {c['ref']} : tie {c['tie']} : no majority {c['none']}")
