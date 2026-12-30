#!/usr/bin/env python3
"""Draws text with gfx (kova-out/release/draw) and in a page of Chromium's, and compares the px.

Usage: oracle/type.py [family] [seed] [style]    style: CSS for every line. SHOW=1 lists the worst lines.
A family that is a file is a font of the page. SCALE: px of the screen for each of the page. BLUR: only the text's
shadow, that wide. TEXT: words to choose from.
STROKE: only the outlines, that wide. SNAP: whole px, as layers have. WEIGHT, ITALIC, SIZES=9,40.
MATRIX=a,b,c,d: each line is turned or stretched so round its start, as by CSS's matrix().
"""
import base64, json, os, random, subprocess, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(PACKAGE))
WORK = os.environ.setdefault("ORACLE_DIR", "/var/tmp/gfxwork")
WORDS = "The quick brown fox jumps over a lazy dog while Queen Zoe & 12 wizards (of 34,567) box: “fjord” #90 @home, até você!".split()
W, H, ROW = 900, 1200, 60
SCALE = float(os.environ.get("SCALE", "1"))
BLUR = float(os.environ.get("BLUR", "0"))
STROKE = float(os.environ.get("STROKE", "0"))
PW, PH = int(W * SCALE), int(H * SCALE)
MATRIX = [float(v) for v in os.environ["MATRIX"].split(",")] if "MATRIX" in os.environ else None


def varies(path):
    from fontTools.ttLib import TTFont
    return "fvar" in TTFont(path)


# Where a line starts, so that it stays in the picture when it runs down, up or to the left.
def turned_place(x, y):
    a, b, c, d = MATRIX
    if abs(b) > abs(a):
        x, y = (y % W) + (ROW if c < 0 else 0), x
        return x, H - y if b < 0 else y
    return W - x if a < 0 else x, y + ROW if d < 0 else y


def lines(family, seed, count=20 if not MATRIX or abs(MATRIX[1]) <= abs(MATRIX[0]) else W // ROW, color=None, weight="400", italic="0", sizes=tuple(map(int, os.environ.get("SIZES", "9,40").split(",")))):
    r = random.Random(f"{family}{seed}")
    out = []
    for i in range(count):
        size = r.choice([r.randrange(*sizes), round(r.uniform(*sizes), 2)])
        text = " ".join(r.sample(os.environ["TEXT"].split(" ") if "TEXT" in os.environ else WORDS, 7))
        x, y = r.choice([10, int(r.uniform(5, 15) * 64) / 64]), i * ROW
        if MATRIX:
            # Blink puts what it transforms at whole px.
            x, y = turned_place(int(x), y)
        out.append(dict(x=x, y=y, size=size, text=text, weight=weight,
                        italic=italic, color=color or [r.choice([(0, 0, 0, 1), (255, 0, 0, 1), (20, 90, 200, 1), (120, 120, 120, 1), (17, 24, 39, .6)])][0]))
    return out


def ours(items, family, path, lcd=1, precise=False):
    script = [f"size {PW} {PH}", "color 255 255 255 1", f"rect 0 0 {PW} {PH}", f"precise {int(precise)}"]
    script += [f"dense {int(SCALE > 1)}", f"matrix {SCALE} 0 0 {SCALE} 0 0", f"textblur {BLUR / 2}", f"textstroke {STROKE}"]
    if "/" in family: script.append(f"face page {family}"); family = "page"
    for t in items:
        if os.environ.get("SNAP"): t = {**t, "x": int(t["x"] + .5)}
        script.append("color %s %s %s %s" % t["color"])
        x, y = t["x"], t["y"]
        if MATRIX:
            script += ["save", "matrix %s %s %s %s %s %s" % (*MATRIX, x, y)]
            x = y = 0
        script.append(f"text {x} {y} {t['size']} {t['weight']} {t['italic']} {lcd} {family.replace(' ', '_')} {t['text']}")
        if MATRIX: script.append("restore")
    script.append(f"out {path}")
    build = os.environ.get("MODE", "release")
    subprocess.run([f"{PACKAGE}/kova-out/{build}/draw", f"{REPO}/fonts"], input="\n".join(script) + "\n", text=True, check=True)
    return np.frombuffer(open(path, "rb").read(), np.uint8).reshape(PH, PW, 4)[:, :, :3].astype(int)


def theirs(items, family, path, style=""):
    face = ""
    if "/" in family:
        data = base64.b64encode(open(family, "rb").read()).decode()
        face, family = f"<style>@font-face{{font-family:page;font-weight:{'100 900' if varies(FAMILY) else '400'};src:url(data:font/ttf;base64,{data})}}</style>", "page"
    if MATRIX:
        style = "transform-origin:0 0;transform:matrix(%s,%s,%s,%s,0,0);" % tuple(MATRIX) + style
    html = f"<!doctype html><html lang=en-US>{face}<body style='margin:0;background:#fff'>" + "".join(
        "<div style='position:absolute;white-space:pre;left:%spx;top:%spx;font:%s %s %spx %s;%srgba(%s,%s,%s,%s);%s'>%s</div>" % (
            t["x"], t["y"], "italic" if t["italic"] == "1" else "normal", t["weight"], t["size"], family, f"color:transparent;text-shadow:0 0 {BLUR}px " if BLUR else f"-webkit-text-fill-color:transparent;-webkit-text-stroke:{STROKE}px " if STROKE else "color:", *t["color"], style, t["text"].replace("&", "&amp;")) for t in items)
    job = json.dumps({"html": html, "width": W, "height": H, "png": path, "scale": SCALE})
    subprocess.run([f"{REPO}/tools/oracle/oracle.sh"], input=job + "\n", text=True, capture_output=True, check=True)
    return np.array(Image.open(path).convert("RGB")).astype(int)


def main():
    global FAMILY
    family = FAMILY = sys.argv[1] if len(sys.argv) > 1 else "Arial"
    seed = sys.argv[2] if len(sys.argv) > 2 else "1"
    style = sys.argv[3] if len(sys.argv) > 3 else ""
    weight, italic = os.environ.get("WEIGHT", "400"), os.environ.get("ITALIC", "0")
    items = lines(family, seed, weight=weight, italic=italic)
    a = ours(items, family, f"{WORK}/type-ours.rgba", int(os.environ.get("LCD", "1")), "geometricPrecision" in style)
    b = theirs(items, family, f"{WORK}/type-theirs.png", style)
    Image.fromarray(a.astype(np.uint8)).save(f"{WORK}/type-ours.png")
    d = np.abs(a - b)
    ink = (b != 255).any(axis=2) | (a != 255).any(axis=2)
    print(f"{family[-22:]:22} mean {d.mean():.3f}  on ink {d[ink].mean() if ink.any() else 0:.2f}  largest {d.max()}  px off by more than 16: {(d.max(axis=2) > 16).sum()} of {ink.sum()}")
    if os.environ.get("SHOW"):
        for t in items:
            if MATRIX and abs(MATRIX[1]) > abs(MATRIX[0]):
                left = t["x"] - (ROW if MATRIX[2] < 0 else 0)
                band = d[:, int(left * SCALE):int((left + ROW) * SCALE)]
            else:
                top = t["y"] - (ROW if MATRIX and MATRIX[3] < 0 else 0)
                band = d[int(top * SCALE):int((top + ROW) * SCALE)]
            print(f"  size {t['size']} x {t['x']} color {t['color']}: max {band.max()} mean {band.mean():.3f}")


if __name__ == "__main__":
    main()
