"""Local Krea 2 vs a user's published Krea 2 Turbo outputs (sjh9714/krea2-wildcards, hosted on fal).
  python -I make_community.py jobs   -> jobs_community.json (official local template, seeds = their fal seed and 11)
  python -I make_community.py pairs  -> judge/pairs, key.json, batch1-2.json (local vs reference, sides random)
  python -I make_community.py pairs-eq -> judge-eq/: same, but the local PNG is first re-encoded as WebP at the
                                          size of the reference file (the references are compressed WebP)
The fal endpoint hides steps/cfg/sampler and its seeds do not transfer, so this compares quality on the same
prompt, not pixel reproduction. References are WebP; both sides are resized to 768 px JPEG in the pairs.
"""
import glob, json, os, random, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
S = json.load(open(os.path.join(HERE, "samples.json"), encoding="utf-8"))["samples"]
BASE = dict(kind="t2i", unet="krea2_turbo_fp8_scaled.safetensors", clip="qwen3vl_4b_fp8_scaled.safetensors",
            clip_type="krea2", vae="qwen_image_vae.safetensors", steps=8, cfg=1, sampler="euler",
            scheduler="simple", w=1024, h=1024)


def seeds(s):
    return [s["fal_seed"], 11]


if sys.argv[1] == "jobs":
    jobs = [dict(BASE, prompt=s["prompt"], seed=sd, name=f"c_{s['id']}_s{k}") for s in S for k, sd in enumerate(seeds(s))]
    json.dump(jobs, open(os.path.join(HERE, "jobs_community.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(jobs), "jobs")
else:
    from PIL import Image, ImageDraw
    out = os.path.join(HERE, "..", "out", "comfy")
    EQ = sys.argv[1] == "pairs-eq"  # same layout, local side size-matched to the reference WebP
    J = os.path.join(HERE, "judge-eq" if EQ else "judge")
    os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
    items = [(s, k) for s in S for k in (0, 1)]
    rng = random.Random("krea2-community"); rng.shuffle(items)
    key, batches, W = {}, [[], []], 768
    for i, (s, k) in enumerate(items):
        pid = f"X{i + 1:02d}"
        loc = sorted(glob.glob(os.path.join(out, f"c_{s['id']}_s{k}_*.png")), key=os.path.getmtime)[-1]
        ref = os.path.join(HERE, "ref", os.path.basename(s["image"]))
        if EQ:  # re-encode the local PNG as WebP at the quality whose size is closest to the reference file
            import io
            target, src, best = os.path.getsize(ref), Image.open(loc).convert("RGB"), None
            for q in range(5, 101, 5):
                b = io.BytesIO(); src.save(b, "WEBP", quality=q)
                if best is None or abs(b.tell() - target) < abs(best[1] - target):
                    best = (q, b.tell(), b.getvalue())
            loc = os.path.join(J, "eqwebp", f"c_{s['id']}_s{k}_q{best[0]}.webp")
            os.makedirs(os.path.dirname(loc), exist_ok=True); open(loc, "wb").write(best[2])
        left, right = (("local", loc), ("ref", ref)) if rng.random() < 0.5 else (("ref", ref), ("local", loc))
        im = Image.new("RGB", (W * 2 + 16, W + 40), "white"); d = ImageDraw.Draw(im)
        for n, (_, f) in enumerate((left, right)):
            im.paste(Image.open(f).convert("RGB").resize((W, W)), (n * (W + 16), 40))
            d.text((n * (W + 16) + W // 2, 12), "AB"[n], fill="black")
        im.save(os.path.join(J, "pairs", f"{pid}.jpg"), quality=90)
        key[pid] = dict(sample=s["id"], local_seed_index=k, A=left[0], B=right[0])
        batches[i % 2].append(dict(id=pid, request=s["prompt"]))
    json.dump(key, open(os.path.join(J, "key.json"), "w"), indent=1)
    for n, b in enumerate(batches, 1):
        json.dump(b, open(os.path.join(J, f"batch{n}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for f in ("JUDGE.md", "codex.ps1"):
        shutil.copy(os.path.join(HERE, "..", "judge_r1", f), J)
    print(len(items), "pairs ->", J)
