#!/usr/bin/env python3
"""The boxes around glyphs, and faces with other sizes than their own: python3 oracle/ink.py [seed]"""
import json, os, random, sys
import text
from text import ROOT, css, faces, oracle, ours, compare
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
random.seed(seed)
words = 'Hamburgefonstiv AVATAR To Ty office fjord (x) [y] 1,234 “can” ação über Привет Ελλάδα x . - _ ÅÇ g'.split(' ') + [' ', '  ']
families = ['Liberation Sans', 'Liberation Serif', 'Liberation Mono', 'WenQuanYi Zen Hei', 'FreeSans', 'FreeSerif', 'FreeMono', 'monospace', 'Arial', 'serif', '@' + ROOT + '/fonts/truetype/liberation/LiberationSerif-Regular.ttf']
requests = []
for _ in range(800):
    size = random.choice([1, 5, 10, 11, 12, 13, 13.3333, 14, 16, 18, 20, 24, 32, 40, 100, round(random.uniform(10, 40), 3)])
    requests.append([random.choice(families), random.choice([400, 400, 700]), random.random() < .2, size, 'en', 'ink', random.choice(words)])
job = {'html': '<!doctype html><style>' + faces(requests) + '</style><body></body>', 'eval': """(async (items) => { const out = []; for (const f of document.fonts) await f.load();
  const c = document.createElement('canvas').getContext('2d'), d = document.createElement('div'); document.body.append(d);
  for (const [style, , text] of items) { d.style.cssText = style; c.font = getComputedStyle(d).font; c.textBaseline = 'alphabetic'; const m = c.measureText(text); c.textBaseline = 'top'; const t = c.measureText(text);
    out.push([-m.actualBoundingBoxLeft, -m.actualBoundingBoxAscent, m.actualBoundingBoxRight, m.actualBoundingBoxDescent, -t.alphabeticBaseline]) } return out })(""" + json.dumps([[css(r), '', r[6]] for r in requests]) + ')'}
answer = oracle([job])[0]
if answer['errors']: print(answer['errors'])
fine = 0
bad = []
for r, a, line in zip(requests, answer['eval'], ours(requests)):
    v = line.split(' ')
    boxes = []
    at = 5
    while v[at] == 'ink': boxes.append([float(x) for x in v[at + 1:at + 5]]); at += 5
    em = float(v[at + 1])
    if len(boxes) != 1: continue
    d = max(abs(x - y) for x, y in zip(boxes[0], a))
    if d < .002 and abs(em - a[4]) < .002: fine += 1
    else: bad.append([round(d, 4), r[0][-28:], r[1:4], r[6], boxes[0], em, [round(x, 4) for x in a]])
print(f'{fine} of {fine + len(bad)} boxes')
for b in sorted(bad, key=lambda b: b[0])[-14:]: print('  ', b)
# The heights and widths that the units ex, cap, ch and ic stand for.
requests = [[f, w, i, s, 'en', 'ink', 'x'] for f in families + ['Noto Color Emoji', 'IPAGothic', 'Loma', 'Unifont'] for w, i in ((400, False), (700, False), (400, True)) for s in (9, 13, 13.3333, 15, 16, 20, 24.5, 32)]
job = {'html': '<!doctype html><style>' + faces(requests) + '</style><body></body>', 'eval': """(async (items) => { const out = []; for (const f of document.fonts) await f.load();
  for (const [style] of items) { const row = []; for (const unit of ['ex', 'cap', 'ch', 'ic']) { const d = document.createElement('div'); d.style.cssText = style + ';position:absolute;width:10' + unit; document.body.append(d); row.push(d.getBoundingClientRect().width / 10); d.remove() } out.push(row) } return out })(""" + json.dumps([[css(r)] for r in requests]) + ')'}
answer = oracle([job])[0]
if answer['errors']: print(answer['errors'])
right = {u: 0 for u in ('ex', 'cap', 'ch', 'ic')}
bad = []
for r, a, line in zip(requests, answer['eval'], ours(requests)):
    v = line.split(' ')
    at = v.index('em')
    for unit, x, y in zip(right, [float(v[4])] + [float(x) for x in v[at + 2:at + 5]], a):
        if abs(x - y) < .0032: right[unit] += 1
        else: bad.append([unit, r[0][-24:], r[1:4], round(x, 4), round(y, 4)])
print('units', right, 'of', len(requests))
for b in bad[:int(os.environ.get('SHOW', '12'))]: print('  ', b)
requests = []
names = []
for _ in range(40):
    changes = ';'.join(random.choice(['-', str(random.choice([50, 90, 100, 107, 110, 128.5, 200]))]) for _ in range(4))
    names.append('@' + ROOT + '/fonts/truetype/liberation/' + random.choice(['LiberationSans-Regular.ttf', 'LiberationSerif-Regular.ttf']) + '#' + changes)
# Each page carries the fonts of its requests.
for name in names:
    for _ in range(10): requests.append([name, 400, random.random() < .2, random.choice([10, 13, 13.3333, 16, 17, 20, 24.5]), 'en', '', 'Hello worlds'])
text.CHUNK = 50
compare(requests)
