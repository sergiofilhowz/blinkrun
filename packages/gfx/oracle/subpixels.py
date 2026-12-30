"""Single letters with coloured subpixels, black on white, each at four parts of a px: gfx beside Chromium.

subpixels.py "Liberation Serif" 13,14,16 [weight] [italic: 0 or 1]
"""
import html
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(os.path.dirname(PACKAGE))
WORK = os.environ.setdefault("ORACLE_DIR", "/var/tmp/gfxwork")
LETTERS = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,;:!?&@#%()-+/"'
ROW = 40
TOPS = "[...document.querySelectorAll('b')].map(b => { const r = document.createRange(); r.selectNodeContents(b); return r.getBoundingClientRect().top })"


def main():
    family = sys.argv[1]
    sizes = [float(s) if "." in s else int(s) for s in sys.argv[2].split(",")]
    weight, italic = (int(v) for v in (sys.argv[3:5] + ["400", "0"][len(sys.argv[3:5]):]))
    all_of = [(s, c, part) for s in sizes for c in LETTERS for part in (0, 0.25, 0.5, 0.75)]
    cell = max(24, int(max(sizes) * 1.5) // 2 * 2)
    width, height = ROW * cell, -(-len(all_of) // ROW) * cell
    page = "<!DOCTYPE html><style>body{margin:0;background:#fff}b{position:absolute;white-space:pre;color:#000;font:%s %d 1px/%dpx '%s'}</style>" % ("italic" if italic else "normal", weight, cell, family)
    for i, (size, letter, part) in enumerate(all_of):
        page += f"<b style='left:{i % ROW * cell + 4 + part}px;top:{i // ROW * cell}px;font-size:{size}px'>{html.escape(letter)}</b>"
    picture = f"{WORK}/subpixels.png"
    if os.path.exists(picture):
        os.remove(picture)
    job = {"html": page, "width": width, "height": height, "png": picture, "eval": TOPS}
    answer = json.loads(subprocess.run([f"{REPO}/tools/oracle/oracle.sh"], input=json.dumps(job) + "\n", text=True, capture_output=True, check=True).stdout.splitlines()[-1])
    tops = answer.get("value") or answer.get("eval") or answer.get("result")
    ours = [f"size {width} {height}", "color 255 255 255 1", f"rect 0 0 {width} {height}", "color 0 0 0 1"]
    for i, (size, letter, part) in enumerate(all_of):
        ours.append(f"text {i % ROW * cell + 4 + part} {tops[i]} {size} {weight} {italic} 1 {family.replace(' ', '_')} {letter}")
    ours.append(f"out {WORK}/subpixels.rgba")
    subprocess.run([f"{PACKAGE}/kova-out/release/draw", f"{REPO}/fonts"], input="\n".join(ours) + "\n", text=True, check=True)
    mine = np.fromfile(f"{WORK}/subpixels.rgba", np.uint8).reshape(height, width, 4)[..., :3].astype(int)
    theirs = np.asarray(Image.open(picture).convert("RGB")).astype(int)
    d = abs(mine - theirs).max(2)
    print(f"{family} {weight}{' italic' if italic else ''}: {len(all_of)} letters, unlike px: {int((d > 0).sum())}, largest {int(d.max())}")
    for i, (size, letter, part) in enumerate(all_of):
        x, y = i % ROW * cell, i // ROW * cell
        found = np.argwhere(d[y:y + cell, x:x + cell] > 0)
        if len(found):
            b, a = found[0]
            print(f"  {letter} {size}px at {part}: {len(found)}, first at {a - 4},{b} ours {mine[y + b, x + a].tolist()} theirs {theirs[y + b, x + a].tolist()}")


if __name__ == "__main__":
    main()
