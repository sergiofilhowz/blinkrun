#!/usr/bin/env python3
"""same.py ROUND... [--known LIST]: whether rounds of tools/suite.py gave the same results, test by test, and whether what fails is
what is known to fail. A line of the list: Class.test, or a whole Class, then why. Exits with 1 when a round differs, something new fails, or something known passes."""
import json, sys
args = sys.argv[1:]; known = None
if '--known' in args:
    i = args.index('--known'); known = {l.split()[0] for l in open(args[i + 1]) if l.strip() and l[0] != '#'}; del args[i:i + 2]
rounds = []
for r in args:
    k = json.load(open(r + '/results.json')); rounds.append({f'{c}.{t}': v for c, x in k.items() for t, v in x['tests'].items()})
bad = 0
for t in sorted(set().union(*rounds)):
    v = [r.get(t, '-') for r in rounds]
    if len(set(v)) > 1: bad += 1; print('changes ', t, ' '.join(v))
if known is not None:
    fails = {t for r in rounds for t, v in r.items() if v not in ('pass', 'skipped', 'ignored')}; ran = set().union(*rounds)
    for t in sorted(t for t in fails - known if t.rsplit('.', 1)[0] not in known): bad += 1; print('new     ', t)
    for t in sorted((known - fails) & ran): bad += 1; print('passes  ', t)
n = [sum(v in w for v in rounds[0].values()) for w in (('pass',), ('skipped', 'ignored'))]
print(f'{len(rounds)} rounds, {len(rounds[0])} tests: {n[0]} pass, {n[1]} skipped, {len(rounds[0]) - sum(n)} failed in the first; {bad} differences')
sys.exit(bad > 0)
