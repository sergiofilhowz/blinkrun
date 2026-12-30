"""Compares every longhand of every element of pages with Chromium: tools/compare.py page.html... [dark]

SHOW is how many differences to show of each property; EXE is a built `cmd/computed`, faster than `kova run`.
"""
import collections, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
ORACLE = os.path.join(PACKAGE, "../../tools/oracle/oracle.sh")
READ = """(()=>{const r=[];
for(const e of document.querySelectorAll('*')){const c=getComputedStyle(e);const o={};
for(let i=0;i<c.length;i++)o[c[i]]=c.getPropertyValue(c[i]);for(const n of EXTRA)o[n]=c.getPropertyValue(n);
r.push([e.tagName.toLowerCase()+(e.className&&e.className.baseVal===undefined?'.'+e.className:''),o])}
return r})()"""
# Longhands that `getComputedStyle` answers for but doesn't list.
LISTED = set(json.load(open(os.path.join(HERE, "computed_order.json"))))
EXTRA = [n for n in (line.split(" |")[0].strip() for line in open(os.path.join(HERE, "properties.txt")) if " | " in line and line[0] != "#")
         if n not in LISTED and n not in ("all", "speak")]
READ = READ.replace("EXTRA", json.dumps(EXTRA))
# The size containers, which our side has no layout to measure: number, width, height, and whether both count.
SIZES = """(()=>{const r=[];let n=0;for(const e of document.querySelectorAll('*')){const c=getComputedStyle(e),t=c.containerType;
if(t!='normal'&&c.display!='none'&&c.width!='auto'){const f=x=>parseFloat(c[x])||0,z=e.currentCSSZoom;let w=f('width'),h=f('height');
if(c.boxSizing=='border-box'){w-=f('paddingLeft')+f('paddingRight')+f('borderLeftWidth')+f('borderRightWidth');
h-=f('paddingTop')+f('paddingBottom')+f('borderTopWidth')+f('borderBottomWidth')}
r.push([n,w*z,h*z,+t.includes('size')&&!t.includes('inline')?1:0,+(c.writingMode!='horizontal-tb')])}n++}return r})()"""
# The measures of the fonts in use, which our side has no font to take from.
FONTS = """(()=>{const seen={},r=[];for(const e of [...document.querySelectorAll('*')]){const c=getComputedStyle(e),z=e.currentCSSZoom;
const k=[c.fontFamily,parseFloat(c.fontSize)*z,c.fontWeight,parseFloat(c.fontStretch),c.fontStyle];if(!seen[k])seen[k]=k}
for(const k of Object.values(seen)){const p=document.createElement('div');document.documentElement.append(p);
p.style.cssText=`all:initial;display:block;position:absolute;font-family:${k[0]};font-size:${k[1]}px;font-weight:${k[2]};font-stretch:${k[3]}%;font-style:${k[4]}`;
const m=['ch','ic','ex','cap','lh'].map(u=>{p.style.width='1000'+u;return p.getBoundingClientRect().width/1000});r.push([...k,...m]);p.remove()}
return r})()"""
# What only layout knows.
LAYOUT = set("""width height block-size inline-size top left right bottom inset-block-start inset-block-end
inset-inline-start inset-inline-end transform-origin perspective-origin grid-template-columns grid-template-rows""".split())


def chromium(jobs):
    text = "".join(json.dumps(j) + "\n" for j in jobs)
    r = subprocess.run([ORACLE], input=text, capture_output=True, text=True)
    if r.returncode:
        print(r.stderr[-800:], file=sys.stderr)
    return [json.loads(line) for line in r.stdout.splitlines()]


def ours(path, args):
    exe = os.environ.get("EXE")
    command = [exe] if exe else ["kova", "run", "cmd/computed", "--"]
    p = subprocess.run(command + [os.path.abspath(path)] + args, cwd=PACKAGE, capture_output=True, text=True)
    if p.returncode:
        sys.exit(p.stdout[-2000:] + p.stderr[-3000:])
    elements, now = {}, None
    for line in p.stdout.split("\n"):
        if line.startswith("#") and "\t" not in line:
            now = elements[int(line[1:].split(" ", 1)[0])] = {}
        elif "\t" in line and now is not None:
            name, value = line.split("\t", 1)
            now[name] = value
    return elements


def compare(path, dark, show):
    job = {"html": open(path).read(), "eval": "[" + READ + "," + SIZES + "," + FONTS + "]", "width": 1280, "height": 720}
    if dark:
        job["dark"] = True
    theirs, sizes, fonts = chromium([job])[0]["eval"]
    args = ["1280", "720", "dark" if dark else "light"]
    for one in sizes:
        args.append(",".join(str(x) for x in one))
    for one in fonts:
        one[0] = "|".join(x.strip().strip('"') for x in one[0].split(","))
        args.append("font;" + ";".join(str(x) for x in one))
    mine = ours(path, args)
    different, total, wrong, missing = collections.defaultdict(list), 0, 0, 0
    for n, (tag, values) in enumerate(theirs):
        if n not in mine:
            missing += 1
            continue
        for name, value in values.items():
            if name in LAYOUT or name.startswith("--"):
                continue
            if name.startswith("margin") and mine[n].get(name) == "auto":
                continue
            total += 1
            if mine[n].get(name) != value:
                wrong += 1
                different[name].append((tag, mine[n].get(name), value))
    for name, found in sorted(different.items(), key=lambda x: -len(x[1])):
        print(f"{name}: {len(found)}")
        for (tag, a, b), count in collections.Counter(found).most_common(show):
            print(f"    {tag} x{count}: ours {str(a)[:110]!r} theirs {b[:110]!r}")
    print(os.path.basename(path), "elements", len(theirs), "missing", missing, "values", total, "wrong", wrong)


if __name__ == "__main__":
    for name in sys.argv[1:]:
        if name != "dark":
            compare(name, "dark" in sys.argv, int(os.environ.get("SHOW", "3")))
