#!/usr/bin/env python3
"""Draws random pictures with gfx (kova-out/release/draw) and on a canvas of Chromium's, and compares the px.

Usage: oracle/canvas.py [kind] [seed] [count]    kinds: see KINDS. ORACLE_DIR (default /var/tmp/gfxwork) holds the files.
"""
import base64, json, math, os, random, struct, subprocess, sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(PACKAGE))
WORK = os.environ.setdefault("ORACLE_DIR", "/var/tmp/gfxwork")
SIZE = 100


class Scene:
    """A picture as commands of `draw` and as JavaScript, side by side."""

    def __init__(self, r):
        self.r, self.us, self.js = r, [f"size {SIZE} {SIZE}", "color 255 255 255 1", f"rect 0 0 {SIZE} {SIZE}"], [
            f"x.fillStyle='white';x.fillRect(0,0,{SIZE},{SIZE});"]

    def both(self, us, js):
        self.us.append(us)
        self.js.append(js)

    def f(self, a=0, b=SIZE):
        return round(self.r.uniform(a, b), 3)

    def color(self, opaque=False):
        c = [self.r.randrange(256) for _ in range(3)]
        a = 1 if opaque or self.r.random() < .5 else round(self.r.random(), 2)
        self.both("color %d %d %d %s" % (*c, a), "x.fillStyle=x.strokeStyle='rgba(%d,%d,%d,%s)';" % (*c, a))

    def begin(self):
        self.both("begin", "x.beginPath();")

    def seg(self, us, js, *n):
        n = " ".join(map(str, n)), ",".join(map(str, n))
        self.both(f"{us} {n[0]}", f"x.{js}({n[1]});")

    def rule(self):
        return self.r.choice(["nonzero", "evenodd"])


def rects(s):
    for _ in range(3):
        s.color()
        a = s.f(), s.f(), s.f(0, 60), s.f(0, 60)
        s.seg("rect", "fillRect", *a)


def polygons(s):
    s.color()
    s.begin()
    s.seg("M", "moveTo", s.f(-20, 120), s.f(-20, 120))
    for _ in range(s.r.randrange(2, 7)):
        s.seg("L", "lineTo", s.f(-20, 120), s.f(-20, 120))
    rule = s.rule()
    s.both(f"fill {rule}", f"x.fill('{rule}');")


# Small rectangles drawn as paths of lines, partly over the sides of the picture.
def boxes(s):
    s.color()
    s.begin()
    x, y = s.r.uniform(-10, 100), s.r.uniform(-10, 100)
    r, b = x + s.r.uniform(.2, 40), y + s.r.uniform(.2, 40)
    corners = [(x, y), (r, y), (r, b), (x, b)]
    if s.r.random() < .5:
        corners.reverse()
    k = s.r.randrange(4)
    for i, (u, v) in enumerate(corners[k:] + corners[:k]):
        s.seg("LM"[i == 0], ("lineTo", "moveTo")[i == 0], round(u, 3), round(v, 3))
    s.both("fill nonzero", "x.fill();")


def curves(s):
    s.color()
    s.begin()
    s.seg("M", "moveTo", s.f(), s.f())
    for _ in range(s.r.randrange(1, 4)):
        if s.r.random() < .5:
            s.seg("Q", "quadraticCurveTo", *[s.f() for _ in range(4)])
        else:
            s.seg("C", "bezierCurveTo", *[s.f() for _ in range(6)])
    rule = s.rule()
    s.both(f"fill {rule}", f"x.fill('{rule}');")


def circles(s):
    s.color()
    s.begin()
    cx, cy, rx, ry = s.f(20, 80), s.f(20, 80), s.f(1, 40), s.f(1, 40)
    if s.r.random() < .5:
        rx = ry = round(rx)
        cx, cy = round(cx), round(cy)
    s.both(f"A {cx} {cy} {rx} {ry} 0 0 {2*math.pi}", f"x.ellipse({cx},{cy},{rx},{ry},0,0,2*Math.PI);")
    s.both("Z", "x.closePath();")
    s.both("fill nonzero", "x.fill();")


