"""Krea 2 Turbo jobs on the image-gen prompt set (experiments/image-gen/prompts/set1.json, 8 prompts x seeds 11, 22).
  python -I make_jobs.py smoke              -> jobs_smoke.json (one image per quant, official template settings)
  python -I make_jobs.py r1|r2a|r2b [arm ...] -> jobs_<round>.json (arms default to ROUND_ARMS)
Arms (official template baseline: 8 steps, cfg 1, euler/simple, 1024^2, zeroed negative):
  k8_claude   fp8_scaled + the same agent-expanded caption Z-Image got (claude_fp4 arm in image-gen)
  k4_claude   nvfp4 + same caption
  k8_short    fp8_scaled + the short request
Extra arms can be added in ARMS without touching the others.
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
P = json.load(open(os.path.join(HERE, "..", "image-gen", "prompts", "set1.json"), encoding="utf-8"))
SEEDS = [11, 22]
BASE = dict(kind="t2i", clip="qwen3vl_4b_fp8_scaled.safetensors", clip_type="krea2", vae="qwen_image_vae.safetensors",
            steps=8, cfg=1, sampler="euler", scheduler="simple", w=1024, h=1024)
FP8, FP4 = "krea2_turbo_fp8_scaled.safetensors", "krea2_turbo_nvfp4.safetensors"
ARMS = {
    "k8_claude": dict(unet=FP8, text="claude"),
    "k4_claude": dict(unet=FP4, text="claude"),
    "k8_short": dict(unet=FP8, text="short"),
    # round 2 (research/infer-codex.md A/B 2 and 4)
    "k8_s12": dict(unet=FP8, text="claude", steps=12),
    "k8_1536": dict(unet=FP8, text="claude", w=1536, h=1536),
    # Raw + Comfy-Org Turbo LoRA (research: strength 0.6-0.75, 12-16 steps); cfg 1 keeps it one pass per step
    "raw_tl07": dict(unet="krea2_raw_bf16.safetensors", weight_dtype="fp8_e4m3fn", text="claude", steps=12,
                     loras=[["krea2_turbo_lora_rank_64_bf16.safetensors", 0.7]]),
}
ROUND_ARMS = {"r1": ["k8_claude", "k4_claude", "k8_short"], "r2a": ["k8_s12", "k8_1536"], "r2b": ["raw_tl07"]}


def job(arm, p, seed):
    a = dict(ARMS[arm])
    text = p[a.pop("text")]
    return dict(BASE, **a, prompt=text, seed=seed, name=f"k_{arm}_{p['id']}_s{seed}")


if sys.argv[1] == "smoke":
    jobs = [job(a, P[0], 11) for a in ("k8_claude", "k4_claude")]
    out = "jobs_smoke.json"
else:
    arms = sys.argv[2:] or ROUND_ARMS[sys.argv[1]]
    jobs = [job(a, p, s) for a in arms for p in P for s in SEEDS]
    out = f"jobs_{sys.argv[1]}.json"
json.dump(jobs, open(os.path.join(HERE, out), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(out, len(jobs))
