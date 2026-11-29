"""Krea 2 character-LoRA evaluation, same protocol as experiments/anime/lora (8 unseen test scenes x seeds 7, 8, 832x1216,
consistency judged against the reference sheet with anime/lora/JUDGE.md and judge/tally.py).
  python -I make_eval.py <round> <arm> [...]   -> jobs_<round>.json (run with tools/image/gen.py)
  python -I make_eval.py judge <round> <arm> [...] -> judge_<round>/ pairs + key + batches (+ JUDGE.md, codex.ps1, tally.py)
Arms (all Krea 2 Turbo fp8_scaled, official 8 steps / cfg 1 / euler simple):
  base_desc     no LoRA, trigger + full appearance description (Anima got 99% this way)
  base_short    no LoRA, trigger only
  lora<step>    LoRA kiri-k2-v1-step<NNNNNN> (copied into tools/image/base/models/loras as kiri-k2-v1-<step>.safetensors),
                trigger only. Optional strength suffix: lora960s08 = strength 0.8.
Captions follow the training captions: "An anime illustration of aaakiri. <scene>".
"""
import glob, json, os, random, re, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
AN = os.path.join(HERE, "..", "..", "anime", "lora")
C = json.load(open(os.path.join(AN, "character.json"), encoding="utf-8"))
T = C["trigger"]
BASE = dict(kind="t2i", unet="krea2_turbo_fp8_scaled.safetensors", clip="qwen3vl_4b_fp8_scaled.safetensors",
            clip_type="krea2", vae="qwen_image_vae.safetensors", steps=8, cfg=1, sampler="euler",
            scheduler="simple", w=832, h=1216)


def job(arm, nl, seed):
    j = dict(BASE, seed=seed)
    ident = f" {C['identity_nl']}" if arm == "base_desc" else ""
    j["prompt"] = f"An anime illustration of {T}.{ident} {nl}"
    m = re.fullmatch(r"lora(\d+)(?:s(\d+))?", arm)
    if m:
        strength = int(m.group(2)) / 10 if m.group(2) else 1.0
        j["loras"] = [[f"kiri-k2-v1-{m.group(1)}.safetensors", strength]]
    return j


def make_jobs(rnd, arms):
    jobs = []
    for a in arms:
        for i, (_tags, nl) in enumerate(C["test_scenes"], 1):
            for s in (7, 8):
                j = job(a, nl, s)
                j["name"] = f"{rnd}_{a}_T{i}_s{s}"
                jobs.append(j)
    out = os.path.join(HERE, f"jobs_{rnd}.json")
    json.dump(jobs, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(out, len(jobs))


def make_judge(rnd, arms):
    from PIL import Image, ImageDraw
    out = os.path.join(HERE, "..", "out", "comfy")
    J = os.path.join(HERE, f"judge_{rnd}")
    os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
    H = 900
    r1 = Image.open(os.path.join(AN, "dataset", "kiri", "01.png")).convert("RGB")
    r3 = Image.open(os.path.join(AN, "dataset", "kiri", "03.png")).convert("RGB")
    r1 = r1.resize((int(r1.width * H / 2 / r1.height), H // 2))
    r3 = r3.resize((int(r3.width * H / 2 / r3.height), H // 2))
    refw = max(r1.width, r3.width)
    items = [(a, t, s) for a in arms for t in range(1, 9) for s in (7, 8)]
    rng = random.Random(f"k2lora-{rnd}"); rng.shuffle(items)
    key, batches = {}, [[] for _ in range(4)]
    for n, (a, t, s) in enumerate(items, 1):
        kid = f"K{n:02d}"
        f = sorted(glob.glob(os.path.join(out, f"{rnd}_{a}_T{t}_s{s}_*.png")), key=os.path.getmtime)[-1]
        cand = Image.open(f).convert("RGB"); cand = cand.resize((int(cand.width * H / cand.height), H))
        im = Image.new("RGB", (refw + 20 + cand.width, H + 30), "white"); d = ImageDraw.Draw(im)
        im.paste(r1, (0, 30)); im.paste(r3, (0, 30 + H // 2)); im.paste(cand, (refw + 20, 30))
        d.text((10, 8), "REFERENCE", fill="black"); d.text((refw + 30, 8), "CANDIDATE", fill="black")
        im.save(os.path.join(J, "pairs", f"{kid}.jpg"), quality=90)
        key[kid] = dict(arm=a, test=t, seed=s)
        batches[(n - 1) % 4].append(dict(id=kid))
    json.dump(key, open(os.path.join(J, "key.json"), "w"), indent=1)
    for i, b in enumerate(batches, 1):
        json.dump(b, open(os.path.join(J, f"batch{i}.json"), "w"), indent=1)
    for f in ("JUDGE.md", os.path.join("judge", "codex.ps1"), os.path.join("judge", "tally.py")):
        shutil.copy(os.path.join(AN, f), J)
    print(len(items), "candidates ->", J)


if sys.argv[1] == "judge":
    make_judge(sys.argv[2], sys.argv[3:])
else:
    make_jobs(sys.argv[1], sys.argv[2:])
