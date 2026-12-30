#!/usr/bin/env python3
"""Looks for programs that the engine gets wrong, and for code that gets past the verifier of
bytecode (src/syntax/verify.kova): python3 tools/fuzz.py [--seed N] [--files N] [--programs N]
[--rounds N] [--jobs N] [--out DIR]

It builds an engine that watches itself, from a copy of the package: registers are overwritten when
nothing in them counts any more, a register that is read must have been written to since, and a
variable must lie in a scope that has it. That engine runs

  programs  random ones of tools/programs.js, which it must all accept, and which must print what
            they print in Node, and the same with a collection whenever there may be one:
            `--files` files of `--programs` each, every other one as a module;
  damage    as many files of a few programs and the scripts of src/verify.test.kova, with `--rounds`
            changes to the bytecode of each: refused, or run without a fault.

What went wrong stays in `--out`. A run is the same again with the same seed. Not all that differs
from Node is a fault of ours: see the README. And damage that "has no end" may only have given a
native much to do, such as joining a list of millions; a loop of a script does end, the host sees
to that.
"""
import argparse, concurrent.futures, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
JS = os.path.dirname(HERE)
PACKAGES = os.path.dirname(JS)

WATCH = '''
// What tools/fuzz.py leaves in registers that nobody may read any more: no value has these bits.
const NOTHING: u64 = 0x7FFC_DEAD_DEAD_DEAD

fn ck(s: Ptr<u64>, n: u32) u64 {
    let v: u64 = rd(s, n)
    if v == NOTHING {
        panic("js: a register is read that has nothing")
    }
    return v
}

fn ckp(p: Ptr<u64>, n: usize) u64 {
    let v: u64 = ptr::read(ptr::add(p, n))
    if v == NOTHING {
        panic("js: a register is read that has nothing")
    }
    return v
}

// The place of variable `n` in the scope at `c`.
fn in_scope(h: Ptr<u64>, c: u32, n: u32) u32 {
    let w: u64 = rd(h, c)
    if kind_of(w) != T_SCOPE || n >= high(w) {
        panic("js: a variable that no scope has")
    }
    return c + 2 + n
}

fn in_scope_at(c: Ptr<u64>, n: usize) usize {
    return usize(in_scope(c, 0, u32(n)))
}

fn wipe(s: Ptr<u64>, from: u32, end: u32) {
    var n: u32 = from
    for n < end {
        wr(s, n, NOTHING)
        n += 1
    }
}

fn the_larger(a: u32, b: u32) u32 {
    if a > b {
        return a
    }
    return b
}
'''

# File, what is there (a regular expression), what takes its place, and how often at least. When the
# source changes so that one isn't found any more, the script says so instead of watching less.
CHANGES = [
    ('tools/interpret.kova', r'\brd\(s, (?!(?:fp|at) - )', 'ck(s, ', 100),
    ('tools/interpret.kova', r'\brd\(h, c \+ 2 \+ rc\(i\)\)', 'rd(h, in_scope(h, c, rc(i)))', 2),
    ('tools/interpret.kova', r'\bwr\(h, c \+ 2 \+ rc\(i\), ', 'wr(h, in_scope(h, c, rc(i)), ', 2),
    # The registers of a function that begins.
    ('tools/interpret.kova', r'(\n +)(wr\(s, at - 1, u64\(count\)\)\n)',
     r'\1wipe(s, at + 2 + the_larger(count, low(sizes >> 48)), end)\1\2', 1),
    # Those of one that ends, and what the caller has from the call on.
    ('tools/interpret.kova', r'(\n +)(fp = low\(caller\)\n +pc = low\(back\)\n)',
     r'\1wipe(s, fp - 4, the_larger(vm.sp, high(caller)))\1\2', 1),
    ('tools/interpret.kova', r'(let v: Value = try vm->call_native\(mut host, c, at, count, false\))(\n +)',
     r'\1\2wipe(s, at - 4, vm.sp)\2', 1),
    ('tools/plain.kova', r'\bpeek\((r|q|from), ', r'ckp(\1, ', 100),
    ('tools/plain.kova', r'\bpeek\(c, xc\(i\) \+% 2\)', 'peek(c, in_scope_at(c, xc(i)))', 2),
    ('tools/plain.kova', r'\bpoke\(c, xc\(i\) \+% 2, ', 'poke(c, in_scope_at(c, xc(i)), ', 2),
    ('tools/plain.kova', r'(\n +)(poke\(q, 3, count\)\n)',
     r'\1wipe(s, from + 2 + the_larger(u32(count), u32(sizes >> 48)), end)\1\2', 1),
    ('tools/plain.kova', r'(\n +)(vm\.fp = u32\.wrap\(caller\)\n)',
     r'\1wipe(s, vm.fp - 4, the_larger(vm.sp, u32(caller >> 32)))\1\2', 1),
    ('src/frames.kova', r'(\n +)(vm\.fp = at\n +vm\.pc = start\n)',
     r'\1wipe(s, at + 2 + the_larger(count, parameters), at + registers)\1\2', 1),
    ('src/generators.kova', r'(\n +)(wr\(s, low\(caller\) \+ high\(back\), v\.bits\)\n)',
     r'\1wipe(s, fp - 4, the_larger(vm.sp, high(caller)))\1\2', 1),
    ('src/operations.kova', r'return vm\.on_stack\(vm\.fp \+ n\)',
     'return Value{ bits: ck(base_of_words(vm.stack.words), vm.fp + n) }', 1),
]