def arcs(s):
    """Parts of ellipses, filled or stroked."""
    s.color()
    s.begin()
    for _ in range(s.r.randrange(1, 3)):
        cx, cy, rx, ry = s.f(20, 80), s.f(20, 80), s.f(1, 40), s.f(1, 40)
        turn = s.r.choice([0, 0, s.f(-3, 3)])
        start = s.r.choice([0, round(math.pi / 2, 9), s.f(0, 6.2)])
        sweep = s.r.choice([math.pi, math.pi / 2, s.f(0.05, 6.2), s.f(0.05, 6.2)])
        back = s.r.random() < .4
        end = start - sweep if back else start + sweep
        s.both(f"A {cx} {cy} {rx} {ry} {turn} {start} {end - start}", f"x.ellipse({cx},{cy},{rx},{ry},{turn},{start},{end},{str(back).lower()});")
    if s.r.random() < .5:
        s.both("fill nonzero", "x.fill();")
    else:
        w = s.f(.5, 14)
        s.both(f"stroke {w} butt miter 10 0", f"x.lineWidth={w};x.stroke();")


def rounds(s):
    s.color()
    s.begin()
    a = [s.r.randrange(0, 50), s.r.randrange(0, 50), s.r.randrange(10, 60), s.r.randrange(10, 60)]
    if s.r.random() < .3:
        a = [v + s.f(0, 1) for v in a]
    radii = [s.r.randrange(0, 20) for _ in range(4)]
    s.both("RR %s %s %s %s " % tuple(a) + " ".join(f"{v} {v}" for v in radii), f"x.roundRect({a[0]},{a[1]},{a[2]},{a[3]},{radii});")
    s.both("fill nonzero", "x.fill();")


def turned(s):
    m = [s.f(-1.5, 1.5) for _ in range(4)] + [s.f(20, 80), s.f(20, 80)]
    s.seg("matrix", "transform", *m)
    s.r.choice([rects, polygons, curves, circles, rounds])(s)


def gradient(s, premultiplied=False):
    kind = s.r.choice(["linear", "radial", "conic"])
    if kind == "linear":
        a = [s.f(-20, 120) for _ in range(4)]
        if s.r.random() < .4:
            a[2] = a[0]
        make = "x.createLinearGradient(%s)" % ",".join(map(str, a))
    elif kind == "radial":
        x, y, k = s.f(20, 80), s.f(20, 80), s.r.random()
        a = [x, y, 0, x, y, s.f(5, 70)]
        if k < .5:
            a = [x, y, s.f(0, 20), s.f(20, 80), s.f(20, 80), s.f(5, 70)]
        make = "x.createRadialGradient(%s)" % ",".join(map(str, a))
    else:
        a = [s.f(-3, 3), s.f(20, 80), s.f(20, 80)]
        make = "x.createConicGradient(%s)" % ",".join(map(str, a))
    at = sorted(round(s.r.random(), 3) for _ in range(s.r.randrange(2, 6)))
    if s.r.random() < .5:
        at[0], at[-1] = 0, 1
    us, js = f"gradient {kind} {' '.join(map(str, a))} pad plain", f"g={make};"
    for v in at:
        c = [s.r.randrange(256) for _ in range(3)] + [1 if s.r.random() < .7 else round(s.r.random(), 2)]
        us += " %s %d %d %d %s" % (v, *c)
        js += "g.addColorStop(%s,'rgba(%d,%d,%d,%s)');" % (v, *c)
    s.both(us, js + "x.fillStyle=g;")


def gradients(s):
    gradient(s)
    s.seg("rect", "fillRect", 0, 0, SIZE, SIZE)


def clips(s):
    for _ in range(s.r.randrange(1, 3)):
        s.begin()
        if s.r.random() < .5:
            a = [s.f(0, 40), s.f(0, 40), s.f(20, 60), s.f(20, 60)]
            s.seg("R", "rect", *a)
        else:
            c = s.f(20, 80), s.f(20, 80), s.f(10, 50)
            s.both(f"A {c[0]} {c[1]} {c[2]} {c[2]} 0 0 {2*math.pi}", f"x.arc({c[0]},{c[1]},{c[2]},0,2*Math.PI);")
        s.both("clip nonzero", "x.clip();")
    s.r.choice([rects, polygons, curves, circles, gradients])(s)


