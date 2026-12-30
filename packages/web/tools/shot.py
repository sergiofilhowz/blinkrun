#!/usr/bin/env python3
"""Has Chromium take the screenshots of `pages/shots`: NAME.png beside NAME.html, taken as its `<!-- shot {...} -->` says.

    tools/shot.py NAME ...      only these; all without arguments
"""
import glob, json, os, re, subprocess, sys

WEB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(WEB))
SHOTS = f'{WEB}/pages/shots'

names = sys.argv[1:] or sorted(os.path.basename(path)[:-5] for path in glob.glob(f'{SHOTS}/*.html'))
jobs = []
for name in names:
    html = open(f'{SHOTS}/{name}.html').read()
    found = re.search(r'<!-- shot (\{.*?\}) -->', html)
    options = json.loads(found[1]) if found else {}
    shot = {'scale': options.get('pixels', 'device'), 'omitBackground': options.get('transparent', False),
            'caret': 'initial' if options.get('caret') else 'hide'}
    if 'clip' in options:
        shot['clip'] = options['clip']
    jobs.append({
        'html': html, 'origin': 'http://localhost:5200', 'files': f'{WEB}/pages/files', 'png': f'{SHOTS}/{name}.png',
        'width': options.get('width', 300), 'height': options.get('height', 200), 'scale': options.get('scale', 1),
        'dark': options.get('dark', False), 'fullPage': options.get('fullPage', False), 'shot': shot, 'wait': 100,
    })
done = subprocess.run([f'{ROOT}/tools/oracle/oracle.sh'], input='\n'.join(map(json.dumps, jobs)) + '\n',
                      capture_output=True, text=True, env={**os.environ, 'ORACLE_DIR': WEB})
for name, line in zip(names, done.stdout.splitlines()):
    if json.loads(line)['errors']:
        print(name, json.loads(line)['errors'], file=sys.stderr)
