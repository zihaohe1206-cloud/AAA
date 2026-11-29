"""Tally blind judgments for a round: python -I tally.py r1
Reads judge_<r>/key.json and every judge_<r>/<judge>-b<N>*.json (JSON array, possibly wrapped in prose or ```).
Prints, per comparison and judge, wins for each arm on each question, plus how often two judges agree on overall.
"""
import glob, json, os, re, sys
from collections import defaultdict
HERE = os.path.dirname(os.path.abspath(__file__))
J = os.path.join(HERE, f"judge_{sys.argv[1]}")
key = json.load(open(os.path.join(J, "key.json")))
QS = ("fidelity", "defects", "aesthetics", "overall")


def load(path):
    t = open(path, encoding="utf-8", errors="replace").read()
    m = re.search(r"\[\s*\{.*\}\s*\]", t, re.S)
    return json.loads(m.group(0)) if m else []


votes = defaultdict(dict)  # judge -> id -> row
for f in glob.glob(os.path.join(J, "*-b*.json")):
    judge = os.path.basename(f).split("-b")[0]
    for row in load(f):
        votes[judge][row["id"]] = row
comps = sorted({v["comp"] for v in key.values()})
for c in comps:
    ids = [i for i, v in key.items() if v["comp"] == c]
    arms = sorted({key[ids[0]]["A"], key[ids[0]]["B"]})
    print(f"\n{c}: {arms[0]} vs {arms[1]}  ({len(ids)} pairs)")
    for judge in sorted(votes):
        line = []
        for q in QS:
            n = {arms[0]: 0, arms[1]: 0, "tie": 0}
            for i in ids:
                r = votes[judge].get(i)
                if not r:
                    continue
                a = r.get(q)
                n[key[i][a] if a in ("A", "B") else "tie"] += 1
            line.append(f"{q} {n[arms[0]]}:{n[arms[1]]}:{n['tie']}")
        print(f"  {judge:<8} " + "  ".join(line))
    js = sorted(votes)
    if len(js) >= 3:  # majority on overall: an arm needs at least 2 of the judges, else "split"
        m = {arms[0]: 0, arms[1]: 0, "split": 0}
        for i in ids:
            picks = [key[i][votes[j][i]["overall"]] if votes[j].get(i, {}).get("overall") in ("A", "B") else "tie"
                     for j in js]
            top = [a for a in arms if picks.count(a) * 2 > len(js)]
            m[top[0] if top else "split"] += 1
        print(f"  majority overall {arms[0]} {m[arms[0]]} : {arms[1]} {m[arms[1]]} : split {m['split']}")
    if len(js) >= 2:
        both = [i for i in ids if all(i in votes[j] for j in js[:2])]
        same = sum(votes[js[0]][i]["overall"] == votes[js[1]][i]["overall"] for i in both)
        opp = sum({votes[js[0]][i]["overall"], votes[js[1]][i]["overall"]} == {"A", "B"} for i in both)
        print(f"  agree {same}/{len(both)}, opposite {opp}")
