#!/usr/bin/env python3
"""hang.py OUT: where each class that was cut stood."""
import glob, os, re, sys
for f in sorted(glob.glob(sys.argv[1] + '/*.txt')):
    s = open(f, errors='replace').read()
    if '\nstack ' not in s: continue
    last = re.findall(r'^INSTRUMENTATION_STATUS: test=(.*)$', s, re.M); print('==', os.path.basename(f)[:-4].split('.')[-1], last[-1] if last else '')
    for name in ('Instr:', 'main'):
        m = re.search(r'^stack ' + name + r'.*\n((?:    .*\n)*)', s, re.M)
        if not m: continue
        l = [x.strip() for x in m[1].split('\n')]; keep = l[:3] if name == 'main' else l[:1]; keep += [x for x in l if 'compose.ui.test' in x or not re.match(r'(android|androidx|java|javax|jdk|kotlin|kotlinx|sun|libcore|dalvik|com\.android|org\.junit|kova)\.', x)][:4]
        print('  ', name, ' < '.join(re.sub(r'^.*?([\w$]+\.[\w$<>]+)\((.*)\)$', r'\1:\2', x) for x in keep)[:420])
