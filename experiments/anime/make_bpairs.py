"""Round B blind pairs: each arm vs the ra2 anima_aes baseline, same brief and seed. Images are shown at equal size
(hires arms are downscaled). Writes judge_b/pairs, key.json, batch<1-4>.json.  python -I make_bpairs.py <arm> [...]"""
import glob, json, os, random, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
C = os.path.join(HERE, "out", "comfy")
J = os.path.join(HERE, "judge_b"); os.makedirs(os.path.join(J, "pairs"), exist_ok=True)
B = {b["id"]: b for b in json.load(open(os.path.join(HERE, "prompts", "briefs.json"), encoding="utf-8"))}
arms = sys.argv[1:]
items = [(a, aid, s) for a in arms for aid in B for s in (11, 22)]
rng = random.Random(77); rng.shuffle(items)
key, batches, W, H = {}, [[] for _ in range(4)], 560, 818


def pick(prefix):
    return sorted(glob.glob(os.path.join(C, prefix + "_*.png")), key=os.path.getmtime)[-1]


for n, (a, aid, s) in enumerate(items, 1):
    pid = f"B{n:03d}"
    pair = [("base", pick(f"ra2_anima_aes_{aid}_s{s}")), (a, pick(f"rb_{a}_{aid}_s{s}"))]
    rng.shuffle(pair)
    im = Image.new("RGB", (W * 2 + 16, H + 30), "white"); d = ImageDraw.Draw(im)
    for k, (_, f) in enumerate(pair):
        im.paste(Image.open(f).convert("RGB").resize((W, H), Image.LANCZOS), (k * (W + 16), 30))
        d.text((k * (W + 16) + W // 2, 8), "AB"[k], fill="black")
    im.save(os.path.join(J, "pairs", f"{pid}.jpg"), quality=90)
    key[pid] = dict(comp=a, A=pair[0][0], B=pair[1][0], brief=aid, seed=s)
    batches[(n - 1) % 4].append(dict(id=pid, request=B[aid]["nl"]))
json.dump(key, open(os.path.join(J, "key.json"), "w"), indent=1)
for i, b in enumerate(batches, 1):
    json.dump(b, open(os.path.join(J, f"batch{i}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(items))
