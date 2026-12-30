#!/usr/bin/env python3
"""Compares gfx with what pages paint: a screenshot of many boxes at once.

Usage: oracle/page.py [shadows|gradients|stripes|filters|backdrops|paths|cards|layers|...] [seed] [boxes]    Needs Pillow, numpy and skia-python.

`graphs` draws SVG filters: ONLY=displace,convolve,diffuse,specular,image,… says of which primitives, MOST of how many at most, WHOLE=1
moved by whole px only, SCALE on a page that is so many times as large.
"""
import base64, json, math, os, random, re, subprocess, sys
from PIL import Image
import numpy as np
import skia

HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
WORK = os.environ.setdefault("ORACLE_DIR", "/var/tmp/gfxwork")
CELL, ROW = 160, 8


def css(color):
    return f"rgba({','.join(map(str, color))})"


def ours_of(color):
    """Blink keeps the alpha of an rgba() in 8 bits."""
    return "%d %d %d %s" % (*color[:3], math.floor(color[3] * 255 + .5) / 255)


def shadow(r, x0, y0):
    x, y, w, h = r.randrange(20, 50), r.randrange(20, 50), r.randrange(10, 90), r.randrange(10, 90)
    whole = r.random() < .6
    dx, dy = (0, r.randrange(0, 9)) if whole else (round(r.uniform(-3, 3), 2), round(r.uniform(-3, 3), 2))
    blur = r.choice([1, 2, 3, 4, 6, 8, 12, 15, 20, 24, 40, round(r.uniform(.5, 20), 1)])
    spread = r.choice([0, 0, 0, 2, -3])
    radius = r.choice([0, 2, 4, 6, 8, 12, 16, 50, round(r.uniform(1, 12), 1)])
    color = [r.randrange(256) for _ in range(3)] + [r.choice([1, .5, .1])]
    html = (f"<b style='left:{x-500}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{radius}px;"
            f"box-shadow:{500+dx}px {dy}px {blur}px {spread}px {css(color)}'></b>")
    k = min(radius, w / 2, h / 2)
    # CSS makes the corners of a spread box rounder by as much, or less so when they are small.
    if k and spread > 0:
        t = k / spread
        k += spread * (1 + (t - 1) ** 3 if t < 1 else 1)
    elif k:
        k = max(k + spread, 0)
    box = (x0 + x + dx - spread, y0 + y + dy - spread, max(w + 2 * spread, 0), max(h + 2 * spread, 0))
    return html, ["color " + ours_of(color), f"soft {blur/2}", "shadow %s %s %s %s " % box + f"{k} {k} " * 4]


def gradient(r, x0, y0):
    x, y, w, h = r.randrange(0, 40), r.randrange(0, 40), r.randrange(10, 120), r.randrange(10, 120)
    kind = r.choice(["linear", "linear", "radial", "conic"])
    count = r.randrange(2, 5)
    at = sorted(round(r.random(), 2) for _ in range(count)) if r.random() < .5 else [i / (count - 1) for i in range(count)]
    if r.random() < .2:
        at[1] = at[0]
    stops = []
    for t in at:
        stops.append((t, [r.randrange(256) for _ in range(3)] + [r.choice([1, 1, 1, .5, 0, .2])]))
    names = ",".join(f"{css(c)} {t*100:g}%" for t, c in stops)
    if kind == "linear":
        angle = r.choice([0, 45, 90, 135, 180, 270, round(r.uniform(0, 360), 1)])
        a = math.radians(angle)
        dx, dy = math.sin(a), -math.cos(a)
        half = (abs(w * dx) + abs(h * dy)) / 2
        cx, cy = w / 2, h / 2
        shape = f"linear {cx-dx*half} {cy-dy*half} {cx+dx*half} {cy+dy*half}"
        text = f"linear-gradient({angle}deg,{names})"
    elif kind == "radial":
        cx, cy, k = r.randrange(0, w), r.randrange(0, h), r.randrange(5, 100)
        shape = f"radial {cx} {cy} 0 {cx} {cy} {k}"
        text = f"radial-gradient({k}px at {cx}px {cy}px,{names})"
    else:
        cx, cy, angle = r.randrange(0, w), r.randrange(0, h), r.choice([0, 45, 90, 200])
        shape = f"conic {math.radians(angle - 90)} {cx} {cy}"
        text = f"conic-gradient(from {angle}deg at {cx}px {cy}px,{names})"
    html = f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{text}'></b>"
    colors = " ".join(f"{t} {ours_of(c)}" for t, c in stops)
    return html, ["dither 1", f"matrix 1 0 0 1 {x0+x} {y0+y}", "color 0 0 0 1", f"gradient {shape} pad premultiplied {colors}", f"rect 0 0 {w} {h}", "dither 0"]


def stripes(r, x0, y0):
    """Hard edges at 45 degrees, which run through the middles of px."""
    x, y, w = r.randrange(0, 40), r.randrange(0, 40), r.choice([10, 16, 20, 32, 40, 64, 80])
    h = w if r.random() < .7 else r.randrange(10, 100)
    c, d = ([r.randrange(256) for _ in range(3)] + [1] for _ in range(2))
    edges = r.choice([[.25, .5, .75], [.5], [.25, .75]])
    stops, now = [(0, c)], c
    for e in edges:
        after = d if now is c else c
        stops += [(e, now), (e, after)]
        now = after
    stops.append((1, now))
    names = ",".join(f"{css(c)} {t*100:g}%" for t, c in stops)
    if r.random() < .7:
        angle = r.choice([45, 135, 225, 315])
        slope = math.tan(math.radians(90 - angle))
        across = -1 / slope
        a, b = w / 2 * (1 if angle < 180 else -1), h / 2 * (1 if angle < 90 or angle > 270 else -1)
        k = b - across * a
        ex = k / (slope - across)
        ey = across * ex + k
        shape = f"linear {w/2-ex} {h/2+ey} {w/2+ex} {h/2-ey}"
        text = f"linear-gradient({angle}deg,{names})"
    else:
        cx, cy, angle = r.randrange(0, w), r.randrange(0, h), r.choice([45, 135, 225, 315])
        shape = f"conic {math.radians(angle - 90)} {cx} {cy}"
        text = f"conic-gradient(from {angle}deg at {cx}px {cy}px,{names})"
    html = f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{text}'></b>"
    colors = " ".join(f"{t} {ours_of(c)}" for t, c in stops)
    return html, ["dither 1", f"matrix 1 0 0 1 {x0+x} {y0+y}", "color 0 0 0 1", f"gradient {shape} pad premultiplied {colors}", f"rect 0 0 {w} {h}", "dither 0"]


