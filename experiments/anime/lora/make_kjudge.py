"""Blind consistency set: reference sheet (dataset 01 + 03) left, candidate right. Writes judge/pairs/K<nn>.jpg,
judge/key.json (hidden), judge/batch<1-4>.json.  python -I make_kjudge.py <round> <arm> [...]"""
import glob, json, os, random, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
C = os.path.join(HERE, "..", "out", "comfy")
J = os.path.join(HERE, "judge"); os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
rnd, arms = sys.argv[1], sys.argv[2:]
H = 900
ref = Image.new("RGB", (0, 0))
r1 = Image.open(os.path.join(HERE, "dataset", "kiri", "01.png")).convert("RGB")
r3 = Image.open(os.path.join(HERE, "dataset", "kiri", "03.png")).convert("RGB")
r1 = r1.resize((int(r1.width * H / 2 / r1.height), H // 2)); r3 = r3.resize((int(r3.width * H / 2 / r3.height), H // 2))
refw = max(r1.width, r3.width)
items = [(a, t, s) for a in arms for t in range(1, 9) for s in (7, 8)]
rng = random.Random(9); rng.shuffle(items)
key, batches = {}, [[] for _ in range(4)]
for n, (a, t, s) in enumerate(items, 1):
    kid = f"K{n:02d}"
    f = sorted(glob.glob(os.path.join(C, f"{rnd}_{a}_T{t}_s{s}_*.png")), key=os.path.getmtime)[-1]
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
print(len(items))
