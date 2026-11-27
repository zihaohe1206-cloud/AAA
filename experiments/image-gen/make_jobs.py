"""Build job lists for round 1 from prompts/set1.json.
  python -I make_jobs.py textgen            -> jobs_r1_textgen.json (local Qwen3-4B upsampling)
  python -I make_jobs.py images [arm ...]   -> jobs_r1_images.json (reads out/results.jsonl for local expansions)
Arms: short_fp4 short_bf16 local_fp4 claude_fp4 short_fp4_sde
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
P = json.load(open(os.path.join(HERE, "prompts", "set1.json"), encoding="utf-8"))
SYS = open(os.path.join(HERE, "prompts", "upsampler_flux3_template.txt"), encoding="utf-8").read()
SEEDS = [11, 22]
FP4, BF16 = "z_image_turbo_nvfp4.safetensors", "z_image_turbo_bf16.safetensors"


def local_texts():
    t = {}
    for line in open(os.path.join(HERE, "out", "results.jsonl"), encoding="utf-8"):
        r = json.loads(line)
        if r["name"].startswith("r1_tg_"):
            t[r["name"][6:]] = r["text"].strip()
    return t


def arm(name, p, seed, loc):
    base = dict(kind="zimage", seed=seed, unet=FP4, prompt=p["short"])
    if name == "short_bf16": base["unet"] = BF16
    if name == "local_fp4": base["prompt"] = loc[p["id"]]
    if name == "claude_fp4": base["prompt"] = p["claude"]
    if name == "short_fp4_sde": base.update(sampler="dpmpp_sde", scheduler="beta")
    base["name"] = f"r1_{name}_{p['id']}_s{seed}"
    return base


if sys.argv[1] == "textgen":
    jobs = [dict(name=f"r1_tg_{p['id']}", kind="textgen", system=SYS, prompt=p["short"], seed=1, max_length=700)
            for p in P]
    out = "jobs_r1_textgen.json"
else:
    arms = sys.argv[2:] or ["short_fp4", "local_fp4", "claude_fp4", "short_fp4_sde"]
    loc = local_texts() if "local_fp4" in arms else {}
    jobs = [arm(a, p, s, loc) for a in arms for p in P for s in SEEDS]
    out = "jobs_r1_images.json"
json.dump(jobs, open(os.path.join(HERE, out), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(out, len(jobs))