# Every round of damage runs a whole file, so those have few programs.
FEW = 4
# After how many new words the heap is collected in the second run of a file.
STRAIN = 3000
# How many rounds of damage a process does, and how long that may take.
BATCH = 200
BATCH_SECONDS = 180


def run(command, **more):
    return subprocess.run(command, capture_output=True, text=True, errors='replace', **more)


def capped(command):
    """With no more memory than this machine can spare."""
    return ['systemd-run', '--user', '--scope', '-q', '--slice-inherit', '-p', 'MemoryMax=3G', *command]


def build(out):
    """The engine that watches itself, and the program that runs scripts in it."""
    for name in ['js', 'jslib', 'text']:
        shutil.copytree(
            f'{PACKAGES}/{name}', f'{out}/{name}',
            ignore=shutil.ignore_patterns('kova-out', '.suites'), dirs_exist_ok=True,
        )
    for name, old, new, least in CHANGES:
        path = f'{out}/js/{name}'
        text, count = re.subn(old, new, open(path).read())
        if count < least:
            sys.exit(f'{name}: `{old}` is there {count} times, not {least}')
        open(path, 'w').write(text)
    with open(f'{out}/js/src/heap.kova', 'a') as heap:
        heap.write(WATCH)
    made = run(capped(['python3', 'tools/expand.py']), cwd=f'{out}/js')
    krun = f'{out}/js/tools/krun'
    if made.returncode == 0:
        made = run(capped(['kova', 'build']), cwd=krun)
    if made.returncode != 0:
        sys.exit((made.stdout + made.stderr)[-4000:])
    return f'{krun}/kova-out/dev/krun'


def lines(text):
    """One for every program, which begins with its number; the text of a function may have more."""
    all = [x for x in text.split('\n') if not x.startswith('rejection handled')]
    return re.split(r'\n(?=\d+ )', '\n'.join(all))


def compare(krun, path):
    """What a file prints here that it doesn't print in Node, or only without collections."""
    try:
        ours = run([krun, path], timeout=300)
        # The heap is collected whenever that may be, between microtasks too, and what is gone is overwritten.
        strained = run([krun, f'--strain={STRAIN}', path], timeout=900)
    except subprocess.TimeoutExpired:
        return [f'{path}: has no end']
    if strained.stdout != ours.stdout or strained.returncode != ours.returncode:
        return [f'{path}: differs with --strain={STRAIN}: {strained.stderr.strip()[:300]}']
    try:
        theirs = run(['node', '--stack-size=900', f'{HERE}/node.cjs', path], timeout=300)
    except subprocess.TimeoutExpired:
        print(f'{path}: not compared, Node takes too long', flush=True)
        return []
    a, b = lines(theirs.stdout), lines(ours.stdout)
    wrong = []
    if ours.returncode not in (0, 1):
        wrong.append(f'{path}: {(ours.stderr or "a signal").strip()[:300]}')
    known = dict(x.split(' ', 1) for x in b if ' ' in x)
    for line in a:
        number, _, wanted = line.partition(' ')
        if known.get(number, '') != wanted:
            wrong.append(f'{path}: program {number}\n  node {wanted[:300]}\n  ours {known.get(number, "")[:300]}')
    if len(a) != len(b):
        wrong.append(f'{path}: {len(b)} lines, not {len(a)}: {[x for x in b if x not in a][:2]}')
    return wrong