BLENDS = "source-atop destination-over destination-out lighter xor multiply screen overlay darken lighten color-dodge color-burn hard-light soft-light difference exclusion hue saturation color luminosity".split()


def blends(s):
    gradient(s)
    s.seg("rect", "fillRect", 0, 0, SIZE, SIZE)
    b = s.r.choice(BLENDS)
    s.both(f"blend {b}", f"x.globalCompositeOperation='{b}';")
    if s.r.random() < .5:
        gradient(s)
    else:
        s.color()
    s.seg("rect", "fillRect", 10, 10, 70, 70)


def stroke(s, width=None, dashes=False):
    width = width or s.f(1.2, 25)
    cap, join = s.r.choice(["butt", "round", "square"]), s.r.choice(["miter", "round", "bevel"])
    miter = s.r.choice([10, 4, 1.5])
    dash = [s.f(0.5, 25) for _ in range(s.r.randrange(1, 5))] if dashes else []
    offset = s.f(-20, 20) if dashes else 0
    js = f"x.lineWidth={width};x.lineCap='{cap}';x.lineJoin='{join}';x.miterLimit={miter};x.setLineDash({dash});x.lineDashOffset={offset};"
    return f"{width} {cap} {join} {miter} {offset} " + " ".join(map(str, dash)), js


def outline(s, kinds="polyline curve circle round"):
    """A path to stroke."""
    kind = s.r.choice(kinds.split())
    s.begin()
    if kind == "circle":
        a = s.f(20, 80), s.f(20, 80), s.f(5, 40), s.f(5, 40)
        s.both(f"A {a[0]} {a[1]} {a[2]} {a[3]} 0 0 {2*math.pi}", f"x.ellipse({a[0]},{a[1]},{a[2]},{a[3]},0,0,2*Math.PI);")
    elif kind == "round":
        a = [s.f(0, 40), s.f(0, 40), s.f(20, 55), s.f(20, 55)]
        k = s.f(2, 10)
        s.both("RR %s %s %s %s " % tuple(a) + f"{k} {k} " * 4, f"x.roundRect({a[0]},{a[1]},{a[2]},{a[3]},{k});")
        return
    else:
        s.seg("M", "moveTo", s.f(), s.f())
        for _ in range(s.r.randrange(1, 5)):
            if kind == "polyline":
                s.seg("L", "lineTo", s.f(), s.f())
            elif s.r.random() < .5:
                s.seg("Q", "quadraticCurveTo", *[s.f() for _ in range(4)])
            else:
                s.seg("C", "bezierCurveTo", *[s.f() for _ in range(6)])
    if s.r.random() < .4:
        s.both("Z", "x.closePath();")


def strokes(s, width=None, dashes=False, kinds="polyline curve circle round"):
    s.color()
    if s.r.random() < .2:
        m = [s.f(-1.5, 1.5) for _ in range(4)] + [s.f(20, 80), s.f(20, 80)]
        s.seg("matrix", "transform", *m)
    outline(s, kinds)
    us, js = stroke(s, width, dashes)
    s.both(f"stroke {us}", js + "x.stroke();")


def lines(s):
    strokes(s, kinds="polyline")


def hairs(s):
    strokes(s, s.r.choice([1, s.f(.1, 1)]))


def dashes(s):
    strokes(s, s.r.choice([1, 2, s.f(.5, 12)]), True)


def frames(s):
    s.color()
    a = [s.f(2, 40), s.f(2, 40), s.f(5, 60), s.f(5, 60)]
    if s.r.random() < .5:
        a = [int(v) + .5 for v in a]
    w = s.r.choice([1, 2, 3, s.f(.1, 12)])
    s.both("strokerect %s %s %s %s " % tuple(a) + f"{w} butt miter 10 0", f"x.lineWidth={w};x.strokeRect({a[0]},{a[1]},{a[2]},{a[3]});")


