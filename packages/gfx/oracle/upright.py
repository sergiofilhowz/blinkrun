#!/usr/bin/env python3
"""Letters that stand upright in vertical lines, ours beside Chromium's: how far each leads, and px.

Usage: oracle/upright.py [seed] [texts]    Needs numpy and Pillow. FONTS="@/a/file.otf,serif" takes other families."""
import json, os, random, subprocess, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
os.environ.setdefault('ORACLE_DIR', '/var/tmp/gfxwork')
FAMILIES = (os.environ.get('FONTS') or 'Arial,serif,monospace,IPAGothic,IPAPGothic,WenQuanYi Zen Hei,sans-serif').split(',')
WORDS = (os.environ.get('WORDS') or '漢字 「水」 ーっ。 、ゃ Hg Öq 12 A 😀 한글 あア (x) …— é ẍ̣ 々〆 👍🏽').split(' ')
seed, count = int(sys.argv[1]) if len(sys.argv) > 1 else 1, int(sys.argv[2]) if len(sys.argv) > 2 else 160
sys.argv = sys.argv[:1]
sys.path.insert(0, HERE)
import text
ROOT, OUT = text.ROOT, os.environ['ORACLE_DIR']
r = random.Random(seed)
W, STEP, HIGH = 1280, 64, 320
H = (count * STEP + W - 1) // W * HIGH
html, cases = "", []
for i in range(count):
    family, size = r.choice(FAMILIES), r.choice([12, 14, 16, 20, 24, 28, 13.5, 17.3, 32])
    word = ''.join(r.choice(WORDS) for _ in range(r.choice([1, 2, 3])))
    x, y = i * STEP % W + r.choice([8, 8, 8.3, 8.5]), i * STEP // W * HIGH + r.choice([4, 4, 4.25, 4.5, 4.7])
    cases.append((family, size, word))
    name = family if family in ('serif', 'sans-serif', 'monospace') else f"'{family}'"
    html += f'<div style="position:absolute;left:{x}px;top:{y}px;writing-mode:vertical-rl;text-orientation:upright;white-space:pre;font:{size}px {name}">{word}</div>'
page = "<!doctype html><html lang=en-US><meta charset=utf-8><style>" + text.faces([(f,) for f in FAMILIES]) + "</style><body style='margin:0;background:#fff'>" + html
read = """(async () => { for (const f of document.fonts) await f.load(); return [...document.querySelectorAll('div')].map((d) => { const t = d.firstChild, out = [];
  for (let i = 0; i < t.length; i++) { const g = document.createRange(); g.setStart(t, i); g.setEnd(t, i + 1); const b = g.getBoundingClientRect(); out.push([b.left, b.top, b.right, b.bottom]) } return out }) })()"""
answer = text.oracle([dict(html=page, width=W, height=H, png=OUT + '/upright.png', eval=read)])[0]
theirs = np.asarray(Image.open(OUT + '/upright.png').convert('RGB')).astype(int)
lines = [f"{f}|400|0|{s}|en-US|upright|{w}" for f, s, w in cases]
measured = subprocess.run([PACKAGE + '/kova-out/release/measure', ROOT + '/fonts'], input='\n'.join(lines) + '\n', text=True, capture_output=True, check=True).stdout.splitlines()
files = [f for f in FAMILIES if f.startswith('@')]
commands = [f"face page{i} {f[1:]}" for i, f in enumerate(files)] + [f"size {W} {H}", "tiles 254", "color 255 255 255 1", f"rect 0 0 {W} {H}", "color 0 0 0 1"]
off = 0
for (family, size, word), boxes, line in zip(cases, answer['eval'], measured):
    total, ascent = [float(v) for v in line.split(' ')[:2]]
    seen = max(b[3] for b in boxes) - boxes[0][1]
    if abs(total - seen) > 1 / 32:
        off += 1
        if off <= 10: print('length', family, size, word, 'ours', total, 'theirs', seen, line[line.index('['):][:150])
    # Blink paints text from the block's top in whole px.
    commands.append(f"upright {boxes[0][2] - ascent} {np.floor(boxes[0][1] + .5)} {size} 400 0 1 {f'page{files.index(family)}' if family in files else family.replace(' ', '_')} {word}")
print(off, 'of', count, 'lengths differ')
subprocess.run([PACKAGE + '/kova-out/release/draw', ROOT + '/fonts'], input='\n'.join(commands + [f"out {OUT}/upright.rgba"]) + '\n', text=True, check=True)
ours = np.fromfile(OUT + '/upright.rgba', np.uint8)[-W * H * 4:].reshape(H, W, 4)[..., :3].astype(int)
d = abs(ours - theirs).max(2)
bad = []
for i, c in enumerate(cases):
    x, y = i * STEP % W, i * STEP // W * HIGH
    cell = d[y:y + HIGH, x:x + STEP]
    bad.append((int((cell > 8).sum()), int((cell > 0).sum()), int(cell.max()), i, c))
print('mean', round(float(abs(ours - theirs).mean()), 5), 'px off', int((d > 0).sum()), 'over 8', int((d > 8).sum()), 'texts', sum(b[0] > 0 for b in bad), 'of', count)
for b in sorted(bad, reverse=True)[:int(os.environ.get('SHOW') or 8)]:
    if b[1]: print(' ', b)
