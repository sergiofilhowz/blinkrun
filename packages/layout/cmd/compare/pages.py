#!/usr/bin/env python3
"""Usage: pages.py <first seed> <pages> <folder> [--columns | --controls]: writes random pages, <seed>.html, and prints their names.

A seed gives the same page each time. The pages mix the kinds of layout and the properties that change geometry; every one
is a tree of about 25 elements. Compare them with dump.sh and compare.sh."""
import random, sys, os

WORDS = ("a an the quick brown fox jumps over lazy dog layout incomprehensibility well-known 12,345.67 e.g. (note) "
         "https://example.org/a/b?c=d été 日本語 text… x").split()
LENGTHS = "0 1px 3px 5.5px 8px 13.3px 20px 1em 5% 12.5% 33.33%".split()
SIZES = "auto auto auto 40px 77.7px 120px 210px 30% 50% 66.67% 100% min-content max-content fit-content calc(50%_-_10px)".split()


class Maker:
    def __init__(self, seed):
        self.r = random.Random(seed)
        self.left = self.r.randint(8, 40)

    def one(self, *of):
        return self.r.choice(of)

    def often(self, p):
        return self.r.random() < p

    def length(self):
        return self.r.choice(LENGTHS)

    def size(self):
        return self.r.choice(SIZES).replace("_", " ")

    def text(self):
        return " ".join(self.r.choice(WORDS) for _ in range(self.r.randint(1, 9)))

    def common(self, s):
        o = self.often
        if o(.3): s["width"] = self.size()
        if o(.15): s["height"] = self.size()
        if o(.08): s["min-width"] = self.size()
        if o(.08): s["max-width"] = self.size().replace("auto", "none")
        if o(.06): s["min-height"] = self.size()
        if o(.06): s["max-height"] = self.size().replace("auto", "none")
        if o(.25): s["margin"] = " ".join(self.one(self.length(), self.length(), "auto", "-4px") for _ in range(self.r.randint(1, 4)))
        if o(.25): s["padding"] = " ".join(self.length() for _ in range(self.r.randint(1, 4)))
        if o(.2): s["border"] = self.one("1px solid", "3px solid", "2.5px dashed")
        if o(.25): s["box-sizing"] = "border-box"
        if o(.05): s["overflow"] = self.one("hidden", "auto", "clip", "scroll")
        if o(.04): s["position"] = "relative"; s["left"] = self.length(); s["top"] = self.length()
        if o(.03): s["aspect-ratio"] = self.one("1", "16 / 9", "auto 2 / 3")
        if o(.02): s["contain"] = self.one("size", "layout", "paint", "inline-size")
        if o(.03): s["transform"] = self.one("translate(5px, 10%)", "scale(.5)", "rotate(30deg)")
        if o(.02): s["direction"] = "rtl"
        if o(.01): s["writing-mode"] = self.one("vertical-rl", "vertical-lr")
        self.words(s)

    def words(self, s):
        o = self.often
        if o(.08): s["font-size"] = self.one("10px", "13.3px", "20px", "1.5em", "80%")
        if o(.06): s["line-height"] = self.one("1", "1.5", "30px", "140%")
        if o(.06): s["text-align"] = self.one("center", "right", "justify", "end")
        if o(.05): s["white-space"] = self.one("nowrap", "pre", "pre-wrap", "pre-line")
        if o(.04): s["word-break"] = self.one("break-all", "keep-all", "break-word")
        if o(.03): s["overflow-wrap"] = self.one("anywhere", "break-word")
        if o(.03): s["letter-spacing"] = self.one("1px", "-.5px", ".1em")
        if o(.03): s["word-spacing"] = "4px"
        if o(.03): s["text-indent"] = self.one("20px", "10%", "-10px")
        if o(.03): s["font-weight"] = "bold"
        if o(.03): s["text-wrap"] = self.one("balance", "pretty")

    def kind(self, parent, s):
        o = self.often
        if parent in ("flex", "inline-flex"):
            if o(.3): s["flex"] = self.one("1", "2", "none", "0 1 auto", "1 1 0", "1 0 50px", "0 0 30%")
            if o(.1): s["align-self"] = self.one("center", "end", "stretch", "baseline", "flex-start")
            if o(.05): s["order"] = self.one("-1", "1")
            if o(.1): s["min-width"] = "0"
        elif parent in ("grid", "inline-grid"):
            if o(.15): s["grid-column"] = self.one("span 2", "1 / 3", "2", "1 / -1")
            if o(.1): s["grid-row"] = self.one("span 2", "2", "1 / 3")
            if o(.1): s["justify-self"] = self.one("center", "end", "stretch", "start")
            if o(.1): s["align-self"] = self.one("center", "end", "stretch", "baseline")
        else:
            if o(.08): s["float"] = self.one("left", "right")
            if o(.05): s["clear"] = self.one("both", "left", "right")
        if o(.05):
            s["position"] = "absolute"
            for side in self.r.sample(["left", "right", "top", "bottom", "inset"], self.r.randint(0, 2)): s[side] = self.length()
        kind = self.r.choices(["block", "inline", "inline-block", "flex", "inline-flex", "grid", "inline-grid", "flow-root", "table", "columns", "list-item"],
                              [30, 18, 9, 18, 2, 10, 1, 3, 5, COLUMNS, 2])[0]
        if kind == "columns":
            s["columns"] = self.one("2", "3", "100px", "80px 3")
            if o(.3): s["height"] = self.one("60px", "100px")
            if o(.5): s["column-gap"] = self.length()
            return "block"
        s["display"] = kind
        if "flex" in kind:
            if o(.35): s["flex-direction"] = self.one("column", "column", "row-reverse", "column-reverse")
            if o(.35): s["flex-wrap"] = self.one("wrap", "wrap", "wrap-reverse")
        if "grid" in kind:
            if o(.7): s["grid-template-columns"] = self.one("1fr 1fr", "repeat(3, minmax(0, 1fr))", "auto 1fr", "100px auto", "repeat(auto-fill, minmax(80px, 1fr))",
                                                            "min-content max-content 1fr", "fit-content(80px) 2fr 1fr", "minmax(50px, 20%) 1fr")
            if o(.2): s["grid-template-rows"] = self.one("30px", "1fr 2fr", "auto 40px", "minmax(20px, auto) 1fr")
            if o(.15): s["grid-auto-flow"] = self.one("column", "dense", "column dense")
            if o(.1): s["grid-auto-rows"] = self.one("40px", "minmax(20px, auto)", "1fr")
        if "flex" in kind or "grid" in kind:
            if o(.5): s["gap"] = " ".join(self.length() for _ in range(self.r.randint(1, 2)))
            if o(.3): s["align-items"] = self.one("center", "start", "end", "baseline", "stretch", "flex-end", "last baseline")
            if o(.3): s["justify-content"] = self.one("center", "end", "space-between", "space-around", "space-evenly", "flex-start", "stretch")
            if o(.15): s["align-content"] = self.one("center", "end", "space-between", "stretch", "space-around")
            if "grid" in kind and o(.15): s["justify-items"] = self.one("center", "end", "stretch")
        return kind

    def css(self, s):
        return "; ".join(f"{k}: {v}" for k, v in s.items())

    def table(self, s):
        o = self.often
        if o(.4): s["border-collapse"] = "collapse"
        if o(.3): s["border-spacing"] = self.one("0", "3px", "5px 2px")
        if o(.2): s["table-layout"] = "fixed"
        out = [f'<table style="{self.css(s)}">']
        if o(.1): out.append(f"<caption>{self.text()}</caption>")
        for _ in range(self.r.randint(1, 4)):
            out.append("<tr>")
            for _ in range(self.r.randint(1, 4)):
                self.left -= 1
                c = {}
                if o(.3): c["width"] = self.one("40px", "30%", "100px", "50%")
                if o(.2): c["height"] = self.one("40px", "50%", "25px")
                if o(.3): c["padding"] = self.length()
                if o(.3): c["border"] = self.one("1px solid", "3px solid", "4px double")
                if o(.3): c["vertical-align"] = self.one("top", "middle", "bottom", "baseline")
                if o(.1): c["white-space"] = "nowrap"
                span = (' colspan="2"' if o(.12) else "") + (' rowspan="2"' if o(.08) else "")
                out.append(f'<td{span} style="{self.css(c)}">')
                out.append(self.text() if o(.7) else self.element("block", 4))
                out.append("</td>")
            out.append("</tr>")
        out.append("</table>")
        return "".join(out)

    def element(self, parent, depth):
        out = self.make(parent, depth)
        # Ideographs stand upright in vertical lines, which layout doesn't do yet.
        if "writing-mode" in out.split(">", 1)[0]:
            out = out.replace("日本語", "kanji")
        return out

    def make(self, parent, depth):
        self.left -= 1
        o = self.often
        s = {}
        if o(.06):
            self.common(s)
            if o(.3): s["vertical-align"] = self.one("top", "middle", "bottom", "-3px", "50%")
            return self.one(f'<img width="{self.r.randint(5, 90)}" height="{self.r.randint(5, 60)}" style="{self.css(s)}">',
                            f'<input value="{self.r.choice(WORDS)}" style="{self.css(s)}">',
                            f'<button style="{self.css(s)}">{self.text()}</button>',
                            f'<textarea rows="2" style="{self.css(s)}"></textarea>',
                            f'<select style="{self.css(s)}"><option>{self.r.choice(WORDS)}</select>',
                            f'<input type="checkbox" style="{self.css(s)}">')
        kind = self.kind(parent, s)
        if kind == "inline":
            self.words(s)
            if o(.2): s["padding"] = f"0 {self.length()}"
            if o(.1): s["border"] = "1px solid"
            if o(.15): s["vertical-align"] = self.one("top", "middle", "sub", "super", "5px", "bottom", "text-top")
        else:
            self.common(s)
            if kind.startswith("inline-") and o(.3): s["vertical-align"] = self.one("top", "middle", "bottom", "-3px", "text-bottom")
        if kind == "table":
            return self.table(s)
        tag = "span" if kind == "inline" else "div"
        inside = []
        for _ in range(self.r.randint(0, 5) if depth < 6 else 0):
            if self.left <= 0:
                break
            if o(.3): inside.append(self.text())
            if o(.04): inside.append("<br>")
            inside.append(self.element(kind, depth + 1))
            if o(.3): inside.append(" ")
        if not inside and o(.75):
            inside.append(self.text())
        return f'<{tag} style="{self.css(s)}">{"".join(inside)}</{tag}>'

    def page(self):
        body = []
        while self.left > 0:
            body.append(self.element("block", 0) + "\n")
        return ('<!DOCTYPE html><meta charset="utf-8"><style>body { font: 16px/' + self.one("normal", "1.4", "20px") + ' Arial; width: '
                + self.one("600px", "701.5px", "auto") + ' }</style>\n' + "".join(body))


