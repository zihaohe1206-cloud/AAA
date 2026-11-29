"""Blind pairwise set for a Krea 2 round. Same layout and judge brief as experiments/image-gen (judge/JUDGE.md).
  python -I make_pairs.py r1     -> judge_r1/pairs/*.jpg, judge_r1/key.json (hidden), judge_r1/batch<N>.json
Arm images: "z:<arm>" = experiments/image-gen/out/comfy/r1_<arm>_<P>_s<seed>_*.png (Z-Image round 1),
otherwise experiments/krea2/out/comfy/k_<arm>_<P>_s<seed>_*.png. The latest file wins when an arm was re-run.
"""
import glob, json, os, random, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
IG = os.path.join(HERE, "..", "image-gen")
P = {p["id"]: p for p in json.load(open(os.path.join(IG, "prompts", "set1.json"), encoding="utf-8"))}
ROUNDS = {
    "r1": [("K1", "z:claude_fp4", "k8_claude"), ("K2", "k8_claude", "k4_claude"), ("K3", "k8_short", "k8_claude")],
    # round 2: each tuning arm against the round-1 winner (fp8_scaled, 8 steps, 1024^2, expanded caption)
    "r2": [("K4", "k8_s12", "k8_claude"), ("K5", "k8_1536", "k8_claude"), ("K6", "raw_tl07", "k8_claude")],
}
rnd = sys.argv[1]
COMP = ROUNDS[rnd]


def img(arm, pid, s):
    if arm.startswith("z:"):
        pat = os.path.join(IG, "out", "comfy", f"r1_{arm[2:]}_{pid}_s{s}_*.png")
    else:
        pat = os.path.join(HERE, "out", "comfy", f"k_{arm}_{pid}_s{s}_*.png")
    files = sorted(glob.glob(pat))
    if not files:
        raise SystemExit(f"missing {pat}")
    return files[-1]


J = os.path.join(HERE, f"judge_{rnd}")
os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
rng = random.Random(f"krea2-{rnd}")
items = [(c, x, y, pid, s) for c, x, y in COMP for pid in P for s in (11, 22)]
rng.shuffle(items)
nb = max(1, len(items) // 12)
key, batches, S = {}, [[] for _ in range(nb)], 768
for i, (c, x, y, pid, s) in enumerate(items):
    pid_ = f"X{i + 1:02d}"
    left, right = (x, y) if rng.random() < 0.5 else (y, x)
    im = Image.new("RGB", (S * 2 + 16, S + 40), "white")
    d = ImageDraw.Draw(im)
    for k, arm in enumerate((left, right)):
        im.paste(Image.open(img(arm, pid, s)).convert("RGB").resize((S, S)), (k * (S + 16), 40))
        d.text((k * (S + 16) + S // 2, 12), "AB"[k], fill="black")
    im.save(os.path.join(J, "pairs", f"{pid_}.jpg"), quality=90)
    key[pid_] = dict(comp=c, A=left, B=right, prompt=pid, seed=s)
    batches[i % nb].append(dict(id=pid_, request=P[pid]["short"]))
json.dump(key, open(os.path.join(J, "key.json"), "w"), indent=1)
for n, b in enumerate(batches, 1):
    json.dump(b, open(os.path.join(J, f"batch{n}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(items), "pairs in", nb, "batches")
