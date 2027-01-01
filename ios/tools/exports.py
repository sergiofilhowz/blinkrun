#!/usr/bin/env python3
"""Looks whether a file that imports one of our modules alone can name all that it can name at Apple's (exports.txt).

  ios/tools/exports.py [--more] [module...]

A type that none of our modules has yet, and a module that we don't have, are left out. --more names what ours gives on
beyond Apple's: that breaks nothing, as the names of a module that a file imports itself go first. SWIFT=<folder of `check`>,
by default packages/swift/kova-out/release."""
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
TREES = [f'{ROOT}/ios/lib', f'{ROOT}/ios/modules']
# Foundation is over Dispatch and has NSObject, which at Apple's is in a module under both.
KNOWN = {('Dispatch', 'NSObject')}
# What the library itself is made of, which Apple's has elsewhere.
OWN = {'Native', 'Builtin', '__C', 'C', 'tools', 'Swift'}


def table():
    out, now, seen = {}, None, True
    for line in open(f'{ROOT}/ios/tools/exports.txt'):
        if line.startswith('#'):
            continue
        words = line.split()
        if not line.startswith(' '):
            now, seen = out.setdefault(words.pop(0)[:-1], ([], [])), True
        elif words[0] == 'not:':
            words.pop(0)
            seen = False
        now[0 if seen else 1].extend(words)
    return out


def ours():
    """Our modules, and the types that they declare."""
    modules, types = set(), set()
    for tree in TREES:
        for name in os.listdir(tree):
            if not os.path.isdir(f'{tree}/{name}') or name in OWN:
                continue
            modules.add(name)
            for folder, inner, files in os.walk(f'{tree}/{name}'):
                inner[:] = [x for x in inner if x != 'Tests']
                for file in files:
                    if file.endswith('.swift'):
                        text = open(f'{folder}/{file}').read()
                        types.update(re.findall(r'^\s*(?:@\w+(?:\([^)]*\))? )*(?:public|open) (?:\w+ )*?(?:class|struct|enum|actor|protocol|typealias) (\w+)', text, re.M))
    return modules, types


def main():
    words = [x for x in sys.argv[1:] if x != '--more']
    modules, types = ours()
    asked = {m: (a, b) for m, (a, b) in table().items() if m in modules and (not words or m in words)}
    with tempfile.TemporaryDirectory() as folder:
        where = {}
        for m, (a, b) in asked.items():
            lines = [f'import {m}'] + [f'private func a{i}(_: borrowing {"any " if x in PROTOCOLS else ""}{x}{OF.get(x, "")}) {{}}' for i, x in enumerate(a + b) if x in types]
            where[m] = [''] + [x for x in a + b if x in types]
            with open(f'{folder}/{m}.swift', 'w') as out:
                out.write('\n'.join(lines) + '\n')
        check = os.environ.get('SWIFT', f'{ROOT}/packages/swift/kova-out/release')
        said = subprocess.run([f'{check}/check', *(f'--lib={x}' for x in TREES), *(f'{folder}/{m}.swift' for m in asked)], capture_output=True, text=True).stdout
    if not re.search(r'^\d+ files, ', said, re.M):
        sys.exit(said[-2000:] or 'check said nothing')
    lacks = {m: set() for m in asked}
    for m, line, text in re.findall(r'(\w+)\.swift:(\d+):\d+: (.*)', said):
        if m in lacks and 1 < int(line) <= len(where[m]):
            lacks[m].add(where[m][int(line) - 1])
        else:
            print(f'{m}: {text}')
    bad = 0
    for m, (a, b) in asked.items():
        short = [x for x in a if x in lacks[m] and (m, x) not in KNOWN]
        bad += len(short)
        if short:
            print(f'{m} lacks: {" ".join(short)}')
        more = [x for x in b if x in where[m] and x not in lacks[m]]
        if '--more' in sys.argv and more:
            print(f'{m} has more: {" ".join(more)}')
    print(f'{len(asked)} modules, {sum(len(x) - 1 for x in where.values())} names, {bad} lacking')
    sys.exit(bad > 0)


PROTOCOLS = {'View', 'Publisher', 'ObservableObject', 'Observable', 'Transferable', 'PersistentModel', 'Cancellable', 'ConnectablePublisher', 'Scheduler', 'Subject', 'Subscriber', 'Subscription', 'TopLevelEncoder'}
OF = {x: '<Int>' for x in ('Binding', 'Published', 'Just', 'Mutex', 'Regex')} | {x: '<Int, Never>' for x in ('PassthroughSubject', 'AnyPublisher', 'CurrentValueSubject', 'Future', 'Record')}
main()
