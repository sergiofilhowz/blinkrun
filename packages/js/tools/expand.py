#!/usr/bin/env python3
"""Writes src/interpret.kova and src/plain.kova from those in tools: python3 tools/expand.py

Kova stops putting functions into their caller once the caller has grown to some size, and
`Vm.execute` is far beyond it: the one-line helpers that take instructions apart and reach the heap
stay calls. Here they are put in as text. Measured with Kova 0.3.2 over bench/kernels.js: both files
as they are in tools are 2.35 times slower, `Vm.execute` alone 9 % (`make_closure` 77 %). Edit the
files in tools, run this, and commit both; a test compares the hashes in the first lines.
"""
import hashlib, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, '..', 'src')
# The function of each file in which helpers are put in.
FILES = {'interpret.kova': '->execute(host', 'plain.kova': '->run_plain('}

# Each must say what the function of that name does.
HELPERS = {
    'rd': lambda p, i: f'ptr::read(ptr::add({p}, usize({i})))',
    'wr': lambda p, i, v: f'ptr::write(ptr::add({p}, usize({i})), {v})',
    'ra': lambda i: f'(u32.wrap({i} >> 16) & 0xFFFF)',
    'rb': lambda i: f'(u32.wrap({i} >> 32) & 0xFFFF)',
    'rc': lambda i: f'u32.wrap({i} >> 48)',
    'rx': lambda i: f'(u32.wrap({i} >> 8) & 0xFF)',
    'rp': lambda i: f'(u32.wrap({i} >> 8) & 0xFFF)',
    'rq': lambda i: f'(u32.wrap({i} >> 20) & 0xFFF)',
    'low': lambda w: f'u32.wrap({w})',
    'high': lambda w: f'u32.wrap(({w}) >> 32)',
    'kind_of': lambda w: f'u8.wrap({w})',
    'both_int': lambda a, b: f'(({a} >> 48) == TAG_INT && ({b} >> 48) == TAG_INT)',
    'both_number': lambda a, b: f'({a} < BITS_UNDEFINED && {b} < BITS_UNDEFINED)',
    'int_of': lambda a: f'i64(i32.wrap({a}))',
    'bool_bits': lambda b: f'(BITS_FALSE + u64({b}))',
    # Those of plain.kova.
    'xa': lambda i: f'usize.wrap(({i} >> 16) & 0xFFFF)',
    'xb': lambda i: f'usize.wrap(({i} >> 32) & 0xFFFF)',
    'xc': lambda i: f'usize.wrap({i} >> 48)',
    'xp': lambda i: f'usize.wrap(({i} >> 8) & 0xFFF)',
    'xq': lambda i: f'usize.wrap(({i} >> 20) & 0xFFF)',
    'way': lambda i: f'usize.wrap(i64.wrap({i}) >> 32)',
    'peek': lambda p, n: f'ptr::read(ptr::add({p}, {n}))',
    'poke': lambda p, n, v: f'ptr::write(ptr::add({p}, {n}), {v})',
    'low_cell': lambda h, w: f'ptr::add({h}, usize.wrap(({w}) & 0xFFFF_FFFF))',
    'known_read': lambda t, a, b: (
        f'ptr::add({t}, usize.wrap((((({a}) ^ ({b} *% 31)) *% 0x9E37_79B1) & 0xFFFF_FFFF) >> 22) *% 3)'
    ),
    'high_cell': lambda h, w: f'ptr::add({h}, usize.wrap(({w}) >> 32))',
}
CALL = re.compile(r'(?<![\w.:>])(' + '|'.join(HELPERS) + r')\(')


def arguments(text, at):
    """The arguments of a call whose `(` ends before `at`, and where the call ends."""
    depth, out, start = 0, [], at
    while True:
        c = text[at]
        if c in '([{':
            depth += 1
        elif c in ')]}':
            if depth == 0:
                last = text[start:at].strip()
                return out + [last] * (last != ''), at + 1
            depth -= 1
        elif c == ',' and depth == 0:
            out.append(text[start:at].strip())
            start = at + 1
        at += 1


def expand(text):
    out, at = '', 0
    while m := CALL.search(text, at):
        given, end = arguments(text, m.end())
        out += text[at:m.start()] + HELPERS[m.group(1)](*[expand(x) for x in given])
        at = end
    return out + text[at:]


def without_unused(text, name):
    """Leaves out the helpers that nothing calls any more."""
    others = ''.join(
        open(os.path.join(SOURCES, f)).read()
        for f in os.listdir(SOURCES)
        if f.endswith('.kova') and f != name
    )
    for helper in HELPERS:
        found = re.search(r'(?:^//[^\n]*\n)*^fn ' + helper + r'\(.*?^}\n\n', text, re.M | re.S)
        if found:
            rest = text[:found.start()] + text[found.end():]
            if not re.search(r'(?<![\w.])' + helper + r'\(', rest + others):
                text = rest
    return text


def digest(text):
    return hashlib.sha256(text.encode()).hexdigest()


def main():
    sources = {name: open(os.path.join(HERE, name)).read() for name in FILES}
    for name, source in sources.items():
        begin = source.rindex('\nfn ', 0, source.index(FILES[name]))
        end = source.index('\n}\n', begin) + 3
        made = without_unused(source[:begin] + expand(source[begin:end]) + source[end:], name)
        if name == 'plain.kova':
            made += plain_table(source[begin:end])
        open(os.path.join(SOURCES, name), 'w').write(made)
    # The formatter breaks the lines that grew.
    check = subprocess.run(['kova', 'check'], cwd=os.path.join(HERE, '..'), capture_output=True, text=True)
    if check.returncode != 0:
        sys.exit(check.stdout + check.stderr)
    for name, source in sources.items():
        made = open(os.path.join(SOURCES, name)).read()
        head = (
            f'// Written by tools/expand.py from tools/{name}: edit that one.\n'
            f'// - source {digest(source)}\n'
            f'// - text {digest(made)}\n'
        )
        open(os.path.join(SOURCES, name), 'w').write(head + made)
    write_version(''.join(sources.values()))


def plain_table(text):
    """Which instructions run_plain has: a table by their number."""
    ours = open(os.path.join(SOURCES, 'opcodes.kova')).read()
    numbers = {name: int(n) for name, n in re.findall(r'^const (OP_[A-Z_0-9]+): u8 = (\d+)$', ours, re.M)}
    plain = {
        numbers[name]
        for arm in re.findall(r'^ {12}(OP_[A-Z_0-9, ]+) => ', text, re.M)
        for name in arm.split(', ')
    }
    rows = ''.join(f'    {"true" if n in plain else "false"},\n' for n in range(256))
    return f'\n// Which instructions `run_plain` knows.\nconst IS_PLAIN: [256]bool = [\n{rows}]\n'


def write_version(interpreter):
    """Code that a cache holds runs only on the version that wrote it: this is its mark."""
    folder = os.path.join(HERE, '..', 'src', 'syntax')
    names = sorted(
        f for f in os.listdir(folder)
        if f.endswith('.kova') and not f.endswith('.test.kova') and f != 'version.kova'
    )
    everything = ''.join(open(os.path.join(folder, f)).read() for f in names) + interpreter
    with open(os.path.join(folder, 'version.kova'), 'w') as out:
        out.write(
            '// Written by tools/expand.py: a digest of the compiler and the interpreter.\n'
            f'// - {" ".join(names)}\n\n'
            '// The first word of every image. Code of another version is none.\n'
            f'pub const VERSION: u64 = 0x{digest(everything)[:16]}\n'
        )


main()
