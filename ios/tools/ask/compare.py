"""Ours against Apple's: lines, trees of elements, pictures."""
import difflib, json, os

ELEMENTS = {0: "any", 1: "other", 2: "application", 3: "group", 4: "window", 5: "sheet", 7: "alert", 9: "button", 19: "keyboard", 20: "key", 21: "navigationBar", 22: "tabBar",
            24: "toolbar", 25: "statusBar", 26: "table", 27: "tableRow", 32: "collectionView", 33: "slider", 34: "pageIndicator", 35: "progress", 36: "activity", 37: "segmented",
            38: "picker", 39: "pickerWheel", 40: "switch", 41: "toggle", 42: "link", 43: "image", 44: "icon", 45: "searchField", 46: "scrollView", 47: "scrollBar", 48: "staticText",
            49: "textField", 50: "secureTextField", 51: "datePicker", 52: "textView", 53: "menu", 54: "menuItem", 58: "webView", 74: "cell"}


def tree(path):
    """A line for each element, without what is another at each start."""
    lines = []

    def go(e, depth):
        f = e.get("frame", {})
        w = [ELEMENTS.get(e.get("elementType"), "type %s" % e.get("elementType")), "(%s)" % " ".join("%g" % round(float(f.get(k, 0)), 2) for k in ("X", "Y", "Width", "Height"))]
        w += ["%s=%s" % (k, json.dumps(e[k], ensure_ascii=False)) for k in ("identifier", "label", "title", "value", "placeholderValue") if e.get(k) not in (None, "")]
        w += [k for k in ("selected", "hasFocus") if e.get(k)] + ([] if e.get("enabled", True) else ["disabled"])
        lines.append("  " * depth + " ".join(w))
        for c in e.get("children") or []:
            go(c, depth + 1)
    with open(path, encoding="utf-8") as f:
        go(json.load(f), 0)
    return lines


def pictures(a, b, to, hour=True):
    from PIL import Image, ImageChops
    x, y = Image.open(a).convert("RGB"), Image.open(b).convert("RGB")
    lies = x.size != y.size and x.size == y.size[::-1]
    if lies:  # a phone on its side: Apple's pictures of it stand upright, ours don't
        y = min((y.transpose(t) for t in (Image.Transpose.ROTATE_90, Image.Transpose.ROTATE_270)), key=lambda t: sum(i * n for i, n in enumerate(ImageChops.difference(x, t).convert("L").histogram())))
    if x.size != y.size:
        return "%dx%d, Apple's %dx%d" % (x.size + y.size)
    if not hour and x.size == (1206, 2622) and not lies:
        at = (150, 72, 292, 124)
        y.paste(x.crop(at), at)
    d = ImageChops.difference(x, y).convert("L")
    off = d.point(lambda v: 255 if v > 8 else 0)
    many = off.histogram()[255]
    if not many:
        return "the same, but for Apple's being upright although the phone lies" if lies else None
    os.makedirs(os.path.dirname(to), exist_ok=True)
    w, h = x.size
    all = Image.new("RGB", (w * 3 + 40, h), (255, 0, 255))
    for i, p in enumerate((x, y, ImageChops.invert(d.point(lambda v: min(255, v * 4))).convert("RGB"))):
        all.paste(p, (i * (w + 20), 0))
    all.save(to)
    return "%.3f%% of the pixels differ, within %s; ours, Apple's and the difference: %s" % (100.0 * many / (w * h), "%d,%d to %d,%d" % off.getbbox(), to)


def compare(folder, most=60):
    """Says what differs, and gives how many files do."""
    ours, theirs, wrong = os.path.join(folder, "ours"), os.path.join(folder, "answer"), 0
    skip = ("log.txt", "tests.txt", "cases.txt", "crash.txt", "failed.txt")
    names = sorted({f for d in (ours, theirs) if os.path.isdir(d) for f in os.listdir(d) if f not in skip and not f.endswith((".log", ".tree"))})
    log = os.path.join(theirs, "log.txt")
    hour = not (os.path.exists(log) and open(log, encoding="utf-8", errors="replace").read(12) == "region en-BR")  # those phones said 09:41, not 9:41, in the bar
    for f in names:
        a, b = os.path.join(ours, f), os.path.join(theirs, f)
        if not os.path.exists(a) or not os.path.exists(b):
            said = "only " + ("Apple's" if os.path.exists(b) else "ours")
        elif f.endswith(".png"):
            said = pictures(a, b, os.path.join(folder, "diff", f), hour)
        elif open(a, "rb").read() == open(b, "rb").read():
            said = None
        else:
            try:
                x, y = (tree(a), tree(b)) if f.endswith(".json") else (open(a, encoding="utf-8").read().splitlines(), open(b, encoding="utf-8").read().splitlines())
            except (ValueError, KeyError, AttributeError, UnicodeDecodeError):
                said = "differs"
            else:
                lines = [l for l in difflib.unified_diff(x, y, "ours", "Apple's", lineterm="", n=1)][2:]
                said = "\n".join(["%d lines" % sum(l[0] in "+-" for l in lines)] + ["    " + l[:300] for l in lines[:most]] + (["    …"] if len(lines) > most else [])) if lines else None
        print("%s: %s" % (f, said or "the same"))
        wrong += said is not None and not said.startswith("the same")
    for d, name in ((ours, "ours"), (theirs, "Apple's")):
        if os.path.exists(os.path.join(d, "failed.txt")):
            print("%s failed: %s" % (name, open(os.path.join(d, "failed.txt"), encoding="utf-8").read()[:1500]))
            wrong += 1
    return wrong