CONTROLS = [
    ("range", ["-webkit-slider-container", "-webkit-slider-runnable-track", "-webkit-slider-thumb"]),
    ("number", ["-webkit-textfield-decoration-container", "-webkit-inner-spin-button"]),
    ("search", ["-webkit-textfield-decoration-container", "-webkit-search-cancel-button"]),
    ("text", ["-webkit-textfield-decoration-container", "-webkit-calendar-picker-indicator"]),
    ("date", ["-webkit-datetime-edit", "-webkit-datetime-edit-fields-wrapper", "-webkit-datetime-edit-text", "-webkit-datetime-edit-year-field",
              "-webkit-datetime-edit-month-field", "-webkit-calendar-picker-indicator"]),
    ("time", ["-webkit-datetime-edit", "-webkit-datetime-edit-fields-wrapper", "-webkit-datetime-edit-hour-field", "-webkit-datetime-edit-ampm-field"]),
    ("color", ["-webkit-color-swatch-wrapper", "-webkit-color-swatch"]),
    ("progress", ["-webkit-progress-inner-element", "-webkit-progress-bar", "-webkit-progress-value"]),
    ("meter", ["-webkit-meter-inner-element", "-webkit-meter-bar", "-webkit-meter-optimum-value", "-webkit-meter-suboptimum-value"]),
]


