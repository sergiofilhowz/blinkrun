#!/usr/bin/env python3
"""calls.py FILE.trace REGEX [N]: the first N times a method whose name matches was entered, each with who called it. For KOVA_METHODS,
which writes ART's streaming trace: a thread and method are named in a record of their own, before their first use."""
import re, struct, sys
data = open(sys.argv[1], 'rb').read(); want = re.compile(sys.argv[2]); left = int(sys.argv[3]) if len(sys.argv) > 3 else 5
magic, version, off, start = struct.unpack_from('<4sHHQ', data, 0); size = struct.unpack_from('<H', data, 16)[0]
names, wanted, threads, stacks, o = {}, set(), {}, {}, off
while o + size <= len(data):
    thread, what = struct.unpack_from('<HI', data, o)
    if thread == 0:
        op = data[o + 2]
        if op == 1:
            n = struct.unpack_from('<H', data, o + 3)[0]; p = data[o + 5:o + 5 + n].decode('utf8', 'replace').split('\t'); o += 5 + n
            m = int(p[0], 16); names[m] = p[1].split('.', 2)[-1] + '.' + p[2]
            if want.search(names[m]): wanted.add(m)
        elif op == 2:
            t, n = struct.unpack_from('<HH', data, o + 3); threads[t] = data[o + 7:o + 7 + n].decode('utf8', 'replace'); o += 7 + n
        else: break         # the summary, at the end
        continue
    t = struct.unpack_from('<I', data, o + size - 4)[0]; o += size; s = stacks.setdefault(thread, []); m, act = what & ~3, what & 3
    if act == 0:
        s.append(m)
        if m in wanted:
            print(f'{t / 1000:.1f} ms, {threads.get(thread, thread)}:', ' < '.join(names.get(x, hex(x)) for x in reversed(s[-40:]))[:2600]); left -= 1
            if not left: break
    elif s: s.pop()
