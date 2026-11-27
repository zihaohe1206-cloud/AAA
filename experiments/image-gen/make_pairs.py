"""Blind pairwise judging set for round 1.
Writes judge/pairs/<id>.jpg (A left, B right), judge/key.json (hidden from judges) and judge/batch<N>.json
(id + the user's short request only). Pair ids are shuffled across comparisons.
"""
import glob, json, os, random
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
comfy = os.path.join(HERE, "out", "comfy")
J = os.path.join(HERE, "judge"); os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
P = {p["id"]: p for p in json.load(open(os.path.join(HERE, "prompts", "set1.json"), encoding="utf-8"))}
COMP = [("C1", "short_fp4", "short_bf16"), ("C2", "short_fp4", "short_fp4_sde"), ("C3", "short_fp4", "local_fp4"),
        ("C4", "short_fp4", "claude_fp4"), ("C5", "local_fp4", "claude_fp4"), ("C6", "claude_fp4", "klein_claude")]
rng = random.Random(20261127)
items = [(c, x, y, pid, s) for c, x, y in COMP for pid in P for s in (11, 22)]
rng.shuffle(items)
key, batches, S = {}, [[], [], [], []], 768
for i, (c, x, y, pid, s) in enumerate(items):
    pid_ = f"X{i + 1:02d}"
    left, right = (x, y) if rng.random() < 0.5 else (y, x)
    im = Image.new("RGB", (S * 2 + 16, S + 40), "white")
    d = ImageDraw.Draw(im)
    for k, arm in enumerate((left, right)):
        f = sorted(glob.glob(os.path.join(comfy, f"r1_{arm}_{pid}_s{s}_*.png")))[-1]
        im.paste(Image.open(f).convert("RGB").resize((S, S)), (k * (S + 16), 40))
        d.text((k * (S + 16) + S // 2, 12), "AB"[k], fill="black")
    im.save(os.path.join(J, "pairs", f"{pid_}.jpg"), quality=90)
    key[pid_] = dict(comp=c, A=left, B=right, prompt=pid, seed=s)
    batches[i % 4].append(dict(id=pid_, request=P[pid]["short"]))
json.dump(key, open(os.path.join(J, "key.json"), "w"), indent=1)
for n, b in enumerate(batches, 1):
    json.dump(b, open(os.path.join(J, f"batch{n}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(items), "pairs")