def css_effects(r):
    """Some of CSS's filters and ours for them."""
    text, commands = [], []
    for _ in range(r.choice([1, 1, 1, 2, 3])):
        kind = r.choice(["blur"] * 4 + ["brightness", "contrast", "invert", "saturate", "grayscale", "sepia", "hue", "opacity", "shadow"])
        if kind == "blur":
            by = r.choice([1, 2, 4, 8, 12, 20, round(r.uniform(.2, 10), 1)])
            text.append(f"blur({by}px)")
        elif kind == "hue":
            by = r.choice([30, 90, 180, 222])
            text.append(f"hue-rotate({by}deg)")
            by = math.radians(by)
        elif kind == "shadow":
            dx, dy, blur, color = r.randrange(-9, 9), r.randrange(-9, 9), r.choice([0, 2, 5, 12]), (r.randrange(255), r.randrange(255), r.randrange(255), r.choice([1, .5]))
            text.append(f"drop-shadow({dx}px {dy}px {blur}px {css(color)})")
            commands.append(f"filter shadow {dx} {dy} {blur} {ours_of(color)}")
            continue
        else:
            by = round(r.uniform(0, 1 if kind in ("invert", "grayscale", "sepia", "opacity") else 2), 2)
            text.append(f"{kind}({by})")
        commands.append(f"filter {kind} {by}")
    return " ".join(text), commands


def boxes(r, x0, y0, count, low, high):
    text, commands = "", []
    for _ in range(count):
        x, y, w, h = r.randrange(low, high), r.randrange(low, high), r.randrange(5, 60), r.randrange(5, 60)
        color = (r.randrange(256), r.randrange(256), r.randrange(256), r.choice([1, 1, .5]))
        text += f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{css(color)}'></b>"
        commands += [f"color {ours_of(color)}", f"rect {x0 + x} {y0 + y} {w} {h}"]
    return text, commands


def filters(r, x0, y0):
    text, commands = css_effects(r)
    inside, draw = boxes(r, x0, y0, 3, 30, 80)
    return f"<b style='left:0;top:0;filter:{text}'>{inside}</b>", commands + ["filtered", *draw, "restore"]


def primitives(r, x0, y0):
    """A few of SVG's filter primitives in a row, each with its own subregion."""
    chain, commands = "", []
    for _ in range(r.randrange(1, 5)):
        x, y, w, h = [r.randrange(0, 90) + r.choice([0, 0, .5, .25]) for _ in range(2)] + [r.randrange(20, 120) + r.choice([0, 0, .5]) for _ in range(2)]
        kind = r.choice(["blur", "blur", "color", "flood", "shadow"])
        at = f"x='{x}' y='{y}' width='{w}' height='{h}'"
        if kind == "blur":
            by = r.choice([1, 2, 4, 7])
            chain += f"<feGaussianBlur stdDeviation='{by}' {at}/>"
            commands.append(f"filter blur {by}")
        elif kind == "shadow":
            dx, dy, by = r.randrange(-8, 9), r.randrange(-8, 9), r.choice([1, 2, 4])
            chain += f"<feDropShadow dx='{dx}' dy='{dy}' stdDeviation='{by}' flood-color='#36c' {at}/>"
            commands.append(f"filter shadow {dx} {dy} {by} 51 102 204 1")
        else:
            m = [r.choice([.2, .5, 1.25]), 0, 0, 0, 0, .25, .5, 0, 0, 0, 0, 0, 1, 0, .25, 0, 0, 0, .75, .5 if kind == "flood" else 0]
            chain += f"<feColorMatrix values='{' '.join(map(str, m))}' {at}/>"
            commands.append("filter colors " + " ".join(map(str, m)))
        commands.append(f"filter crop {x0 + x} {y0 + y} {w} {h}")
    inside, draw = "", []
    for _ in range(3):
        color, x, y, w, h = [r.randrange(256) for _ in range(3)] + [1], r.randrange(0, 90), r.randrange(0, 90), r.randrange(10, 90), r.randrange(10, 90)
        inside += f"<rect x='{x}' y='{y}' width='{w}' height='{h}' fill='{css(color)}'/>"
        draw += [f"color {ours_of(color)}", f"rect {x0 + x} {y0 + y} {w} {h}"]
    name = f"f{x0}-{y0}"
    html = (f"<svg style='position:absolute;left:0;top:0' width='200' height='200'><filter id='{name}' filterUnits='userSpaceOnUse' x='0' y='0' width='200' height='200' "
            f"color-interpolation-filters='sRGB'>{chain}</filter><g filter='url(#{name})'>{inside}</g></svg>")
    return html, commands + ["filtered", *draw, "restore"]


def backdrops(r, x0, y0):
    text, commands = css_effects(r)
    below, draw = boxes(r, x0, y0, 5, 0, 120)
    x, y, w, h = r.randrange(10, 60), r.randrange(10, 60), r.randrange(20, 90), r.randrange(20, 90)
    return (below + f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;backdrop-filter:{text}'></b>",
            draw + commands + [f"backdrop {x0 + x} {y0 + y} {w} {h}"])


