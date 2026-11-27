"""python -I sheet.py <dest> <arm> [...]  -> out/<dest>/<Aid>.jpg; rows = arms, cols = seeds 11, 22.
An arm matches files named <round>_<arm>_<Aid>_s<seed>_*.png (any round prefix), newest wins."""
import glob, json, os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
C = os.path.join(HERE, "out", "comfy")
dest = os.path.join(HERE, "out", sys.argv[1]); os.makedirs(dest, exist_ok=True)
arms, TW, TH = sys.argv[2:], 320, 468
ids = [b["id"] for b in json.load(open(os.path.join(HERE, "prompts", "briefs.json"), encoding="utf-8"))]
for aid in ids:
    sheet = Image.new("RGB", (130 + TW * 2, TH * len(arms)), "white")
    d = ImageDraw.Draw(sheet)
    for r, a in enumerate(arms):
        d.text((4, r * TH + TH // 2), a, fill="black")
        for c, s in enumerate((11, 22)):
            f = sorted(glob.glob(os.path.join(C, f"*_{a}_{aid}_s{s}_*.png")), key=os.path.getmtime)
            if f:
                sheet.paste(Image.open(f[-1]).convert("RGB").resize((TW, TH)), (130 + c * TW, r * TH))
    sheet.save(os.path.join(dest, f"{aid}.jpg"), quality=86)
print(dest)
