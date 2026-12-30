#!/usr/bin/env python3
"""Texts in fonts of a page: python3 oracle/web.py font.woff2 [variable] [seed]"""
import random, sys
import text
from text import compare
path = '@' + sys.argv[1]
if 'variable' in sys.argv: text.VARIABLE.add(path)
random.seed(int(sys.argv[-1]) if sys.argv[-1].isdigit() else 1)
words = 'Hamburgefonstiv AVATAR WAVE To Te Ty office affine fjord fly Tomorrow. Yes, we “can” — 1,234.50 € (x) [y] {z} LTD P. A. v. w. Wow! => != === file:// \'quote\' ação não José über Zürich naïve 漢字 ✓ → 😀'.split(' ')
requests = []
for _ in range(1500):
    size = random.choice([10, 11, 12, 12.5, 13, 13.3333, 14, 15, 16, 17, 18, 19.2, 20, 24, 28.8, 32, 40, round(random.uniform(10, 40), 3)])
    options = random.choice(['', '', '', 'ls=1', 'ls=-0.3', 'ws=4', 'kern=0', 'liga=0', 'calt=0', 'tnum=1', 'ss01=1', 'zero=1'])
    requests.append([random.choice([path, path + ',monospace']), random.choice([400, 400, 500, 600, 700, 350]), random.random() < .2, size, 'en', options, ' '.join(random.choice(words) for _ in range(random.randint(1, 4)))])
compare(requests, 16)
