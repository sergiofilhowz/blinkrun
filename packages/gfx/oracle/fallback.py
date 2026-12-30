#!/usr/bin/env python3
"""Text no single font has: scripts, symbols, emoji, spacing and features. python3 oracle/fallback.py [seed]
Text right to left is measured alone: Chromium adds up the widths of runs of each direction, which is layout's work."""
import random, sys
from text import compare
random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
words = ('Hello world affine 漢字 仮名交じり カタカナ 한국어 中文字符 สวัสดี สำนัก Привет Ελλάδα → ✓ ★ ☎ ① ½ ≤ ∑ √ ⌘ ⏎ ␣ '
  '😀 👨‍👩‍👧 🇧🇷 👍🏽 ❤️ ☀ ☀️ 1️⃣ 🏳️‍🌈 ✅ ⚠ ⚠️ • · … “quoted” ‘it’s’ é e\u0301 ñ n\u0303 Å x\u0301 ქართული Հայերեն ℃ № ™ © ® ━ │ ■ ▲ ◆ '
  '♠ ♥ 𝒜 𝔘 𝟙 \u00ad soft\u00adhyphen a\u200bb zero\u200djoin a\u00a0b ﬁ ﬀ ǆ ĳ').split(' ')
families = ['Arial', 'serif', 'monospace', 'system-ui', 'Liberation Mono', 'FreeSans', 'Nope', 'WenQuanYi Zen Hei']
requests = []
for _ in range(3000):
    size = random.choice([10, 11, 12, 12.5, 13, 13.3333, 14, 15, 16, 17, 18, 19.2, 20, 24, 28.8, 32, 40, round(random.uniform(10, 40), 3)])
    text = ' '.join(random.choice(words) for _ in range(random.randint(1, 3)))
    options = random.choice(['', '', '', 'ls=1', 'ls=-0.5', 'ws=4', 'kern=0', 'liga=0', 'ls=0.7 ws=2'])
    if random.random() < .15:
        text, options = ' '.join(random.choice(['سلام', 'العربية', 'שלום', 'مرحبا', 'كتاب', 'بُنِيَ', 'שָׁלוֹם']) for _ in range(random.randint(1, 3))), random.choice(['', 'ls=1'])
    requests.append([random.choice(families), random.choice([400, 400, 500, 600, 700]), random.random() < .2, size, random.choice(['', 'en', 'en', 'ja', 'zh-CN', 'ar']), options, text])
compare(requests, 24)
