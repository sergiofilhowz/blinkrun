#!/usr/bin/env python3
"""Sets the widths of `measure` beside Chromium's: python3 oracle/text.py [words]
Needs a build: kova build --release cmd/measure. Prints the differences and the count of exact results."""
import base64, json, os, random, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../..')
PACKAGE = ROOT + '/packages/gfx'

def oracle(jobs):
    p = subprocess.run([ROOT + '/tools/oracle/oracle.sh'], input='\n'.join(map(json.dumps, jobs)) + '\n', capture_output=True, text=True)
    return [json.loads(l) for l in p.stdout.splitlines()]

def css(r):
    fam, weight, italic, size, lang, options, text = r
    names = ', '.join(f if re.match(r'^(serif|sans-serif|monospace|system-ui|emoji|math|cursive|fantasy)$', f) else json.dumps(f) for f in fam.split(','))
    s = f'font:{"italic" if italic else "normal"} {weight} {size}px {names};line-height:normal;'
    feats = []
    for w in options.split():
        k, _, v = w.partition('=')
        if w == 'rtl': s += 'direction:rtl;unicode-bidi:bidi-override;'
        elif w == 'ink': pass
        elif k == 'ls': s += f'letter-spacing:{v}px;'
        elif k == 'ws': s += f'word-spacing:{v}px;'
        elif w == 'smcp=1': s += 'font-variant-caps:small-caps;'
        elif w == 'c2sc=1': s += 'font-variant-caps:all-small-caps;'
        else: feats.append(f'"{k}" {v}')
    if feats: s += 'font-feature-settings:' + ','.join(feats) + ';'
    return s

def faces(requests):
    """`@font-face` rules for the families that are files: `@path`."""
    out = ''
    for path in sorted({f for r in requests for f in r[0].split(',') if f.startswith('@')}):
        name, _, changes = path[1:].partition('#')
        data = base64.b64encode(open(name, 'rb').read()).decode()
        weight = '100 900' if path in VARIABLE else '400'
        weight += ''.join(f';{k}:{v}%' for k, v in zip(['size-adjust', 'ascent-override', 'descent-override', 'line-gap-override'], changes.split(';')) if v not in ('', '-'))
        out += f'@font-face{{font-family:{json.dumps(path)};src:url(data:font/ttf;base64,{data});font-weight:{weight}}}'
    return out

VARIABLE = set()

CHUNK = 600

def chromium(requests, chunk=None):
    """Widths and heights. Chromium's cache of words forgets the language, so each language gets runs of its own."""
    chunk = chunk or CHUNK
    languages = sorted({r[4] for r in requests})
    if len(languages) > 1:
        out = [None] * len(requests)
        for language in languages:
            places = [i for i, r in enumerate(requests) if r[4] == language]
            for i, a in zip(places, chromium([requests[i] for i in places], chunk)): out[i] = a
        return out
    out = []
    jobs = []
    for i in range(0, len(requests), chunk):
        items = [[css(r), r[4], r[6]] for r in requests[i:i + chunk]]
        jobs.append({'html': '<!doctype html><style>' + faces(requests[i:i + chunk]) + '</style><body></body>', 'eval': '''(async (items) => { const out = [];
          for (const f of document.fonts) await f.load();
          for (const [style, lang, text] of items) { const d = document.createElement('div'); d.style.cssText = 'white-space:pre;position:absolute;' + style; if (lang) d.lang = lang;
            const s = document.createElement('span'); s.textContent = text; d.append(s); document.body.append(d); out.push(d) }
          return out.map((d) => { const r = d.firstChild.getBoundingClientRect(); return [r.width, r.height, d.getBoundingClientRect().height] }) })(''' + json.dumps(items) + ')'})
    for a in oracle(jobs):
        if a['errors']: print(a['errors'])
        out += a['eval']
    return out

def ours(requests, fonts=ROOT + '/fonts'):
    lines = '\n'.join('|'.join([r[0], str(r[1]), '1' if r[2] else '0', repr(r[3]), r[4], r[5], r[6]]) for r in requests) + '\n'
    p = subprocess.run([PACKAGE + '/kova-out/' + os.environ.get('MODE', 'release') + '/measure', fonts], input=lines, capture_output=True, text=True)
    if p.returncode: print(p.stderr[-2000:])
    return p.stdout.splitlines()

import math, struct
def snapped(w):
    w = struct.unpack('f', struct.pack('f', w))[0]
    return math.ceil(w * 64) / 64

def compare(requests, show=12):
    c, o = chromium(requests), ours(requests)
    same = near = 0
    bad = []
    for r, a, line in zip(requests, c, o):
        v = [float(x) for x in line.split(' ')[:5]]
        width_ok = snapped(v[0]) == a[0]
        height_ok = v[1] + v[2] == a[1]
        if width_ok and height_ok: same += 1
        else: bad.append((abs(snapped(v[0]) - a[0]), r, a, v[:4]))
    bad.sort(key=lambda b: b[0])
    print(f'{same} of {len(requests)} exact')
    for b in bad[:show // 2] + bad[-(show // 2):]: print('  ', b)
    return bad

if __name__ == '__main__':
    random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
    words = 'Hamburgefonstiv AVATAR WAVE To Te Ty office affine fjord fly Tomorrow. Yes, we “can” — 1,234.50 € (x) [y] {z} LTD P. A. v. w. Wow! file:// \'quote\' "double" ação não José über Zürich naïve Привет Ελλάδα'.split(' ')
    families = ['Liberation Sans', 'Liberation Serif', 'Liberation Mono', 'WenQuanYi Zen Hei', 'FreeSans', 'FreeSerif', 'FreeMono', 'Loma', 'IPAPGothic', 'Unifont', 'monospace', 'system-ui', 'Arial', 'serif']
    requests = []
    for _ in range(3000):
        size = random.choice([10, 11, 12, 12.5, 13, 13.3333, 14, 14.4, 15, 16, 17, 18, 19.2, 20, 22, 24, 28, 28.8, 32, 40, round(random.uniform(10, 40), 3)])
        text = ' '.join(random.choice(words) for _ in range(random.randint(1, 5)))
        requests.append([random.choice(families), random.choice([400, 400, 500, 600, 700]), random.random() < .2, size, 'en', '', text])
    compare(requests)