class ControlMaker(Maker):
    """Controls with rules for their parts; only the cascade of `css` knows their styles: compare with --cascade."""

    def rule(self, part):
        o, s = self.often, {}
        if o(.35): s["appearance"] = "none"
        if o(.3): s["width"] = self.one("auto", "30px", "12px", "50%", "100%", "2em")
        if o(.3): s["height"] = self.one("auto", "30px", "5px", "50%", "100%", "1.5em")
        if o(.2): s["margin"] = self.one("0", "3px", "-4px 2px", "0 auto", "5px 0 1px 7px")
        if o(.2): s["padding"] = self.one("0", "2px", "0 5px", "1px 2px 3px 4px")
        if o(.15): s["border"] = self.one("0", "1px solid", "3px solid")
        if o(.12): s["display"] = self.one("block", "flex", "inline-block", "none", "inline", "grid")
        if o(.1): s["box-sizing"] = self.one("border-box", "content-box")
        if o(.06): s["position"] = self.one("relative", "absolute"); s["left"] = self.length(); s["top"] = self.length()
        if o(.08): s["align-self"] = self.one("center", "start", "end", "stretch")
        if o(.06): s["min-width"] = self.one("0", "20px", "50%")
        if o(.06): s["min-height"] = self.one("0", "20px", "1em")
        if o(.06): s["font-size"] = self.one("10px", "20px", "1.5em")
        if o(.06): s["flex"] = self.one("1", "none", "0 0 20px")
        if o(.05): s["overflow"] = self.one("hidden", "visible")
        if part.endswith("container"):
            # As inline or floating boxes they are as wide as Chromium's native slider or editor, which nothing here tells.
            s = {k: v for k, v in s.items() if (k, v) != ("display", "inline")}
        elif o(.04): s["float"] = "left"
        return self.css(s or {"color": "red"})

    def control(self, kind):
        o, s = self.often, {}
        if o(.3): s["appearance"] = "none"
        if o(.3): s["width"] = self.one("60px", "200px", "50%", "auto", "33.3px")
        if o(.3): s["height"] = self.one("40px", "11px", "auto", "25.5px")
        if o(.2): s["padding"] = self.length()
        if o(.15): s["border"] = self.one("0", "3px solid")
        if o(.15): s["font-size"] = self.one("10px", "20px", "1.5em")
        if o(.1): s["display"] = self.one("block", "flex", "inline-flex", "grid")
        if o(.1): s["zoom"] = self.one("2", "1.5", ".8")
        if o(.08): s["direction"] = "rtl"
        if o(.06): s["writing-mode"] = self.one("vertical-lr", "vertical-rl")
        if o(.1): s["box-sizing"] = self.one("border-box", "content-box")
        if o(.1): s["line-height"] = self.one("30px", "1")
        if kind == "range" and o(.15): s["appearance"] = "slider-vertical"
        style = self.css(s)
        if kind == "progress":
            return f'<progress style="{style}"{self.one("", " value=.3", " value=7 max=9")}></progress>'
        if kind == "meter":
            return f'<meter style="{style}"{self.one("", " value=.3", " value=7 max=9 high=5")}></meter>'
        value = {"range": self.one("", "0", "77"), "number": self.one("", "12"), "date": self.one("", "2020-02-03"), "time": self.one("", "10:20", "10:20:30"),
                 "color": "#123456"}.get(kind, self.one("", "some words"))
        more = self.one("", "", " list=l", " placeholder=there", ' min=0 max=50')
        return f'<input type={kind} value="{value}"{more} style="{style}">'

    def page(self):
        kinds = self.r.sample(CONTROLS, self.r.randint(1, 3))
        rules = [f"{self.one('', '.a')}::{part} {{ {self.rule(part)} }}\n" for _, parts in kinds for part in self.r.sample(parts, self.r.randint(1, min(3, len(parts))))]
        body = [self.one("", "text ") + self.control(kind).replace(" style", self.one("", " class=a") + " style", 1) + "\n" for kind, _ in kinds for _ in range(3)]
        self.r.shuffle(body)
        return ('<!DOCTYPE html><meta charset="utf-8"><style>body { font: 16px/20px Arial; width: ' + self.one("600px", "701.5px") + ' }\n' + "".join(rules)
                + '</style><datalist id=l><option>one</datalist>\n' + "".join(body))


COLUMNS = 6 if "--columns" in sys.argv else 0
first, count, folder = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
os.makedirs(folder, exist_ok=True)
for seed in range(first, first + count):
    with open(os.path.join(folder, f"{seed}.html"), "w") as f:
        f.write((ControlMaker if "--controls" in sys.argv else Maker)(seed).page())
    print(f"{seed}.html")
