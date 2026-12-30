#!/usr/bin/env python3
"""Writes src/testdata/texts.txt, the texts of `text.test.kova` with the sizes Chromium gives them:
python3 oracle/sentences.py"""
import random
import text
from text import PACKAGE, ROOT, chromium

random.seed(5)
PAGE = '@' + PACKAGE + '/src/testdata/page.woff2'
FREE = '@' + ROOT + '/fonts/truetype/freefont/FreeSans.ttf'
MONO = '@' + ROOT + '/fonts/truetype/liberation/LiberationMono-Regular.ttf'
LOMA = '@' + ROOT + '/fonts/opentype/tlwg/Loma.otf'
text.VARIABLE.add(PAGE)
SIZES = [10, 11, 12, 13, 13.3333, 14, 15, 16, 17, 18, 20, 24, 32, 40]
LATIN = 'Hamburgefonstiv AVATAR To Te office affine fjord fly Tomorrow. Yes, “can” — 1,234.50 € (x) ação José naïve Привет Ελλάδα'.split(' ')
rows = []

def add(count, families, pieces, options=('',), weights=(400,), lang='en', least=1, most=3):
    for _ in range(count):
        words = ' '.join(random.choice(pieces) for _ in range(random.randint(least, most)))
        rows.append([random.choice(families), random.choice(weights), random.random() < .15, random.choice(SIZES), lang, random.choice(options), words])

add(70, ['Arial', 'serif', 'monospace', 'system-ui', 'FreeSans', 'FreeSerif', 'Loma', 'Nope'], LATIN, weights=(400, 500, 600, 700))
add(40, ['Arial', 'serif'], LATIN, ['ls=1', 'ls=-0.3', 'ws=4', 'kern=0', 'liga=0', 'ls=0.5 ws=2'])
add(40, ['Arial', 'serif', 'monospace', 'FreeSerif'], ['Hello', 'straße', 'ﬁn', 'é', '123', '(a)', 'aB', 'αβγ', 'Привет'], ['smcp=1', 'smcp=1 c2sc=1', 'smcp=1 ls=1'], (400, 700))
add(40, ['Arial', 'monospace'], ['😀', '👨‍👩‍👧', '👍🏽', '☝🏽', '⛹🏻‍♀️', '🇧🇷', '1️⃣', '❤️', '❤', '☎︎', '🏴󠁧󠁢󠁥󠁮󠁧󠁿', 'a'])
add(30, ['Arial', 'monospace', 'serif', 'system-ui'], [a + b + 'AM' for a in '1x' for b in '\u2002\u2003\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000\u00a0\u200b'], most=1)
add(30, ['Arial', 'serif', 'sans-serif'], ['日本語', '漢字かな', '中文、', '「x」', '한국어', '✓', '→', '∑'])
add(30, ['Arial', 'FreeSans', 'FreeSerif'], ['سلام', 'لا', 'مرحبا', 'بِسْمِ', 'عالم'], ['rtl'])
add(20, ['Arial', 'FreeSans'], ['שלום', 'עולם', 'אבּג'], ['rtl'])
add(20, ['Arial', 'Loma'], ['สวัสดี', 'ภาษาไทย', 'น้ำ', 'e\u0301a', 'a\u0308\u0301'])
add(40, [PAGE, PAGE + ',monospace'], ['AVATAR', 'To', 'Te', 'Two', 'mint,', '1,234.50', 'ãe', 'Vendor'], ['', '', 'ls=0.2', 'kern=0', 'tnum=1'], (100, 350, 400, 500, 650, 900))
add(40, [FREE, MONO, LOMA], LATIN[:12])

out = []
# The height of a line of the first font alone: with others in it the line is higher, which is for `layout` to see to.
plain = [r[:6] + ['T'] for r in rows]
for r, (width, height, _), (_, _, line) in zip(rows, chromium(rows), chromium(plain)):
    names = r[0].replace(PAGE, '@testdata/page.woff2').replace(ROOT + '/fonts', '../../../fonts')
    assert not any('|' in str(v) for v in r)
    out.append('|'.join([names, str(r[1]), str(int(r[2])), repr(r[3]), r[5], repr(width), repr(height), repr(line), r[6]]))
open(PACKAGE + '/src/testdata/texts.txt', 'w').write('\n'.join(out) + '\n')
print(len(out), 'texts')
if __name__ == '__main__':
    text.compare(rows, 30)