def picture(s, element, veil=False):
    """A picture of its own size, from a file for us and from a canvas or an <img> for Chromium."""
    from PIL import Image
    w, h = s.r.randrange(4, 90), s.r.randrange(4, 90)
    im = Image.new("RGBA", (w, h))
    px, k = im.load(), [s.r.uniform(.02, .5) for _ in range(6)]
    noise, clear = s.r.random() < .3, s.r.random() < .4
    for y in range(h):
        for i in range(w):
            v = [int(127 + 127 * math.sin(k[c] * i + k[c + 3] * y + c)) for c in range(3)]
            if noise:
                v = [s.r.randrange(256) for _ in range(3)]
            px[i, y] = (*v, (0 if (i // 5 + y // 5) % 3 == 0 else 255) if clear else 255)
            if veil:
                px[i, y] = (*v, int(60 + 60 * math.sin(k[0] * y + k[4] * i)))
    path = f"{WORK}/picture-{hash(im.tobytes()) & 0xffffffff}.png"
    im.save(path)
    s.us.append(f"image {path}")
    url = "data:image/png;base64," + base64.b64encode(open(path, "rb").read()).decode()
    s.js.append(f"let c=await load('{url}',{str(element).lower()});")
    return w, h


def draw_picture(s, element, quality, veil=False):
    w, h = picture(s, element, veil)
    if s.r.random() < .3:
        s.seg("matrix", "transform", *[s.f(-1.5, 1.5) for _ in range(4)], s.f(20, 80), s.f(20, 80))
    else:
        s.us.append("smooth 0")  # Blink smooths the edges of turned pictures only
    a = [0, 0, w, h]
    if s.r.random() < .4:
        a = [s.f(0, w / 2), s.f(0, h / 2), s.f(1, w / 2), s.f(1, h / 2)]
        if s.r.random() < .5:
            a = [int(v) for v in a[:2]] + [int(v) + 1 for v in a[2:]]
    b = [s.f(0, 40), s.f(0, 40), s.f(3, 60), s.f(3, 60)]
    if s.r.random() < .5:
        b = [int(v) for v in b]
    if s.r.random() < .2:
        b[2:] = a[2:]
    js = "x.imageSmoothingEnabled=%s;" % ("false" if quality == "nearest" else "true")
    if quality != "nearest":
        js += f"x.imageSmoothingQuality='{quality}';"
    s.both("drawimage %s %s %s %s " % tuple(a) + "%s %s %s %s " % tuple(b) + f"{os.environ.get('QUALITY') or quality} 0 {int(not element)}",
           js + "x.drawImage(c,%s);" % ",".join(map(str, a + b)))


def mix(s):
    """Pictures and patterns that are blended in some other way than laid over."""
    b = s.r.choice(BLENDS + ["copy"] * 8)
    if b != "copy":  # a canvas drops all it holds for that one
        c = [s.r.randrange(256) for _ in range(3)] + [s.r.choice([1, 1, .6])]
        s.both("color %d %d %d %s" % tuple(c), "x.fillStyle='rgba(%d,%d,%d,%s)';" % tuple(c))
        s.seg("rect", "fillRect", 0, 0, SIZE, SIZE)
    else:
        s.us.append(f"size {SIZE} {SIZE}")
    s.both(f"color 0 0 0 1\nblend {b}", f"x.globalCompositeOperation='{b}';")
    if s.r.random() < .4:
        pattern(s, s.r.random() < .5)
    else:
        draw_picture(s, False, s.r.choice(["nearest", "low", "low"]), s.r.random() < .5)


def veil(s):
    """Pictures and patterns that let a dark or a coloured ground through, on which each rounding shows."""
    c = [s.r.randrange(256) for _ in range(3)] if s.r.random() < .7 else [20] * 3
    s.both("color %d %d %d 1" % tuple(c), "x.fillStyle='rgb(%d,%d,%d)';" % tuple(c))
    s.seg("rect", "fillRect", 0, 0, SIZE, SIZE)
    a = s.r.choice([1, 1, .5, .3, .77])
    s.both(f"color 0 0 0 {a}", f"x.globalAlpha={a};")
    if s.r.random() < .6:
        pattern(s, True)
    else:
        element = s.r.random() < .5
        draw_picture(s, element, s.r.choice(["nearest", "low", "high"] if not element else ["nearest", "medium", "high"]), True)


def pattern(s, veil=False):
    w, h = picture(s, False, veil)
    if s.r.random() < .3:
        s.seg("matrix", "transform", *[s.f(-1.5, 1.5) for _ in range(4)], s.f(20, 80), s.f(20, 80))
    m = [1, 0, 0, 1, 0, 0] if s.r.random() < .3 else [s.f(.3, 2), 0, 0, s.f(.3, 2), s.f(), s.f()]
    if s.r.random() < .3:
        m[1:3] = s.f(-1, 1), s.f(-1, 1)
    across, down = s.r.random() < .8, s.r.random() < .8
    name = {(1, 1): "repeat", (1, 0): "repeat-x", (0, 1): "repeat-y", (0, 0): "no-repeat"}[across, down]
    quality = s.r.choice(["nearest", "low"])
    s.both(f"pattern {int(across)} {int(down)} {quality} " + " ".join(map(str, m)),
           f"g=x.createPattern(c,'{name}');g.setTransform(new DOMMatrix({m}));x.imageSmoothingEnabled={'false' if quality == 'nearest' else 'true'};x.fillStyle=g;")
    s.seg("rect", "fillRect", 5, 5, 90, 90)


def shadow(s, shape):
    """Only the shadow shows: the shape lies outside of the canvas."""
    sigma = s.r.choice([.4, .5, 1, 1.5, 1.9, 2, 3, 4, 6, 10, 16, 30, s.f(.3, 12)])
    s.both(f"soft {sigma}", f"x.shadowBlur={2 * sigma};x.shadowOffsetX=1000;x.translate(-1000,0);")
    c = [s.r.randrange(256) for _ in range(3)] + [s.r.choice([1, 1, .5, .2])]
    s.both("color %d %d %d %s" % tuple(c), "x.fillStyle='black';x.shadowColor='rgba(%d,%d,%d,%s)';" % tuple(c))
    s.begin()
    rule = "nonzero"
    whole = s.r.random() < .5
    if shape == "path":
        outline(s)
    else:
        a = [s.f(-10, 60), s.f(-10, 60), s.f(5, 100), s.f(5, 100)]
        if whole:
            a = [round(v) for v in a]
        if shape == "round":
            radii = [s.r.randrange(0, 20) for _ in range(4)]
            s.both("RR %s %s %s %s " % tuple(a) + " ".join(f"{v} {v}" for v in radii), f"x.roundRect({a[0]},{a[1]},{a[2]},{a[3]},{radii});")
        else:
            s.both("R %s %s %s %s" % tuple(a), "x.rect(%s,%s,%s,%s);" % tuple(a))
            if shape == "nested":
                b = [a[0] + 5, a[1] + 7, max(a[2] - 12, 1), max(a[3] - 11, 1)]
                s.both("R %s %s %s %s" % tuple(b), "x.rect(%s,%s,%s,%s);" % tuple(b))
                rule = "evenodd"
    s.both(f"softfill {rule}", f"x.fill('{rule}');")


KINDS = {"rects": rects, "polygons": polygons, "boxes": boxes, "curves": curves, "circles": circles, "arcs": arcs, "rounds": rounds, "turned": turned,
         "gradients": gradients, "clips": clips, "blends": blends,
         "lines": lines, "strokes": strokes, "hairs": hairs, "dashes": dashes, "frames": frames,
         "nearest": lambda s: draw_picture(s, False, "nearest"), "low": lambda s: draw_picture(s, False, "low"),
         "medium": lambda s: draw_picture(s, False, "medium"), "high": lambda s: draw_picture(s, False, "high"),
         "img": lambda s: draw_picture(s, True, "medium"), "imghigh": lambda s: draw_picture(s, True, "high"),
         "patterns": pattern, "veils": veil, "mixes": mix,
         "softrects": lambda s: shadow(s, "rect"), "softrounds": lambda s: shadow(s, "round"),
         "softnested": lambda s: shadow(s, "nested"), "softpaths": lambda s: shadow(s, "path")}


def run(kind, seed, count, build="release"):
    scenes = []
    for i in range(count):
        s = Scene(random.Random(f"{kind}{seed}/{i}"))
        KINDS[kind](s)
        scenes.append(s)
    ours = []
    for i, s in enumerate(scenes):
        ours += s.us + [f"out {WORK}/draw-{i}.rgba"]
    subprocess.run([f"{PACKAGE}/kova-out/{build}/draw"], input="\n".join(ours) + "\n", text=True, check=True)
    # The base64 of the px is made in JavaScript, a canvas at a time.
    code = "(async()=>{const out=[];const load=async(u,el)=>{const i=new Image();i.src=u;await i.decode();if(el)return i;const c=document.createElement('canvas');c.width=i.width;c.height=i.height;c.getContext('2d',{willReadFrequently:true}).drawImage(i,0,0);return c};for(const f of [%s]){const c=document.createElement('canvas');c.width=c.height=%d;const x=c.getContext('2d',{willReadFrequently:true});let g;await f(x,g);" % (
        ",".join("async(x,g)=>{%s}" % "".join(s.js) for s in scenes), SIZE)
    code += "const d=x.getImageData(0,0,c.width,c.height).data;let t='';for(let i=0;i<d.length;i+=8192)t+=String.fromCharCode.apply(null,d.subarray(i,i+8192));out.push(btoa(t))}return out})()"
    job = json.dumps({"html": "<body></body>", "eval": code})
    answer = json.loads(subprocess.run([f"{REPO}/tools/oracle/oracle.sh"], input=job + "\n", text=True, capture_output=True, check=True).stdout)
    if answer.get("errors"):
        print(answer["errors"])
    return scenes, [open(f"{WORK}/draw-{i}.rgba", "rb").read() for i in range(count)], [multiplied(base64.b64decode(t)) for t in answer["eval"]]


def multiplied(px):
    """The canvas gives px with their alpha divided out."""
    if min(px[3::4]) == 255:
        return px
    out = bytearray(px)
    for i in range(0, len(px), 4):
        a = px[i + 3]
        for k in range(3):
            out[i + k] = (px[i + k] * a + 127) // 255
    return bytes(out)


def compare(a, b):
    diffs = [abs(p - q) for p, q in zip(a, b)]
    return max(diffs), sum(diffs) / len(diffs)


def main():
    kinds = sys.argv[1].split(",") if len(sys.argv) > 1 and sys.argv[1] != "all" else list(KINDS)
    seed = sys.argv[2] if len(sys.argv) > 2 else "1"
    count = int(sys.argv[3]) if len(sys.argv) > 3 else 60
    for kind in kinds:
        scenes, ours, theirs = run(kind, seed, count, os.environ.get("MODE", "release"))
        found = [(*compare(a, b), i) for i, (a, b) in enumerate(zip(ours, theirs))]
        worst = sorted(found, reverse=True)[:int(os.environ.get("SHOW") or 3)]
        print(f"{kind:10} mean {sum(f[1] for f in found)/len(found):.4f}  largest {worst[0][0]}  over 8: {sum(f[0] > 8 for f in found)} of {len(found)}  alike: {sum(f[0] == 0 for f in found)}")
        if os.environ.get("SHOW"):
            for m, mean, i in worst:
                at = max(range(len(ours[i])), key=lambda k: abs(ours[i][k] - theirs[i][k]))
                px = at // 4
                print(f"  #{i}: max {m} mean {mean:.3f} at ({px % SIZE},{px // SIZE}) ours {list(ours[i][px*4:px*4+4])} theirs {list(theirs[i][px*4:px*4+4])}")
                print("   ", " | ".join(scenes[i].us[3:])[:600])


if __name__ == "__main__":
    main()