def paths(r, x0, y0):
    """Icons, most of them small, as pages have them; many lie across two tiles."""
    size = r.choice([16, 20, 24, 24, 32, 48, 100])
    n = lambda: round(r.uniform(1, 23), r.choice([0, 1, 3]))
    d, us = "", ["begin"]
    for _ in range(r.randrange(1, 3)):
        x, y = n(), n()
        d += f"M{x} {y}"
        us.append(f"M {x} {y}")
        for _ in range(r.randrange(1, 5)):
            kind = r.choice("LLCQAAA")
            if kind == "A":
                a = [n() / 2] * 2 if r.random() < .8 else [n() / 2, n() / 2]
                a += [r.choice([0, 0, 0, 30, -45]), r.randrange(2), r.randrange(2), n(), n()]
            else:
                a = [n() for _ in range({"L": 2, "Q": 4, "C": 6}[kind])]
            d += kind + " ".join(map(str, a))
            us.append(("E" if kind == "A" else kind) + " " + " ".join(map(str, a)))
        if r.random() < .5:
            d += "Z"
            us.append("Z")
    x, y = r.randrange(0, 150), r.randrange(0, 150)
    color = (r.randrange(200), r.randrange(200), r.randrange(200), r.choice([1, 1, 1, .5]))
    if r.random() < .4:
        paint, us = f"fill='{css(color)}'", us + ["fill nonzero"]
    else:
        wide, cap, join = r.choice([1.5, 2, 2, 3, .8]), r.choice(["butt", "round", "square"]), r.choice(["miter", "round", "bevel"])
        paint = f"fill='none' stroke='{css(color)}' stroke-width='{wide}' stroke-linecap='{cap}' stroke-linejoin='{join}'"
        us.append(f"stroke {wide} {cap} {join} 4 0")
    html = f"<svg viewBox='0 0 24 24' width={size} height={size} style='position:absolute;left:{x}px;top:{y}px;overflow:visible'><path d='{d}' {paint}/></svg>"
    k = size / 24
    return html, [f"color {ours_of(color)}", f"matrix {k} 0 0 {k} {x0 + x} {y0 + y}", *us]


def figures(r, x0, y0):
    """The same with a shadow or a filter that looks at px around, whose layers reach further than the tile."""
    html, draw = paths(r, x0, y0)
    if r.random() < .7:
        dx, dy, by = r.randrange(-12, 13), r.randrange(-12, 13), r.choice([0, 1, 2, 4])
        text, filters = f"drop-shadow({dx}px {dy}px {by}px #36c)", [f"filter shadow {dx} {dy} {by} 51 102 204 1"]
    else:
        by = r.choice([.2, .5, 1])
        text, filters = f"blur({by}px)", [f"filter blur {by}"]
    # What Blink knows of the drawing's size goes to Skia, whose layer ends there: curves whose points lie further out are cut.
    d, size, left, top = (re.search(p, html)[1] for p in ("d='([^']*)'", "width=([0-9]+)", "left:([0-9]+)", "top:([0-9]+)"))
    path = skia.Path()
    for kind, rest in re.findall("([A-Z])([^A-Z]*)", d):
        n = [float(v) for v in rest.split()]
        if kind == "A":
            path.arcTo(*n[:3], skia.Path.ArcSize(int(n[3])), skia.PathDirection(1 - int(n[4])), *n[5:])
        else:
            {"M": path.moveTo, "L": path.lineTo, "Q": path.quadTo, "C": path.cubicTo, "Z": path.close}[kind](*n)
    box = path.computeTightBounds()
    stroke = re.search("stroke-width='([^']*)' stroke-linecap='([^']*)' stroke-linejoin='([^']*)'", html)
    if stroke:
        by = float(stroke[1]) / 2 * (4 if stroke[3] == "miter" else 2 ** .5 if stroke[2] == "square" else 1)
        box.outset(by, by)
    k = int(size) / 24
    sides = [math.floor(box.left()), math.floor(box.top()), math.ceil(box.right()), math.ceil(box.bottom())]
    at = [int(left) + x0, int(top) + y0] * 2
    sides = [a * k + b for a, b in zip(sides, at)]
    bounds = f"{sides[0]} {sides[1]} {sides[2] - sides[0]} {sides[3] - sides[1]}"
    return html.replace("overflow:visible", f"overflow:visible;filter:{text}"), filters + ["filtered " + bounds, *draw, "restore"]


def crisp(r, x0, y0):
    """The same without smoothing, some of them turned, stretched or thinner than a px."""
    html, draw = paths(r, x0, y0)
    if r.random() < .5:
        turn, wide, high, thin = r.choice([0, 0, 30, 45, 200]), r.choice([1, 1, .4, 1.3]), r.choice([1, 1, .6]), r.choice([1, .3, .5])
        cos, sin = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        a, b, c, d = cos * wide, sin * wide, -sin * high, cos * high
        e, f = 12 - 12 * (a + c), 12 - 12 * (b + d)
        k, _, _, _, x, y = map(float, draw[1].split()[1:])
        draw[1] = "matrix " + " ".join(f"{v:.9f}" for v in (a * k, b * k, c * k, d * k, x + e * k, y + f * k))
        html = html.replace("<path ", f"<path transform='matrix({a:.9f} {b:.9f} {c:.9f} {d:.9f} {e:.9f} {f:.9f})' ")
        width = lambda m: f"{m[1]}{float(m[2]) * thin:.3f}"
        html = re.sub("(stroke-width=')([0-9.]+)", width, html)
        draw = [re.sub("^(stroke )([0-9.]+)", width, v) for v in draw]
    return html.replace("<svg ", "<svg shape-rendering='crispEdges' "), ["smooth 0", *draw, "smooth 1"]


def cards(r, x0, y0):
    """Boxes with round corners, some of which cut what is in them."""
    x, y, w, h = r.randrange(-20, 90), r.randrange(-20, 90), r.randrange(10, 150), r.randrange(10, 150)
    k = min(r.choice([3, 4, 6, 8, 12, 16, 100]), w / 2, h / 2)
    color = (r.randrange(256), r.randrange(256), r.randrange(256), r.choice([1, 1, .5]))
    box = f"RR {x0 + x} {y0 + y} {w} {h}" + f" {k} {k}" * 4
    if r.random() < .5:
        return (f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{k}px;background:{css(color)}'></b>",
                [f"color {ours_of(color)}", "begin", box, "fill nonzero"])
    return (f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{k}px;overflow:hidden'>"
            f"<b style='left:-5px;top:-5px;width:{w + 10}px;height:{h + 10}px;background:{css(color)}'></b></b>",
            ["begin", box, "clip nonzero", f"color {ours_of(color)}", f"rect {x0 + x - 5} {y0 + y - 5} {w + 10} {h + 10}"])


