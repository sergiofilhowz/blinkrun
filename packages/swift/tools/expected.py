#!/usr/bin/env python3
"""Scores what our compiler refuses against what Apple's refuses, by the test suite of Swift itself: its files say beside each line
what the compiler has to say of it (`// expected-error {{…}}`).

    tools/expected.py [folder or file...]      as in `Concurrency` or `decl/init`, by default those of FOLDERS

    --check=<binary>    by default kova-out/release/check        --jobs=N          how many at once, by default 4
    --save=<file>       what came of each line, as JSON          --against=<file>  what is better and what is worse than what was saved
    --show=missed,false,words,right   prints those lines         --grep=<text>     only those that were expected with this text in them
    --deep              by folder within folder                  --warnings        prints warnings with --show too

The suite is fetched into ~/.cache/blinkrun/ios/swift-tests/swift (github.com/swiftlang/swift, Apache 2.0), and never into our repository:

    git clone --depth 1 --filter=blob:none --no-checkout --branch swift-6.4.3-RELEASE https://github.com/swiftlang/swift.git swift
    cd swift && git sparse-checkout set --no-cone /test/ /include/swift/AST/*.def /include/swift/Basic/*.def && git checkout

One `RUN:` line with `-verify` is one run: it says the language, the features and which `expected-…` count. An expected line is
  right   we say the same of it, in the same words
  words   we refuse the line, and say something else
  missed  we say nothing
and what we say of any other line is a false alarm. Left out is what nobody can build with Xcode (features of the compiler's own
developers), what needs a module in C or a macro that isn't there, and files that aren't Swift alone.
"""
import concurrent.futures as futures
import json
import os
import re
import shlex
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SUITE = os.path.expanduser(os.environ.get('SWIFT_TESTS', '~/.cache/blinkrun/ios/swift-tests/swift'))
TEST = os.path.join(SUITE, 'test')
FOLDERS = 'Concurrency SILOptimizer decl stmt expr attr Sema Parse Generics type Constraints Availability NameLookup diagnostics'.split()
LIBS = [os.path.join(HERE, '../../../ios/lib'), os.path.join(HERE, '../../../ios/modules')]

WANTED = re.compile(r'expected-((?:[A-Za-z0-9_]+-)*?)(error|warning|note|remark|expansion)(-re)?(?![\w-])\s*(@\S*?(?=\s|\{|$))?\s*((?:\d+|\*)?(?:\s*[-+]\s*(?:\d+|\*)?)?)\s*\{\{')


def features():
    out = {}
    for line in open(os.path.join(SUITE, 'include/swift/Basic/Features.def')):
        m = re.match(r'\s*(\w*)FEATURE\w*\((\w+),\s*(.*)\)', line)
        if m:
            out[m[2]] = 'EXPERIMENTAL' not in m[1] or 'true' in m[3]
    return out


PRODUCED = features()


class Skip(Exception):
    pass


def commands(text):
    """The RUN lines of a file, those that go on joined"""
    out, open_line = [], False
    for m in re.finditer(r'^\s*//\s*RUN:(.*)$', text, re.M):
        line = m[1].strip()
        if open_line:
            out[-1] = out[-1][:-1] + ' ' + line
        else:
            out.append(line)
        open_line = line.endswith('\\')
    for line in out:
        line = re.sub(r'%target-swift-frontend\(mock-sdk:[^)]*\)+', '%target-swift-frontend -mock', line)
        line = re.sub(r'%target-swift-(\w+)\(mock-sdk:[^)]*\)+', r'%target-swift-\1 -mock', line)
        line = re.sub(r'%if\s+\S+\s*%\{(.*?)%\}', r' \1 ', line)
        for part in re.split(r'&&|\|\||;|\|', line):
            try:
                yield shlex.split(part, comments=False)
            except ValueError:
                pass


class Run:
    def __init__(self):
        self.files, self.primary, self.extra = [], [], []
        self.language, self.strict, self.main, self.words, self.library = 5, '', False, [], False
        self.oldest = '13.0'
        self.verify, self.prefixes, self.module, self.emits, self.types_only = False, [''], 'main', '', False

    def options(self):
        out = ['--language=%d' % self.language]
        if self.strict:
            out.append('--strict=' + self.strict)
        if self.main:
            out.append('--main')
        if self.oldest:
            out += ['--system=macOS', '--oldest=' + self.oldest]
        return out + ['--word=' + w for w in self.words]

    def key(self):
        return json.dumps([self.files, self.primary, self.options(), self.library, sorted(self.prefixes), self.types_only])


