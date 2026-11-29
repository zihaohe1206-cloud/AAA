"""Per arm: share of the 7 checklist features present, 'same character' rate, mean quality; per judge.
python -I tally.py [key.json]"""
import glob, json, os, re, sys
from collections import defaultdict
H = os.path.dirname(os.path.abspath(__file__))
key = json.load(open(os.path.join(H, sys.argv[1] if len(sys.argv) > 1 else "key.json")))
F = ["teal", "bob", "braid", "hetero", "hairpin", "freckles", "raincoat"]
for prefix in ("codex-b", "claude-b", "agy-b"):
    v = {}
    for f in sorted(glob.glob(os.path.join(H, prefix + "*.json"))):
        for r in json.loads(re.search(r"\[.*\]", open(f, encoding="utf-8").read(), re.S).group(0)):
            if r["id"] in key:
                v[r["id"]] = r
    agg = defaultdict(lambda: defaultdict(float)); n = defaultdict(int)
    for kid, r in v.items():
        a = key[kid]["arm"]; n[a] += 1
        for f in F:
            agg[a][f] += bool(r.get(f))
        agg[a]["same"] += bool(r.get("same")); agg[a]["quality"] += float(r.get("quality", 0))
    print(f"\n== {prefix[:-2]} ({len(v)})")
    print(f"{'arm':<12}" + "".join(f"{f:>9}" for f in F) + f"{'feat%':>8}{'same':>7}{'qual':>6}")
    for a in sorted(n):
        feat = sum(agg[a][f] for f in F) / (7 * n[a])
        print(f"{a:<12}" + "".join(f"{agg[a][f] / n[a]:>9.2f}" for f in F)
              + f"{feat:>8.0%}{agg[a]['same'] / n[a]:>7.0%}{agg[a]['quality'] / n[a]:>6.2f}")
    sus = [r["id"] for r in v.values() if r.get("suspicious")]
    print("suspicious:", sus or "none")