def damage(krun, path, rounds):
    """The rounds of a file that end in a fault, and how many ran."""
    wrong, at, ran = [], 0, 0
    while at < rounds and len(wrong) < 20:
        end = min(at + BATCH, rounds)
        try:
            r = run([krun, f'--damage={at},{end}', path], timeout=BATCH_SECONDS)
            printed, what = r.stdout, r.stderr.strip()[:600] or 'a signal'
        except subprocess.TimeoutExpired as late:
            printed, what = (late.stdout or b'').decode(errors='replace'), 'it has no end'
        done = re.search(r'(\d+) of \d+ ran', printed)
        if done:
            ran += int(done[1])
            at = end
            continue
        numbers = [int(x) for x in printed.split() if x.isdigit()]
        if not numbers or numbers[-1] < at:
            wrong.append(f'{path}: --damage={at},{end}\n  {what}')
            break
        # A script may use up the heap, and then the engine says so and ends.
        if 'JavaScript heap out of memory' not in what:
            wrong.append(f'{path}: --damage={numbers[-1]},{numbers[-1] + 1}\n  {what}')
        ran += len(numbers)
        at = numbers[-1] + 1
    return wrong, ran


def by_hand(out):
    """The scripts of the test in the package, for a realm that has the library."""
    text = open(f'{JS}/src/verify.test.kova').read()
    text = text[text.index('fn sources()'):text.index('\n    ])', text.index('fn sources()'))]
    paths = []
    for n, found in enumerate(re.findall(r'^ +"(.*)",?$', text, re.M)):
        path = f'{out}/hand{n}.js'
        script = found.replace('\\$', '$').replace('\\"', '"').replace('\\\\', '\\')
        open(path, 'w').write(f'var log = print, iterator = Symbol.iterator;\n{script}\n')
        paths.append(path)
    if len(paths) < 5:
        sys.exit('src/verify.test.kova has no scripts where they are looked for')
    return paths


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--seed', type=int, default=1)
    p.add_argument('--files', type=int, default=20)
    p.add_argument('--programs', type=int, default=30)
    p.add_argument('--rounds', type=int, default=3000)
    p.add_argument('--jobs', type=int, default=4)
    p.add_argument('--out', default='/var/tmp/blinkrun-js-fuzz')
    p.add_argument('--built', action='store_true', help='with the engine that is there already')
    o = p.parse_args()
    if not o.built:
        shutil.rmtree(o.out, ignore_errors=True)
    os.makedirs(f'{o.out}/scripts', exist_ok=True)
    krun = f'{o.out}/js/tools/krun/kova-out/dev/krun'
    if not o.built:
        krun = build(o.out)

    def written(name, count):
        paths = []
        for seed in range(o.seed, o.seed + o.files):
            kind = ['script', 'module'][seed % 2]
            path = f'{o.out}/scripts/{name}{seed}.{["js", "mjs"][seed % 2]}'
            with open(path, 'w') as f:
                subprocess.run(['node', f'{HERE}/programs.js', str(seed), str(count), kind], stdout=f, check=True)
            paths.append(path)
        return paths

    faults = [0, 0]

    def say(which, found):
        faults[which] += len(found)
        for w in found:
            print(w, flush=True)

    with concurrent.futures.ThreadPoolExecutor(o.jobs) as pool:
        for found in pool.map(lambda x: compare(krun, x), written('', o.programs)):
            say(0, found)
        print(f'{o.files * o.programs} programs: {faults[0]} complaints', flush=True)
        ran = 0
        for found, count in pool.map(lambda x: damage(krun, x, o.rounds), by_hand(o.out) + written('few', FEW)):
            say(1, found)
            ran += count
        print(f'{ran} damaged ones ran: {faults[1]} faults')
    sys.exit(1 if any(faults) else 0)


main()
