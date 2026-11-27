"""python -I make_jobs.py <round> <model> [<model> ...] -> jobs_<round>.json (8 briefs x seeds 11, 22).
Names: <round>_<model>_<Aid>_s<seed>."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from presets import job
B = json.load(open(os.path.join(HERE, "prompts", "briefs.json"), encoding="utf-8"))
rnd, models = sys.argv[1], sys.argv[2:]
jobs = []
for m in models:
    for b in B:
        for s in (11, 22):
            j = job(m, b, s)
            j["name"] = f"{rnd}_{m}_{b['id']}_s{s}"
            jobs.append(j)
out = os.path.join(HERE, f"jobs_{rnd}.json")
json.dump(jobs, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(out, len(jobs))