def read_run(words, here, temp, name):
    """One command as a Run, or None if it is none of the compiler's"""
    i = 0
    while i < len(words) and (words[i] in ('not', 'env', '%empty-directory') or '=' in words[i].split('/')[0] and not words[i].startswith('-')):
        i += 1
    if i >= len(words):
        return None
    tool = words[i]
    if not re.match(r'%(target-)?(swift-frontend|swiftc_driver|target-typecheck-verify-swift|typecheck-verify-swift|swift-emit-\w+|swift-frontend-\w+|build-swift\S*|swift-5\S*|swift-6\S*)', tool):
        return None
    r = Run()
    args = words[i + 1:]
    if 'typecheck-verify' in tool:
        r.verify = r.types_only = True
        args = args + ['%s'] if '%s' not in args else args
    if 'emit-module' in tool:
        r.emits = '?'
    if 'typecheck' in tool:
        r.types_only = True

    def path(x):
        x = x.replace('%s', here).replace('%S', os.path.dirname(here)).replace('%t', temp)
        return os.path.normpath(x)

    k = 0
    emits_sil = False
    while k < len(args):
        a = args[k]
        k += 1

        def value():
            nonlocal k
            k += 1
            return args[k - 1] if k <= len(args) else ''
        if a == '-Xfrontend':
            continue
        if a == '-enable-experimental-flow-sensitive-concurrent-captures':
            raise Skip(a)
        if a in ('-swift-version', '-language-mode'):
            r.language = int(re.match(r'\d+', value() or '5')[0]) if k < len(args) and args[k][:1].isdigit() else value() and 5
        elif a.startswith('-strict-concurrency='):
            r.strict = a.split('=')[1]
        elif a == '-strict-concurrency':
            r.strict = value()
        elif a == '-warn-concurrency':
            r.strict = 'complete'
        elif a in ('-enable-upcoming-feature', '-enable-experimental-feature'):
            w = value()
            known = w.split('=')[0].split(':')[0]
            if not PRODUCED.get(known, True):
                raise Skip('feature ' + known)
            r.words.append(w.replace(':migrate', ''))
        elif a == '-default-isolation' or a.startswith('-default-isolation='):
            r.main = (a.split('=')[1] if '=' in a else value()) == 'MainActor'
        elif a == '-parse-as-library':
            r.library = True
        elif a == '-D':
            r.words.append(value())
        elif a.startswith('-D') and len(a) > 2:
            r.words.append(a[2:])
        elif a == '-verify':
            r.verify = True
        elif a == '-verify-additional-prefix':
            r.prefixes.append(value())
        elif a == '-verify-additional-file':
            r.extra.append(path(value()))
        elif a == '-typecheck':
            r.types_only = True
        elif a in ('-emit-sil', '-emit-ir', '-emit-silgen', '-emit-irgen', '-c', '-emit-assembly', '-emit-module-interface'):
            # `-emit-silgen` ends before anything looks at ways through a body.
            emits_sil = a not in ('-emit-silgen', '-emit-module-interface')
            r.types_only = r.types_only or a == '-emit-silgen'
        elif a == '-emit-module':
            r.emits = r.emits or '?'
        elif a == '-emit-module-path':
            r.emits = os.path.basename(value()).split('.')[0]
        elif a == '-module-name':
            r.module = value()
        elif a == '-o':
            to = value()
            if to.endswith('.swiftmodule') and r.emits == '?':
                r.emits = os.path.basename(to).split('.')[0]
        elif a == '-primary-file':
            r.primary.append(path(value()))
            r.files.append(r.primary[-1])
        elif a in ('-import-objc-header', '-internal-import-bridging-header', '-parse-stdlib', '-cxx-interoperability-mode=default', '-cxx-interoperability-mode', '-enable-experimental-cxx-interop', '-parse-sil',
                   '-application-extension', '-import-underlying-module', '-compile-module-from-interface', '-typecheck-module-from-interface', '-playground', '-debugger-support', '-experimental-lazy-typecheck'):
            raise Skip(a)
        elif a == '-target':
            m = re.search(r'macosx(\d+(?:\.\d+)*)', value())
            r.oldest = m[1] if m else r.oldest
        elif a == '-disable-availability-checking':
            r.oldest = ''
        elif a in ('-I', '-F', '-sdk', '-Xcc', '-Xllvm', '-plugin-path', '-external-plugin-path', '-load-plugin-library', '-load-plugin-executable', '-package-name', '-module-cache-path', '-emit-module-interface-path',
                   '-swift-module-file', '-disable-availability-checking-for', '-define-availability', '-access-notes-path', '-diagnostic-style', '-module-abi-name', '-cas-path', '-serialize-diagnostics-path', '-module-alias', '-target-variant',
                   '-require-explicit-availability-target', '-verify-ignore-prefix', '-min-swift-runtime-version'):
            value()
        elif a.endswith('.swift') or a == '%s':
            r.files.append(path(a))
        elif a.startswith('%') and not a.startswith(('%t', '%S')):
            continue
    if 'emit-sil' in tool or emits_sil:
        r.types_only = '-typecheck' in args or '-emit-silgen' in args
    elif not r.emits and '-typecheck' not in args and 'typecheck' not in tool and 'build-swift' not in tool and '%swift' not in tool:
        r.types_only = True
    if r.emits == '?':
        r.emits = r.module if r.module != 'main' else os.path.basename(r.files[0]).split('.')[0] if r.files else 'main'
    if r.emits and r.module == 'main':
        r.module = r.emits
    return r


