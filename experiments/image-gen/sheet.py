"""Contact sheets: one per prompt id, rows = arms, cols = seeds.
  python -I sheet.py <out_dir> <arm> [<arm> ...]   (arm = name prefix between 'r1_' and '_P<n>')
Writes out/sheets/<Pn>.jpg.
"""
import glob, os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
comfy = os.path.join(HERE, "out", "comfy")
dest = os.path.join(HERE, "out", sys.argv[1]); os.makedirs(dest, exist_ok=True)
arms, seeds, T = sys.argv[2:], [11, 22], 384
for pid in [f"P{i}" for i in range(1, 9)]:
    sheet = Image.new("RGB", (T * len(seeds) + 150, T * len(arms)), "white")
    d = ImageDraw.Draw(sheet)
    for r, a in enumerate(arms):
        d.text((6, r * T + T // 2), a, fill="black")
        for c, s in enumerate(seeds):
            f = sorted(glob.glob(os.path.join(comfy, f"r1_{a}_{pid}_s{s}_*.png")))
            if f:
                sheet.paste(Image.open(f[-1]).convert("RGB").resize((T, T)), (150 + c * T, r * T))
    sheet.save(os.path.join(dest, f"{pid}.jpg"), quality=88)
print(dest)
