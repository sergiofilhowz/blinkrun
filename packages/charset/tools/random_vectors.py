#!/usr/bin/env python3
"""Writes src/testdata/random.txt: what Chromium (tools/oracle) makes of random bytes, well and badly formed."""
import json, os, random, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get('BLINKRUN', HERE + '/../../..')
random.seed(7)
LABELS = ['utf-8', 'utf-16le', 'utf-16be', 'iso-2022-jp', 'euc-jp', 'shift_jis', 'euc-kr', 'big5', 'gbk', 'gb18030',
          'windows-1253', 'x-user-defined']
SPECIAL = {
    'utf-8': [0xe2, 0x82, 0xac, 0xf0, 0x9f, 0x98, 0x80, 0xed, 0xa0, 0xef, 0xbb, 0xbf, 0xf4, 0x90, 0x41],
    'utf-16le': [0xd8, 0xdc, 0x00, 0x3d, 0xff, 0xfe, 0x41], 'utf-16be': [0xd8, 0xdc, 0x00, 0x3d, 0xff, 0xfe, 0x41],
    'iso-2022-jp': [0x1b, 0x1b, 0x24, 0x28, 0x42, 0x4a, 0x49, 0x40, 0x5c, 0x7e, 0x0e, 0x30, 0x80],
    'gb18030': [0x81, 0x30, 0x84, 0x31, 0xa4, 0x37, 0x90, 0xe3, 0x32, 0x9a, 0x35, 0xff, 0x80],
    'euc-jp': [0x8e, 0x8f, 0xa4, 0xb0, 0xa1, 0x41, 0xff],
}
cases = []
for label in LABELS:
    for i in range(150):
        n = random.randint(1, 9)
        data = [random.choice(SPECIAL[label]) if label in SPECIAL and random.random() < .7 else random.randint(0, 255)
                for _ in range(n)]
        if label == 'iso-2022-jp' and i % 2:
            data = random.choice([[0x1b, 0x24, 0x42], [0x1b, 0x28, 0x49], [0x1b, 0x28, 0x4a]]) + data
        cases.append([label, data])
js = '''(%s).map(([l,b])=>{const h=x=>[...new Uint8Array(x)].map(v=>v.toString(16).padStart(2,'0')).join('');
const d=new Uint8Array(b);let ok=1;try{new TextDecoder(l,{fatal:true}).decode(d)}catch{ok=0}
return [l,h(d),h(new TextEncoder().encode(new TextDecoder(l).decode(d))),ok].join(' ')})''' % json.dumps(cases)
r = subprocess.run([ROOT + '/tools/oracle/oracle.sh'], input=json.dumps({'html': 'x', 'eval': js}) + '\n',
                   capture_output=True, text=True, check=True)
lines = json.loads([l for l in r.stdout.splitlines() if l.strip()][0])['eval']
os.makedirs(HERE + '/../src/testdata', exist_ok=True)
open(HERE + '/../src/testdata/random.txt', 'w').write('\n'.join(lines) + '\n')
print(len(lines))