def split(text, temp):
    """`//--- name` begins another file."""
    parts = re.split(r'^//--- *(\S+) *$\n?', text, flags=re.M)
    for name, body in zip(parts[1::2], parts[2::2]):
        at = os.path.join(temp, name)
        os.makedirs(os.path.dirname(at), exist_ok=True)
        open(at, 'w').write(body)
    return len(parts) > 1


def expected(path, prefixes):
    """What a file expects: [line, kind, text, is a pattern, least, most]"""
    out = []
    text = open(path, errors='replace').read()
    lines = text.split('\n')
    markers = {m[1]: i + 1 for i, line in enumerate(lines) for m in re.finditer(r'//\s*#([\w-]+)', line)}
    starts, n = [], 0
    for line in lines:
        starts.append(n)
        n += len(line) + 1
    at, line = 0, 0
    while True:
        m = WANTED.search(text, at)
        if not m:
            break
        open_at = m.end()
        braces = 2
        while text[open_at:open_at + 1] == '{' and m[2] != 'expansion':
            braces += 1
            open_at += 1
        # The text may have pairs of braces in it.
        close = text.find('}' * braces, open_at)
        if m[2] == 'expansion':
            depth, j = 1, open_at
            while depth and j < len(text):
                if text.startswith('{{', j):
                    depth += 1
                    j += 2
                elif text.startswith('}}', j):
                    depth -= 1
                    j += 2
                else:
                    j += 1
            at = j
            continue
        if close < 0:
            break
        if m[3]:
            while text[close:].count('}}') and text[open_at:close].count('{{') > text[open_at:close].count('}}'):
                close = text.find('}}', close + 2)
        at = close + braces
        while line + 1 < len(starts) and starts[line + 1] <= m.start():
            line += 1
        prefix = m[1]
        if prefix not in prefixes:
            continue
        where = line + 1
        target = (m[4] or '@')[1:]
        target = re.sub(r':\d+$', '', target)
        if target.startswith('#'):
            where = markers.get(target[1:], 0)
        elif re.fullmatch(r'[+-]\d+', target):
            where += int(target)
        elif target.isdigit():
            where = int(target)
        elif target and not target.startswith(':'):
            continue
        said = text[open_at:close].replace('\\n', '\n')
        count = m[5].replace(' ', '')
        least, most = 1, 1
        if count:
            c = re.fullmatch(r'(\d*)(\*|\+)?(?:-(\d+|\*)?)?', count)
            if count in ('*', '0+'):
                least, most = 0, 99
            elif c and c[1]:
                least = most = int(c[1])
                if c[2] == '+':
                    most = 99
                if c[3]:
                    most = 99 if c[3] == '*' else int(c[3])
        if most:
            out.append([where, m[2], said, bool(m[3]), least, most])
    return out


def matches(want, said):
    if want[3]:
        parts = re.split(r'\{\{(.*?)\}\}', want[2])
        pattern = ''.join(p if i % 2 else re.escape(p) for i, p in enumerate(parts))
        return re.search(pattern, said) is not None
    return want[2] in said


