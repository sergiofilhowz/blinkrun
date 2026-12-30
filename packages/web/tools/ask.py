#!/usr/bin/env python3
"""Writes down what Chromium answers to the scripts of `pages/`: NAME.txt beside NAME.js.

    tools/ask.py graphics/fonts ...      only these; all without arguments
    tools/ask.py --show script.js        prints the answers instead
"""
import glob, json, os, subprocess, sys

WEB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(WEB))


def ask(scripts):
    jobs = [{
        'html': '<!doctype html><p>x', 'origin': 'http://localhost:5200', 'files': f'{WEB}/pages/files',
        'eval': f'(async () => ({open(script).read().strip()}))()',
    } for script in scripts]
    done = subprocess.run([f'{ROOT}/tools/oracle/oracle.sh'], input='\n'.join(map(json.dumps, jobs)) + '\n',
                          capture_output=True, text=True, env={**os.environ, 'ORACLE_DIR': WEB})
    for script, line in zip(scripts, done.stdout.splitlines()):
        answer = json.loads(line)
        found = answer.get('eval')
        if found is None:
            print(script, answer['errors'], file=sys.stderr)
            continue
        text = ''
        for name, value in found.items():
            shown = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False, separators=(',', ':'))
            text += f'{json.dumps(name, ensure_ascii=False)[1:-1]}\t{json.dumps(shown, ensure_ascii=False)[1:-1]}\n'
        yield script, text


if __name__ == '__main__':
    args = sys.argv[1:]
    show = args[:1] == ['--show']
    if show:
        scripts = args[1:]
    else:
        scripts = [f'{WEB}/pages/{name}.js' for name in args] or sorted(glob.glob(f'{WEB}/pages/**/*.js', recursive=True))
        scripts = [script for script in scripts if '/files/' not in script]
    for script, text in ask(scripts):
        if show:
            print(text, end='')
        else:
            open(script[:-3] + '.txt', 'w').write(text)