def layers(r, x0, y0):
    """Boxes fainter together, on a card with round corners."""
    x, y, w, h = r.randrange(5, 60), r.randrange(5, 60), r.randrange(40, 150), r.randrange(40, 150)
    k = r.choice([6, 8, 12, 16])
    ground, faint = [r.randrange(256) for _ in range(3)] + [1], r.choice([.7, .7, .5, .3, .85])
    left, top, wide, high = r.randrange(-5, w - 20), r.randrange(-5, h - 20), r.randrange(15, 60), r.randrange(15, 60)
    inside, draw = "", []
    for i in range(2):
        a, b, c, d = i * 5, i * 6, wide - 5, high - 6
        color = (r.randrange(256), r.randrange(256), r.randrange(256), r.choice([1, .5]))
        inside += f"<b style='left:{a}px;top:{b}px;width:{c}px;height:{d}px;background:{css(color)}'></b>"
        draw += [f"color {ours_of(color)}", f"rect {x0 + x + left + a} {y0 + y + top + b} {c} {d}"]
    html = (f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{k}px;overflow:hidden;background:{css(ground)}'>"
            f"<b style='left:{left}px;top:{top}px;width:{wide}px;height:{high}px;opacity:{faint}'>{inside}</b></b>")
    box = f"RR {x0 + x} {y0 + y} {w} {h}" + f" {k} {k}" * 4
    return html, [f"color {ours_of(ground)}", "begin", box, "fill nonzero", "clip nonzero",
                  f"layerbox {x0 + x + left} {y0 + y + top} {wide} {high} {faint} normal", *draw, "restore"]


def noise(r, x0, y0):
    """SVG filters that begin with noise or with the element, in linear light or not."""
    k, x, y, w, h = r.choice([1, 1, 2]), r.randrange(0, 40), r.randrange(0, 40), r.randrange(20, 70), r.randrange(20, 70)
    linear, steps, draw = r.random() < .6, "", []
    left, top = r.choice([0, 0, 7]), r.choice([0, 0, 12])
    color = (r.randrange(256), r.randrange(256), r.randrange(256), r.choice([1, .6]))
    if r.random() < .7:
        fx, octaves, seed = round(r.choice([r.uniform(.005, .1), r.uniform(.1, 1)]), 3), r.randrange(0, 6), r.choice([0, 0, 1, 5, -3, 2.7])
        fy, fractal, tile = r.choice([fx, fx, round(r.uniform(0, .3), 3)]), r.random() < .6, r.random() < .4
        steps += (f"<feTurbulence type='{'fractalNoise' if fractal else 'turbulence'}' baseFrequency='{fx} {fy}' numOctaves='{octaves}' "
                  f"seed='{seed}'{' stitchTiles=\"stitch\"' if tile else ''}/>")
        draw.append(f"filter noise {fx} {fy} {octaves} {seed} {int(fractal)} {int(tile)} {left} {top} {w} {h}")
    elif linear:
        draw.append("filter tolinear 0")
    for _ in range(r.choice([0, 1, 1, 2])):
        by = round(r.uniform(.2, 1.8), 2)
        what = r.choice(["saturate", "hue", "slopes", "blur"])
        slopes = [(round(r.uniform(-.5, 2), 2), r.choice([0, 0, round(r.uniform(-.5, 1), 2)])) for _ in range(3)] + [r.choice([(1, 0), (.7, 0), (.5, .3)])]
        steps += {"saturate": f"<feColorMatrix type='saturate' values='{by}'/>", "hue": f"<feColorMatrix type='hueRotate' values='{by * 90}'/>",
                  "blur": f"<feGaussianBlur stdDeviation='{by}'/>",
                  "slopes": "<feComponentTransfer>" + "".join(f"<feFunc{c} type='linear' slope='{k}' intercept='{d}'/>" for c, (k, d) in zip("RGBA", slopes)) + "</feComponentTransfer>"}[what]
        if what == "slopes":
            by = " ".join(f"{k} {d}" for k, d in slopes)
        draw.append(f"filter {what} {math.radians(by * 90) if what == 'hue' else by}")
    steps = steps or "<feOffset/>"
    if linear:
        draw.append("filter fromlinear 0")
    name = f"n{x0}-{y0}"
    html = (f"<svg width=200 height=200 style='position:absolute;left:0;top:0'><filter id='{name}' x='0' y='0' width='100%' height='100%'"
            f"{'' if linear else ' color-interpolation-filters=\"sRGB\"'}>{steps}</filter><g transform='translate({x} {y}) scale({k})'>"
            f"<rect x='{left}' y='{top}' width='{w}' height='{h}' fill='{css(color)}' filter='url(#{name})'/></g></svg>")
    box = f"{left} {top} {w} {h}"
    return html, [f"matrix {k} 0 0 {k} {x0 + x} {y0 + y}", f"cliprect {box}", *draw, f"filtered {box}", f"color {ours_of(color)}", f"rect {box}", "restore"]