def runs_of(file, temp):
    text = open(file, errors='replace').read()
    if 'expected-' not in text:
        return [], {}
    if re.search(r'//\s*REQUIRES:.*\b(swift_swift_parser|cxx|OS=windows|OS=linux|embedded)', text):
        raise Skip('REQUIRES ' + re.search(r'//\s*REQUIRES:\s*(.*)', text)[1])
    for m in re.finditer(r'//\s*REQUIRES:.*?swift_feature_(\w+)', text):
        if not PRODUCED.get(m[1], True):
            raise Skip('feature ' + m[1])
    split(text, temp)
    modules, out, seen = {}, [], set()
    skipped = None
    for words in commands(text):
        try:
            r = read_run(words, file, temp, '')
        except Skip as why:
            skipped = why
            continue
        if r is None:
            continue
        if r.emits and r.files:
            modules[r.emits] = r
        if r.verify and r.files:
            if r.key() not in seen:
                seen.add(r.key())
                out.append((r, dict(modules)))
    if not out and skipped:
        raise skipped
    return out, modules


IMPORT = re.compile(r'^\s*(?:@\S+\s+)*(?:public |internal |private |fileprivate |package )?import\s+(?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?(\w+)', re.M)
OURS = {'Swift', '_Concurrency', '_StringProcessing', 'Regex'}
for lib in LIBS:
    if os.path.isdir(lib):
        OURS |= set(os.listdir(lib))


def score(check, file):
    """[what came of it, or why it is left out]"""
    rows = []
    with tempfile.TemporaryDirectory() as temp:
        try:
            runs, _ = runs_of(file, temp)
        except Skip as why:
            return file, str(why), []
        name = os.path.relpath(file, TEST)
        for r, modules in runs:
            args, wanted, missing = [], [], None
            def add(m, last):
                nonlocal missing
                for path in m.files:
                    if not os.path.exists(path):
                        missing = 'no ' + os.path.basename(path)
                        return
                    for one in IMPORT.findall(open(path, errors='replace').read()):
                        if one in modules and one != m.module and one not in wanted and modules[one] is not m:
                            wanted.append(one)
                            add(modules[one], False)
                        elif one not in OURS and one not in modules and one != m.module:
                            missing = missing or 'module ' + one
                args.extend(['--in=' + (m.module if m.emits or not last else m.module)] + m.options())
                if len(m.files) == 1 and not m.library and last or any(f.endswith('/main.swift') for f in m.files):
                    args.append('--script')
                    m.files.sort(key=lambda f: f.endswith('/main.swift'))
                args.extend(m.files)
            add(r, True)
            if missing:
                rows.append([name, 0, 'skip', missing, '', r.language])
                continue
            try:
                p = subprocess.run([check] + ['--lib=' + lib for lib in LIBS] + ['--raw', '--warnings'] + args, capture_output=True, text=True, timeout=30, errors='replace')
            except subprocess.TimeoutExpired:
                rows.append([name, 0, 'broken', 'too slow', '', r.language])
                continue
            if 'bodies' not in p.stdout:
                rows.append([name, 0, 'broken', (p.stderr or p.stdout)[-300:], '', r.language])
                continue
            looked = (r.primary or r.files) + [f for f in r.extra if os.path.exists(f)]
            said = {}
            for line in p.stdout.split('\n'):
                m = re.match(r'(.*?):(\d+):\d+: (late )?(error|warning): (.*)', line)
                if m and m[1] in looked:
                    if m[3] and r.types_only:
                        continue
                    said.setdefault((m[1], int(m[2])), []).append([m[4], m[5], bool(m[3])])
                elif m is None and ': ' in line and 'bodies' not in line:
                    said.setdefault((r.files[-1], 0), []).append(['error', line, False])
            early = False
            pairs = []
            for path in looked:
                want = [w for w in expected(path, r.prefixes) if w[1] in ('error', 'warning')]
                label = name if path == file else name + ':' + os.path.relpath(path, temp if path.startswith(temp) else TEST)
                # Same words first, then the same line
                for w in want:
                    here = said.get((path, w[0]), [])
                    left = w[5]
                    for s in [s for s in here if s[0] == w[1] and matches(w, s[1])][:left]:
                        here.remove(s)
                        pairs.append([label, w[0], 'right', w[2], s[1], w[1], s[2]])
                        left -= 1
                        w[4] -= 1
                    w[5] = left
                for w in want:
                    here = said.get((path, w[0]), [])
                    while w[4] > 0:
                        w[4] -= 1
                        s = next((s for s in here if s[0] == w[1]), None)
                        if s:
                            here.remove(s)
                            pairs.append([label, w[0], 'words', w[2], s[1], w[1], s[2]])
                        else:
                            pairs.append([label, w[0], 'missed', w[2], '', w[1], False])
                for w in want:
                    # A line that is refused once more than expected, in words of our own, is no false alarm.
                    here = said.get((path, w[0]), [])
                    said[(path, w[0])] = [s for s in here if s[0] != w[1] or s[0] == 'warning']
                early = early or any(p[2] in ('right', 'words') and p[5] == 'error' and not p[6] for p in pairs) or any(p[2] == 'missed' and p[5] == 'error' for p in pairs)
                for (at, line), here in said.items():
                    if at == path:
                        for s in here:
                            # What is found late isn't told by Apple's where something else is wrong.
                            if not (s[2] and early):
                                pairs.append([label, line, 'false', '', s[1], s[0], s[2]])
            rows.extend([p[0], p[1], p[2], p[3], p[4], r.language, p[5]] for p in pairs)
            rows.append([name, 0, 'run', '', '', r.language])
    return file, None, rows


