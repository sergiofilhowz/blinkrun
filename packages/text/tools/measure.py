"""Adds to measured.txt what a simulator of iOS answered where the tables have something else.

    python3 tools/measure.py <folder of ICU's data> <CLDR's likelySubtags.xml> <an answer: `# place`, then lines of `name|value|value`>…

Each line of an answer is what one function of Foundation gave in that place, so what differs is a fact about it, and the only thing that is written down."""
import collections, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import locale_table as table

FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'measured.txt')
NAMES = 'Mw Ma Mn Lw La Ln Ew Ea En cw ca cn Qw Qa qw qa Ga Gw'.split()
STANDS = dict(L='M', c='E', q='Q')


def answers(paths):
    out = collections.defaultdict(dict); n = None
    for p in paths:
        for l in open(p, encoding='utf-8'):
            l = l.rstrip('\n')
            if l.startswith('# '): n = l[2:]
            elif l: k, _, v = l.partition('|'); out[n][k] = v.split('|')
    return out


def symbols(n, said):
    """The names of months, days and halves of a day, of places that count by our calendar."""
    if 'symbols' not in said: return
    s = said['symbols']
    ours = len(s[16].split(';')) == 2
    for i, k in enumerate(NAMES):
        if ours or k[0] in 'Ec': yield 'core', k, s[i].replace(';', '|')
    yield 'core', 'aw', s[18] + '|' + s[19]


def main():
    said, new = answers(sys.argv[3:]), collections.defaultdict(dict)
    for n in sorted(said, key=lambda n: (len(table.chain(n)) if n in table.names_all else 9, n)):
        if n not in table.names_all: continue
        for part, k, v in symbols(n, said[n]):
            # As it is with what was written down for the places that it is a part of
            def now(k): return next((new[part, up][k] for up in table.chain(n) if k in new.get((part, up), {})), None) or table.whole(n, part).get(k)
            # Names that stand alone are the others when there are none.
            if (now(k) or k[0] in STANDS and now(STANDS[k[0]] + k[1]) or '') != v: new[part, n][k] = v
    old = open(FILE, encoding='utf-8').read().split('\n')[:-1]
    lines = [l for l in old if not any(l.startswith(f'{part} {n} {k}=') for (part, n), all in new.items() for k in all)]
    lines += [f'{part} {n} {k}={v}' for (part, n), all in new.items() for k, v in all.items()]
    keep = [l for l in lines if l[0] == '#' or l.startswith('world ')]
    open(FILE, 'w', encoding='utf-8').write('\n'.join(keep + sorted(l for l in lines if l not in keep)) + '\n')
    print(sum(map(len, new.values())), 'facts')


main()