def picture(which):
    """One of a few small pictures, some of them translucent, as a file."""
    wide, high, clear = [(16, 16, False), (40, 30, True), (7, 5, False), (200, 120, True), (64, 64, False), (300, 300, True)][which]
    path = f"{WORK}/picture{which}.png"
    if not os.path.exists(path):
        y, x = np.mgrid[0:high, 0:wide]
        px = np.random.RandomState(which).randint(0, 256, (high, wide, 4)) // 4
        px[..., :3] += np.stack([x * 190 // wide, y * 190 // high, (x // 4 + y // 4) % 2 * 190], -1)
        px[..., 3] = np.where(x < wide // 3, 120, 255) if clear else 255
        Image.fromarray(px.astype(np.uint8), "RGBA").save(path)
    return path, wide, high


def graphs(r, x0, y0):
    """SVG primitives that feed each other, up to MOST; ONLY=offset,flood leaves some kinds out."""
    kinds = (os.environ.get("ONLY") or "offset,merge,composite,blend,arithmetic,flood,blur,saturate,tile,morphology").split(",")
    linear, whole = r.random() < .5, f"{x0} {y0} 160 160"
    chain, commands, regions, tiles = "", [], [], []
    count = r.randrange(1, int(os.environ.get("MOST") or 5) + 1)
    for i in range(count):
        kind = r.choice(kinds)
        # The last ones take what the ones before made.
        pick = lambda: i - 1 if i and r.random() < .6 else r.randrange(-1, i)
        a, b = pick(), pick()
        # Without a subregion of its own it takes those of its inputs, unless the element or a tile is one of them.
        given = [] if kind in ("flood", "image") else [a, b] if kind in ("merge", "composite", "blend", "arithmetic", "displace") else [a]
        region, at = whole, ""
        if given and kind != "tile" and all(k >= 0 and not tiles[k] for k in given):
            boxes_ = [[float(v) for v in regions[k].split()] for k in given]
            left, top = (min(q[n] for q in boxes_) for n in (0, 1))
            region = f"{left} {top} {max(q[0] + q[2] for q in boxes_) - left} {max(q[1] + q[3] for q in boxes_) - top}"
        tiles.append(kind == "tile")
        if kind != "tile" and r.random() < .3:
            x, y, w, h = [r.randrange(0, 80) + r.choice([0, 0, .5]) for _ in range(2)] + [r.randrange(20, 100) for _ in range(2)]
            region, at = f"{x0 + x} {y0 + y} {w} {h}", f"x='{x}' y='{y}' width='{w}' height='{h}'"
        name = lambda k: f"r{k}" if k >= 0 else "SourceGraphic"
        ins, two = f"in='{name(a)}'", f"in='{name(a)}' in2='{name(b)}'"
        one, both = f"1 {a}", f"2 {a} {b}"
        if kind == "offset":
            dx, dy = (r.randrange(-20, 21) + r.choice([0] if os.environ.get('WHOLE') else [0, 0, 0, .5, .3]) for _ in range(2))
            tag, line = f"<feOffset {ins} dx='{dx}' dy='{dy}'", f"offset {{}} {one} {dx} {dy}"
        elif kind == "flood":
            color = [r.randrange(256) for _ in range(3)] + [r.choice([1, .5, .8])]
            tag, line = f"<feFlood flood-color='rgb({color[0]},{color[1]},{color[2]})' flood-opacity='{color[3]}'", f"flood {{}} 0 {' '.join(map(str, color))}"
        elif kind == "merge":
            tag, line = "<feMerge", f"merge {{}} {both}"
        elif kind == "composite":
            how = r.choice(["over", "in", "out", "atop", "xor", "lighter"])
            tag, line = f"<feComposite {two} operator='{how}'", f"blend {{}} {both} " + (how if how in ("xor", "lighter", "over") else "source-" + how)
        elif kind == "arithmetic":
            k = [r.choice([0, 0, .5, 1, -.5, .3]) for _ in range(3)] + [r.choice([0, 0, 0, .1, -.1])]
            tag = f"<feComposite {two} operator='arithmetic' " + " ".join(f"k{n + 1}='{v}'" for n, v in enumerate(k))
            line = f"arithmetic {{}} {both} {' '.join(map(str, k))}"
        elif kind == "blend":
            how = r.choice((os.environ.get("MODES") or "normal,multiply,screen,overlay,darken,lighten,color-dodge,color-burn,hard-light,soft-light,difference,exclusion,hue,saturation,color,luminosity").split(","))
            tag, line = f"<feBlend {two} mode='{how}'", f"blend {{}} {both} {how}"
        elif kind == "blur":
            by = r.choice([1, 2, 5])
            commands.append(f"filter blur {by}")
            tag, line = f"<feGaussianBlur {ins} stdDeviation='{by}'", f"plain {{}} {one}"
        elif kind == "saturate":
            by = r.choice([0, .5, 2])
            commands.append(f"filter saturate {by}")
            tag, line = f"<feColorMatrix {ins} type='saturate' values='{by}'", f"plain {{}} {one}"
        elif kind == "morphology":
            x, y, grows = r.choice([1, 2, 5]), r.choice([1, 2, 5]), r.random() < .5
            tag, line = f"<feMorphology {ins} radius='{x} {y}' operator='{'dilate' if grows else 'erode'}'", f"morphology {{}} {one} {x} {y} {int(grows)}"
        elif kind == "displace":
            by, x, y = r.choice([5, 10, 20, 40, -15, 7.5]), r.choice("RGBA"), r.choice("RGBA")
            tag, line = f"<feDisplacementMap {two} scale='{by}' xChannelSelector='{x}' yChannelSelector='{y}'", f"displace {{}} {both} {by} {x} {y}"
        elif kind == "convolve":
            wide, high = r.choice([(3, 3), (3, 3), (5, 5), (2, 3), (1, 4), (6, 5), (9, 9)])
            numbers = [r.choice([0, 1, 1, 2, -1, .5, -2]) for _ in range(wide * high)]
            divisor, bias = r.choice([1, sum(numbers) or 1, 3, 9]), r.choice([0, 0, 0, .1, .5, -.2])
            x, y, edges, keeps = r.randrange(wide), r.randrange(high), r.choice(["duplicate", "wrap", "none"]), r.random() < .5
            tag = f"<feConvolveMatrix {ins} order='{wide} {high}' kernelMatrix='{' '.join(map(str, numbers))}' divisor='{divisor}' bias='{bias}' targetX='{x}' targetY='{y}' edgeMode='{edges}' preserveAlpha='{str(keeps).lower()}'"
            line = f"convolve {{}} {one} {wide} {high} {divisor} {bias} {x} {y} {edges} {int(keeps)} {' '.join(map(str, numbers))}"
        elif kind == "image":
            path, wide, high = picture(r.randrange(6))
            fit = r.choice(["none", "xMidYMid meet", "xMidYMid slice", "xMinYMax meet"])
            left, top, w, h = map(float, region.split())
            grow = w / wide, h / high
            if fit != "none":
                grow = (min(grow) if "meet" in fit else max(grow),) * 2
            share = (0, 1) if "xMin" in fit else (.5, .5)
            # What of the picture is seen, and where.
            seen = min(wide, w / grow[0]), min(high, h / grow[1])
            cut = [(wide - seen[0]) * share[0], (high - seen[1]) * share[1], *seen]
            size = seen[0] * grow[0], seen[1] * grow[1]
            left, top = left + (w - size[0]) * share[0], top + (h - size[1]) * share[1]
            data = base64.b64encode(open(path, "rb").read()).decode()
            commands.append(f"image {path}")
            tag, line = f"<feImage preserveAspectRatio='{fit}' href='data:image/png;base64,{data}'", f"image {{}} 0 {' '.join(map(str, cut))} {left} {top} {size[0]} {size[1]}"
        elif kind in ("diffuse", "specular"):
            color, high = [r.randrange(256) for _ in range(3)], r.choice([1, 2, 5, 10, -3])
            constant, exponent = r.choice([.5, 1, 1.5, 2]), r.choice([1, 5, 20, 64]) if kind == "specular" else 0
            place = lambda: [r.randrange(0, 160), r.randrange(0, 160), r.choice([5, 20, 60, 100])]
            how = r.choice((os.environ.get("LIGHTS") or "distant,point,spot").split(","))
            if how == "distant":
                around, up = r.randrange(0, 360, 15), r.randrange(0, 91, 15)
                source, given = f"<feDistantLight azimuth='{around}' elevation='{up}'/>", f"{around} {up}"
            else:
                spot = place()
                source, given = f"<fePointLight x='{spot[0]}' y='{spot[1]}' z='{spot[2]}'/>", f"{x0 + spot[0]} {y0 + spot[1]} {spot[2]}"
            if how == "spot":
                to, focus, cone = place(), r.choice([1, 4, 20]), r.choice([0, 20, 45, 60])
                to[2] = 0
                source = (f"<feSpotLight x='{spot[0]}' y='{spot[1]}' z='{spot[2]}' pointsAtX='{to[0]}' pointsAtY='{to[1]}' pointsAtZ='0' specularExponent='{focus}'"
                          + (f" limitingConeAngle='{cone}'" if cone else "") + "/>")
                given += f" {x0 + to[0]} {y0 + to[1]} 0 {focus} {cone}"
            name_, extra = ("feDiffuseLighting", f"diffuseConstant='{constant}'") if kind == "diffuse" else ("feSpecularLighting", f"specularConstant='{constant}' specularExponent='{exponent}'")
            tag = f"<{name_} {ins} surfaceScale='{high}' {extra} lighting-color='rgb({','.join(map(str, color))})'"
            line = f"light {{}} {one} {' '.join(map(str, color))} 1 {high} {constant} {exponent} {how} {given}"
            lamp = source + f"</{name_}>"
        else:
            tag, line = f"<feTile {ins}", f"tile {{}} {one} {regions[a] if a >= 0 else whole}"
        inside = lamp if kind in ("diffuse", "specular") else f"<feMergeNode in='{name(a)}'/><feMergeNode in='{name(b)}'/></feMerge>" if kind == "merge" else ""
        chain += f"{tag} {at} result='r{i}'" + (f">{inside}" if inside else "/>")
        # A subregion ends where the filter's does, but a tile is as large as it was given.
        left, top, w, h = map(float, region.split())
        inner = max(left, x0), max(top, y0), min(left + w, x0 + 160), min(top + h, y0 + 160)
        commands.append("node " + line.format(f"{int(linear)} {inner[0]} {inner[1]} {inner[2] - inner[0]} {inner[3] - inner[1]}"))
        regions.append(region)
    inside, draw, sides = "", [], []
    for _ in range(3):
        color, x, y, w, h = [r.randrange(256) for _ in range(3)] + [r.choice([1, 1, .6])], r.randrange(20, 90), r.randrange(20, 90), r.randrange(10, 60), r.randrange(10, 60)
        inside += f"<rect x='{x}' y='{y}' width='{w}' height='{h}' fill='{css(color)}'/>"
        draw += [f"color {ours_of(color)}", f"rect {x0 + x} {y0 + y} {w} {h}"]
        sides.append((x, y, x + w, y + h))
    left, top, right, bottom = (f(q[n] for q in sides) for n, f in enumerate((min, min, max, max)))
    commands.append(f"bounds {x0 + left} {y0 + top} {right - left} {bottom - top}")
    name = f"g{x0}-{y0}"
    # SCALE=1.5 draws all of it larger, of which the cell shows a part.
    scale = float(os.environ.get("SCALE") or 1)
    html = (f"<svg style='position:absolute;left:0;top:0' width='160' height='160' viewBox='0 0 {160 / scale} {160 / scale}'>"
            f"<filter id='{name}' filterUnits='userSpaceOnUse' x='0' y='0' width='160' height='160'"
            f"{'' if linear else ' color-interpolation-filters=\"sRGB\"'}>{chain}</filter><g filter='url(#{name})'>{inside}</g></svg>")
    return html, ["save", f"matrix {scale} 0 0 {scale} {x0 * (1 - scale)} {y0 * (1 - scale)}", *commands, "graph", f"filtered {x0 + left} {y0 + top} {right - left} {bottom - top}", *draw, "restore", "restore"]


def effects(r, x0, y0):
    """Shadows outside and inside of shapes as Figma writes them in SVG: a chain of ten primitives and more. SCALE as for `graphs`."""
    chain, commands, names, scale = "", [], {"SourceGraphic": -1}, float(os.environ.get("SCALE") or 1)
    whole = f"{x0} {y0} 160 160"

    def add(tag, inside, line, result, *ins):
        nonlocal chain
        given = " ".join(f"{at}='{name}'" for at, name in zip(("in", "in2"), ins))
        chain += f"<{tag} {given} {inside} result='{result}'/>"
        commands.append("node " + line.format(f"0 {whole} {len(ins)} " + " ".join(str(names[n]) for n in ins)))
        names[result] = len(names) - 1

    def recolor(values, result, source):
        commands.append("filter colors " + " ".join(map(str, values)))
        if source == "SourceAlpha":
            # Ours takes the alpha itself, which is all that these matrices look at.
            nonlocal chain
            chain += f"<feColorMatrix in='SourceAlpha' type='matrix' values='{' '.join(map(str, values))}' result='{result}'/>"
            commands.append(f"node plain 0 {whole} 1 -1")
            names[result] = len(names) - 1
        else:
            add("feColorMatrix", f"type='matrix' values='{' '.join(map(str, values))}'", "plain {}", result, source)

    add("feFlood", "flood-opacity='0'", "flood {} 0 0 0 0", "back")
    under, over = [], []
    for _ in range(r.randrange(1, 4)):
        (under if r.random() < .6 else over).append(None)
    last = "back"
    for i, inner in enumerate([False] * len(under) + [True] * len(over)):
        if i == len(under):
            add("feBlend", "mode='normal'", "blend {} normal", "shape", "SourceGraphic", last)
            last = "shape"
        dx, dy = (r.choice([0, 0, 1, 2, 4, -2, .5, 1.5, .25, -.5]) for _ in range(2))
        by, spread = r.choice([0, .5, 1, 1.5, 2, 4, 7.5]), r.choice([0, 0, 0, 1, 2])
        color = [round(r.random(), 3) for _ in range(3)] + [r.choice([.25, .1, .5, 1, .08])]
        now = f"hard{i}"
        recolor([0] * 18 + [127, 0], now, "SourceAlpha")
        hard = now
        if spread:
            grows = r.random() < .5
            add("feMorphology", f"radius='{spread}' operator='{'dilate' if grows else 'erode'}'", f"morphology {{}} {spread} {spread} {int(grows)}", f"grown{i}", now)
            now = f"grown{i}"
        add("feOffset", f"dx='{dx}' dy='{dy}'", f"offset {{}} {dx} {dy}", f"moved{i}", now)
        now = f"moved{i}"
        if by:
            commands.append(f"filter blur {by}")
            add("feGaussianBlur", f"stdDeviation='{by}'", "plain {}", f"soft{i}", now)
            now = f"soft{i}"
        if inner:
            add("feComposite", "operator='arithmetic' k2='-1' k3='1'", "arithmetic {} 0 -1 1 0", f"cut{i}", now, hard)
            now = f"cut{i}"
        elif r.random() < .5:
            add("feComposite", "operator='out'", "blend {} source-out", f"cut{i}", now, hard)
            now = f"cut{i}"
        recolor([0, 0, 0, 0, color[0], 0, 0, 0, 0, color[1], 0, 0, 0, 0, color[2], 0, 0, 0, color[3], 0], f"ink{i}", now)
        add("feBlend", "mode='normal'", "blend {} normal", f"done{i}", f"ink{i}", last)
        last = f"done{i}"
    if not over:
        add("feBlend", "mode='normal'", "blend {} normal", "shape", "SourceGraphic", last)
    color = [r.randrange(256) for _ in range(3)] + [r.choice([1, 1, .6])]
    x, y, w, h, corner = r.randrange(20, 50), r.randrange(20, 50), r.randrange(20, 80), r.randrange(20, 80), r.choice([0, 4, 8, 20])
    commands.append(f"bounds {x0 + x} {y0 + y} {w} {h}")
    name = f"e{x0}-{y0}"
    corner = min(corner, w / 2, h / 2)
    html = (f"<svg style='position:absolute;left:0;top:0' width='160' height='160' viewBox='0 0 {160 / scale} {160 / scale}'>"
            f"<filter id='{name}' filterUnits='userSpaceOnUse' x='0' y='0' width='160' height='160' color-interpolation-filters='sRGB'>{chain}</filter>"
            f"<g filter='url(#{name})'><rect x='{x}' y='{y}' width='{w}' height='{h}' rx='{corner}' fill='{css(color)}'/></g></svg>")
    return html, ["save", f"matrix {scale} 0 0 {scale} {x0 * (1 - scale)} {y0 * (1 - scale)}", *commands, "graph", f"filtered {x0 + x} {y0 + y} {w} {h}",
                  f"color {ours_of(color)}", f"rrect {x0 + x} {y0 + y} {w} {h} " + " ".join([str(corner)] * 8), "restore", "restore"]


def letters(r, x0, y0):
    """Texts of drawings, filled or stroked, most of them with a gradient, on opaque ground: with the colours of subpixels."""
    size, x, y = r.choice([12, 14, 16, 20, 28, 40]), r.randrange(0, 60), r.randrange(50, 120)
    words, ground = r.choice(["Hamburg", "illicit", "12,345", "Wave & AV"]), [r.randrange(256) for _ in range(3)] + [1]
    a, b, c, d = r.randrange(0, 60), r.randrange(30, 120), r.randrange(80, 200), r.randrange(30, 120)
    stops = [(t, [r.randrange(256) for _ in range(3)] + [r.choice([1, 1, 1, .5])]) for t in r.choice([(0, 1), (0, .5, 1), (.2, .3, .9)])]
    even, wide = r.random() < .3, r.choice([0, 0, 1, 2])
    paint = css(stops[0][1]) if even else f"url(#l{x0}-{y0})"
    defs = "".join(f"<stop offset='{t}' stop-color='{css(c)}'/>" for t, c in stops)
    html = (f"<b style='left:0;top:0;width:200px;height:200px;background:{css(ground)}'></b><svg width=200 height=200 style='position:absolute;left:0;top:0'>"
            f"<linearGradient id='l{x0}-{y0}' gradientUnits='userSpaceOnUse' x1='{a}' y1='{b}' x2='{c}' y2='{d}'>{defs}</linearGradient>"
            f"<text x='{x}' y='{y}' style=\"font:{size}px 'Liberation Sans'\" "
            + (f"fill='none' stroke='{paint}' stroke-width='{wide}'" if wide else f"fill='{paint}'") + f">{words.replace('&', '&amp;')}</text></svg>")
    colors = " ".join(f"{t} {ours_of(c)}" for t, c in stops)
    ink = f"color {ours_of(stops[0][1])}" if even else f"gradient linear {a} {b} {c} {d} pad plain {colors}"
    # Its line has no gap above at these sizes.
    top = y - math.floor(.905273 * size + .5)
    return html, [f"color {ours_of(ground)}", f"rect {x0} {y0} 200 200", "dither 1", f"matrix 1 0 0 1 {x0} {y0}", "color 0 0 0 1", ink,
                  f"textstroke {wide}", f"text {x} {top} {size} 400 0 1 Liberation_Sans {words}", "textstroke 0", "dither 0"]


def once(r, x0, y0):
    """Layers with round corners, which are cut when they are done: several grounds in them."""
    x, y, w, h = r.randrange(0, 40), r.randrange(0, 40), r.randrange(30, 110), r.randrange(30, 110)
    k, off = min(r.choice([4, 6, 8, 12, 16, 100]), w / 2, h / 2), r.choice([0, 0, .5, .3])
    ground = [r.randrange(256) for _ in range(3)] + [1]
    inside, draw = "", []
    for i in range(r.choice([1, 2, 2, 3])):
        color = [r.randrange(256) for _ in range(3)] + [r.choice([1, 1, .5])]
        inside += f"<b style='left:0;top:0;width:{w + 20}px;height:{h + 20}px;background:{css(color)}'></b>"
        draw += [f"color {ours_of(color)}", f"rect {x0 + x - 10} {y0 + y - 10} {w + 20} {h + 20}"]
    # A layer of more than one colour is an image, whose sides end at whole px.
    left, top, right, bottom = (int(v + off + .5) for v in (x0 + x, y0 + y, x0 + x + w, y0 + y + h))
    cut = [f"cliprect {left} {top} {right - left} {bottom - top}"] if len(draw) > 2 else []
    html = (f"<b style='left:0;top:0;width:200px;height:200px;background:{css(ground)}'></b>"
            f"<b style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{k}px;overflow:hidden;transform:translate({off}px,{off}px)'>"
            f"<b style='left:-10px;top:-10px;width:{w + 20}px;height:{h + 20}px;will-change:transform'>{inside}</b></b>")
    return html, [f"color {ours_of(ground)}", f"rect {x0} {y0} 200 200", f"once {x0 + x + off} {y0 + y + off} {w} {h} {k}", *cut, *draw, "restore"]


KINDS = {"crisp": crisp, "figures": figures, "primitives": primitives, "once": once, "letters": letters, "noise": noise, "graphs": graphs, "effects": effects, "layers": layers, "paths": paths, "cards": cards, "shadows": shadow, "gradients": gradient, "stripes": stripes, "filters": filters, "backdrops": backdrops}


def main():
    kind = sys.argv[1] if len(sys.argv) > 1 else "shadows"
    r = random.Random(sys.argv[2] if len(sys.argv) > 2 else "1")
    count = int(sys.argv[3]) if len(sys.argv) > 3 else 64
    width, height = CELL * ROW, CELL * ((count + ROW - 1) // ROW)
    ours, html, notes = [f"size {width} {height}", "tiles 254", "color 255 255 255 1", f"rect 0 0 {width} {height}"], [], []
    for i in range(count):
        x0, y0 = i % ROW * CELL, i // ROW * CELL
        text, commands = KINDS[kind](r, x0, y0)
        html.append(f"<i style='left:{x0}px;top:{y0}px'>{text}</i>")
        ours += ["save", f"cliprect {x0} {y0} {CELL} {CELL}", *commands, "restore"]
        notes.append(text + "\n      " + " | ".join(commands))
    ours.append(f"out {WORK}/page.rgba")
    subprocess.run([f"{PACKAGE}/kova-out/release/draw"], input="\n".join(ours) + "\n", text=True, check=True)
    page = "<style>body{margin:0;background:#fff}i{position:absolute;overflow:hidden;width:%dpx;height:%dpx}b{position:absolute}</style>" % (CELL, CELL) + "".join(html)
    job = {"html": page, "width": width, "height": height, "png": f"{WORK}/page.png"}
    subprocess.run([f"{PACKAGE}/../../tools/oracle/oracle.sh"], input=json.dumps(job) + "\n", text=True, capture_output=True, check=True)
    theirs = np.asarray(Image.open(f"{WORK}/page.png").convert("RGB")).astype(int)
    mine = np.fromfile(f"{WORK}/page.rgba", np.uint8).reshape(height, width, 4)[..., :3].astype(int)
    found = []
    for i in range(count):
        x0, y0 = i % ROW * CELL, i // ROW * CELL
        a, b = (p[y0:y0 + CELL, x0:x0 + CELL] for p in (mine, theirs))
        d = abs(a - b)
        at = np.unravel_index(d.argmax(), d.shape)
        found.append((int(d.max()), float(d.mean()), i, (int(at[1]), int(at[0])), a[at[0], at[1]].tolist(), b[at[0], at[1]].tolist(), int((d.max(2) > 0).sum())))
    print(f"{kind} mean {sum(f[1] for f in found) / count:.4f} largest {max(found)[0]} over 8: {sum(f[0] > 8 for f in found)} of {count}, unlike px: {sum(f[-1] for f in found)}")
    for m, mean, i, at, a, b, unlike in sorted(found, reverse=True)[:int(os.environ.get("SHOW") or 3)]:
        print(f"  #{i}: max {m} mean {mean:.3f} unlike {unlike} at {at} ours {a} theirs {b}\n    {notes[i]}")


if __name__ == "__main__":
    main()
