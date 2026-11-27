"""Unblind round-1 judgments: per comparison, wins for the first-named arm / second arm / ties, per judge and
criterion, plus judge agreement on 'overall'.  python -I tally.py [glob-prefix ...]  (default: codex-b claude-b)"""
import glob, json, os, re, sys
from collections import Counter, defaultdict
H = os.path.dirname(os.path.abspath(__file__))
key = json.load(open(os.path.join(H, "key.json")))
COMP = {"C1": ("short_fp4", "short_bf16"), "C2": ("short_fp4", "short_fp4_sde"), "C3": ("short_fp4", "local_fp4"),
        "C4": ("short_fp4", "claude_fp4"), "C5": ("local_fp4", "claude_fp4"), "C6": ("claude_fp4", "klein_claude")}
CRIT = ["fidelity", "defects", "aesthetics", "overall"]


def load(prefix):
    v = {}
    for f in sorted(glob.glob(os.path.join(H, prefix + "*.json"))):
        if f.endswith("-medium.json") and "low" not in prefix and prefix.endswith("-b"): pass
        txt = open(f, encoding="utf-8").read()
        m = re.search(r"\[.*\]", txt, re.S)
        for r in json.loads(m.group(0)):
            v[r["id"]] = r
    return v


def arm_of(pid, letter):
    return key[pid][letter] if letter in "AB" else "tie"


judges = {p.rstrip("-b"): load(p) for p in (sys.argv[1:] or ["codex-b", "claude-b"])}
for j, v in judges.items():
    print(f"\n== {j}: {len(v)} judgments")
    t = defaultdict(Counter)
    for pid, r in v.items():
        c = key[pid]["comp"]
        for k in CRIT:
            t[(c, k)][arm_of(pid, r[k])] += 1
    for c, (x, y) in COMP.items():
        row = "  ".join(f"{k[:4]} {t[(c, k)][x]:2d}-{t[(c, k)][y]:2d}-{t[(c, k)]['tie']:2d}" for k in CRIT)
        print(f"{c} {x:>13} vs {y:<13} {row}")
names = list(judges)
if len(names) == 2:
    a, b = (judges[n] for n in names)
    for k in CRIT:
        same = sum(1 for pid in key if pid in a and pid in b and arm_of(pid, a[pid][k]) == arm_of(pid, b[pid][k]))
        opp = sum(1 for pid in key if pid in a and pid in b and {arm_of(pid, a[pid][k]), arm_of(pid, b[pid][k])} ==
                  {key[pid]["A"], key[pid]["B"]})
        print(f"agreement {k:<10} same {same}/{len(key)}  opposite {opp}")
sus = [(j, r["id"], r["suspicious"]) for j, v in judges.items() for r in v.values() if r.get("suspicious")]
print("suspicious:", sus or "none")
