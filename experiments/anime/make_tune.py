"""Round B: Anima aesthetic tuning arms, each one change from the ra2 baseline (er_sde/simple, CFG 4, 30 steps,
tags+NL prompt).  python -I make_tune.py <arm> [...] -> jobs_rb.json.  Names rb_<arm>_<Aid>_s<seed>."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from presets import job
B = json.load(open(os.path.join(HERE, "prompts", "briefs.json"), encoding="utf-8"))
ARMS = {
    "unipc": dict(sampler="uni_pc", scheduler="ddim_uniform"),           # HF discussion #165 default
    "unipcs": dict(sampler="uni_pc", scheduler="simple"),                # #165 reply preferred over ddim_uniform
    "hires25": dict(hires=dict(scale=1.5, denoise=0.25, steps=18, sampler="euler_ancestral")),
    "cfg3": dict(cfg=3),                                                 # card: aesthetic tolerates CFG 3
    "hires": dict(hires=dict(scale=1.5, denoise=0.35, steps=18, sampler="euler_ancestral")),  # civitai/note.com
    "boost": dict(loras=[["anima-highres-aesthetic-boost.safetensors", 1.0]]),
}


def prompt_variant(arm, b):
    if arm == "nlonly":
        return dict(prompt=f"masterpiece, best quality, safe\n{b['nl']}")
    if arm == "tagsonly":
        return dict(prompt=f"masterpiece, best quality, safe, {b['tags']}")
    return {}


jobs = []
for a in sys.argv[1:]:
    for b in B:
        for s in (11, 22):
            j = job("anima_aes", b, s, **ARMS.get(a, {}), **prompt_variant(a, b))
            j["name"] = f"rb_{a}_{b['id']}_s{s}"
            jobs.append(j)
json.dump(jobs, open(os.path.join(HERE, "jobs_rb.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(jobs))
