#!/usr/bin/env python3
"""Small capitals, which most fonts leave to the browser: python3 oracle/caps.py [seed]"""
import random, sys
from text import compare
random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
words = 'Hello world AVATAR Wave straße ﬁn ŉ é ã Ç ş 123 (a) a-b aB Tomorrow, e\u0301a ⅷ ⓐ αβγ Ωμέγα Привет мир 漢字 ab → 😀 ı İ ǆ To Ty'.split(' ')
requests = []
for _ in range(1500):
    size = random.choice([10, 11, 12, 13, 13.3333, 14, 15, 16, 17, 18, 20, 24, 32, 40, round(random.uniform(10, 40), 3)])
    options = random.choice(['smcp=1', 'smcp=1', 'smcp=1 c2sc=1', 'smcp=1 ls=1', 'smcp=1 ws=4'])
    requests.append([random.choice(['Arial', 'serif', 'monospace', 'system-ui', 'FreeSerif', 'FreeSans', 'Nope']), random.choice([400, 700]), random.random() < .2, size, 'en', options, ' '.join(random.choice(words) for _ in range(random.randint(1, 4)))])
compare(requests, 16)