def main():
    options = dict(a[2:].split('=', 1) if '=' in a else (a[2:], '1') for a in sys.argv[1:] if a.startswith('--'))
    wanted = [a for a in sys.argv[1:] if not a.startswith('--')] or FOLDERS
    check = os.path.abspath(options.get('check', os.path.join(HERE, '../kova-out/release/check')))
    files = []
    for w in wanted:
        at = os.path.join(TEST, w)
        if os.path.isfile(at):
            files.append(at)
        for folder, _, names in os.walk(at):
            files += [os.path.join(folder, n) for n in names if n.endswith('.swift') and '/Inputs' not in folder]
    rows, skipped = [], {}
    with futures.ThreadPoolExecutor(int(options.get('jobs', 4))) as pool:
        for file, why, out in pool.map(lambda f: score(check, f), sorted(files)):
            if why:
                skipped[os.path.relpath(file, TEST)] = why
            rows += out
    rows.sort(key=lambda r: (r[0], r[1]))
    depth = 2 if 'deep' in options else 1
    table = {}
    for r in rows:
        folder = '/'.join(r[0].split('/')[:-1][:depth]) or r[0]
        t = table.setdefault(folder, {})
        kind = r[2] if r[2] in ('run', 'skip', 'broken') else r[6] + ' ' + r[2]
        t[kind] = t.get(kind, 0) + 1
    columns = ['run', 'error right', 'error words', 'error missed', 'error false', 'warning right', 'warning words', 'warning missed', 'warning false', 'skip', 'broken']
    print('%-28s' % '' + ''.join('%9s' % c.split()[0].replace('warning', 'warn.') for c in columns))
    print('%-28s' % 'folder' + ''.join('%9s' % (c.split() + [''])[1] for c in columns))
    total = {}
    for folder in sorted(table):
        print('%-28s' % folder + ''.join('%9d' % table[folder].get(c, 0) for c in columns))
        for c in columns:
            total[c] = total.get(c, 0) + table[folder].get(c, 0)
    print('%-28s' % 'all' + ''.join('%9d' % total.get(c, 0) for c in columns))
    print('%d files left out' % len(skipped))
    if 'skipped' in options:
        for name, why in sorted(skipped.items()):
            print('  %s: %s' % (name, why))
        for r in rows:
            if r[2] in ('skip', 'broken'):
                print('  %s: %s %s' % (r[0], r[2], r[3]))
    shown = options.get('show', '').split(',')
    for r in rows:
        if r[2] in shown and ('warnings' in options or r[6:7] != ['warning']) and options.get('grep', '') in r[3] + r[4]:
            print('%s:%d: %s %s [%s] %s' % (r[0], r[1], r[2], r[6], r[3], r[4]))
    if 'save' in options:
        json.dump(rows, open(options['save'], 'w'))
    if 'against' in options:
        def good(all_rows):
            out = {}
            for r in all_rows:
                if r[2] in ('right', 'words', 'missed', 'false'):
                    out.setdefault((r[0], r[1], r[5], r[6], r[3]), []).append(r[2] + ((' ' + r[4]) if r[2] != 'missed' else ''))
            return out
        files = {r[0] for r in rows}
        before, after = good(r for r in json.load(open(options['against'])) if r[0] in files), good(rows)
        for key in sorted(set(before) | set(after)):
            a, b = sorted(before.get(key, [])), sorted(after.get(key, []))
            if a != b:
                print('%s:%d (Swift %d): %s [%s]\n      before %s\n      now    %s' % (*key, a, b))


main()
