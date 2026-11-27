"""LoRA evaluation jobs (Anima aesthetic v1.0 at inference).  python -I make_eval.py <round> <arm> [...]
Arms: base_desc, base_short, lora<step> (e.g. lora500; LoRA file loras/kiri-v1-<step>.safetensors),
      loradesc<step> (LoRA + full description), turbo_lora<step>, turbo_desc."""
import json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from presets import ANIMA, ANIMA_NEG
C = json.load(open(os.path.join(HERE, "character.json"), encoding="utf-8"))
T = C["trigger"]


def make(arm, tags, nl, seed):
    desc = arm.endswith("desc") or "desc" in arm
    m = re.search(r"(\d+)$", arm)
    ver = re.search(r"v(\d+)_", arm)   # e.g. lorav2_1000 -> kiri-v2-1000; plain lora1000 -> v1
    lora = [[f"kiri-v{ver.group(1) if ver else 1}-{m.group(1)}.safetensors", 1.0]] if m and "lora" in arm else []
    ident_t = f", {C['identity_tags']}" if desc else ""
    ident_n = f" {C['identity_nl']}" if desc else ""
    prompt = f"masterpiece, best quality, safe, 1girl, solo, {T}{ident_t}, {tags}\nAn anime illustration of {T}.{ident_n} {nl}"
    if arm.startswith("turbo"):
        j = dict(ANIMA, unet="anima-turbo-v1.1.safetensors", cfg=1, steps=10)
    else:
        j = dict(ANIMA, unet="anima-aesthetic-v1.0.safetensors", negative=ANIMA_NEG, cfg=4, steps=30)
    j.update(prompt=prompt, loras=lora, sampler="er_sde", scheduler="simple", seed=seed, w=832, h=1216)
    return j


rnd, arms = sys.argv[1], sys.argv[2:]
jobs = []
for a in arms:
    for i, (tags, nl) in enumerate(C["test_scenes"], 1):
        for s in (7, 8):
            j = make(a, tags, nl, s)
            j["name"] = f"{rnd}_{a}_T{i}_s{s}"
            jobs.append(j)
out = os.path.join(HERE, f"jobs_{rnd}.json")
json.dump(jobs, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(out, len(jobs))
