"""Average rank per model and criterion (1 = best) for each judge, plus Spearman agreement between judges on
'overall'.  python -I tally.py"""
import glob, json, os, re
from collections import defaultdict
H = os.path.dirname(os.path.abspath(__file__))
key = json.load(open(os.path.join(H, "key.json")))
CRIT = ["fidelity", "anatomy", "aesthetics", "overall"]


def load(prefix):
    v = {}
    for f in sorted(glob.glob(os.path.join(H, prefix + "*.json"))):
        for r in json.loads(re.search(r"\[.*\]", open(f, encoding="utf-8").read(), re.S).group(0)):
            v[r["id"]] = r
    return v


def ranks(gid, order):  # order: positions 1-6 best->worst -> {model: rank}
    return {key[gid]["order"][p - 1]: i + 1 for i, p in enumerate(order)}


J = {"codex": load("codex-b"), "claude": load("claude-b")}
models = key["G01"]["order"]
for j, v in J.items():
    s = defaultdict(list)
    for gid, r in v.items():
        for c in CRIT:
            for m, k in ranks(gid, r[c]).items():
                s[(m, c)].append(k)
    print(f"\n== {j} ({len(v)} grids)  mean rank, 1 = best")
    print(f"{'model':<12}" + "".join(f"{c:>11}" for c in CRIT))
    for m in sorted(models, key=lambda m: sum(s[(m, 'overall')])):
        print(f"{m:<12}" + "".join(f"{sum(s[(m, c)]) / len(s[(m, c)]):>11.2f}" for c in CRIT))
rho = []
for gid in key:
    if gid in J["codex"] and gid in J["claude"]:
        a, b = ranks(gid, J["codex"][gid]["overall"]), ranks(gid, J["claude"][gid]["overall"])
        rho.append(1 - 6 * sum((a[m] - b[m]) ** 2 for m in a) / (6 * 35))
print(f"\nSpearman overall per grid: mean {sum(rho) / len(rho):.2f}")
print("suspicious:", [(j, r["id"]) for j, v in J.items() for r in v.values() if r.get("suspicious")] or "none")
