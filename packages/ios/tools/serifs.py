#!/usr/bin/env python3
"""Cuts the letters with serifs out of free families for packages/ios/fonts:

    python3 packages/ios/tools/serifs.py <font.ttf> <out.woff> [opsz=17] <name>

It keeps the letters of `wanted`, as outlines without hints, and the axis of weight where there is one; other axes stay at the value that is given, or at
the one the font begins with. Of the rest there is only an old table of pairs, for the pages of web views, where there is one: the lists of an app say where
each letter stands. The result is a WOFF file, whose tables are deflated each. It must have another name than the family it is from: Source and Liberation are reserved to those who made them, which
the licence wants to be respected in what is changed.
"""
import struct
import sys
import zlib


def wanted():
    out = set(range(0x20, 0x7F)) | set(range(0xA0, 0x180)) | set(range(0x1E80, 0x1E86)) | set(range(0x1EA0, 0x1EFA))
    out |= {0x192, 0x1CD, 0x1CE, 0x218, 0x219, 0x21A, 0x21B, 0x237, 0x1E9E, 0x2C6, 0x2C7} | set(range(0x2D8, 0x2DE))
    # Marks that are put on letters, Greek and Cyrillic.
    out |= {0x300, 0x301, 0x302, 0x303, 0x304, 0x306, 0x307, 0x308, 0x30A, 0x30B, 0x30C, 0x323, 0x327, 0x328}
    out |= set(range(0x384, 0x3CF)) | set(range(0x1F00, 0x2000)) | set(range(0x400, 0x460)) | {0x490, 0x491}
    out |= set(range(0x2010, 0x2016)) | set(range(0x2018, 0x2023)) | {0x2026, 0x2030, 0x2032, 0x2033, 0x2039, 0x203A, 0x2044}
    out |= {0x20AC, 0x20B9, 0x20BD, 0x20BF, 0x2116, 0x2122, 0x2126, 0x2190, 0x2191, 0x2192, 0x2193, 0x2202, 0x2206, 0x220F, 0x2211, 0x2212, 0x221A, 0x221E, 0x222B}
    out |= {0x2248, 0x2260, 0x2264, 0x2265, 0x25CA, 0x2070} | set(range(0x2074, 0x207A)) | {0x2153, 0x2154, 0x215B, 0x215C, 0x215D, 0x215E}
    return sorted(out)


def be(fmt, b, at=0):
    return struct.unpack_from('>' + fmt, b, at)


class Font:
    def __init__(self, path):
        b = open(path, 'rb').read()
        self.tables = {}
        for i in range(be('H', b, 4)[0]):
            tag, _, at, size = be('4sIII', b, 12 + 16 * i)
            self.tables[tag.decode()] = b[at:at + size]
        t = self.tables
        self.count, self.per = be('H', t['maxp'], 4)[0], be('H', t['head'], 18)[0]
        long = be('h', t['head'], 50)[0]
        self.loca = list(be(f'{self.count + 1}I', t['loca'])) if long else [2 * x for x in be(f'{self.count + 1}H', t['loca'])]
        metrics, hm = be('H', t['hhea'], 34)[0], t['hmtx']
        wide = [be('Hh', hm, 4 * i) for i in range(metrics)]
        self.wide = wide + [(wide[-1][0], be('h', hm, 4 * metrics + 2 * i)[0]) for i in range(self.count - metrics)]
        self.letters = self.read_cmap(t['cmap'])
        self.axes, self.bends, self.shared = [], [], []
        if 'fvar' in t:
            f = t['fvar']
            at, _, n, size = be('4H', f, 4)
            for i in range(n):
                tag, low, usual, high = be('4siii', f, at + size * i)
                self.axes.append((tag.decode(), low / 65536, usual / 65536, high / 65536))
            self.bends = [[] for _ in self.axes]
            if 'avar' in t:
                at = 8
                for i in range(n):
                    m = be('H', t['avar'], at)[0]
                    self.bends[i] = [tuple(x / 16384 for x in be('hh', t['avar'], at + 2 + 4 * j)) for j in range(m)]
                    at += 2 + 4 * m
            g = t['gvar']
            n, count, shared, _, flags, self.data = be('HHIHHI', g, 4)
            self.shared = [tuple(x / 16384 for x in be(f'{n}h', g, shared + 2 * n * i)) for i in range(count)]
            self.places = list(be(f'{self.count + 1}I', g, 20)) if flags & 1 else [2 * x for x in be(f'{self.count + 1}H', g, 20)]

    @staticmethod
    def read_cmap(c):
        out = {}
        for i in range(be('H', c, 2)[0]):
            which, way, at = be('HHI', c, 4 + 8 * i)
            if (which, way) not in ((3, 1), (0, 3)) or be('H', c, at)[0] != 4:
                continue
            n = be('H', c, at + 6)[0] // 2
            ends, starts, by, offs = (be(f'{n}{f}', c, at + p) for f, p in (('H', 14), ('H', 16 + 2 * n), ('h', 16 + 4 * n), ('H', 16 + 6 * n)))
            for j in range(n):
                for u in range(starts[j], min(ends[j], 0xFFFE) + 1):
                    g = be('H', c, at + 16 + 6 * n + 2 * j + offs[j] + 2 * (u - starts[j]))[0] if offs[j] else u
                    if g:
                        out.setdefault(u, (g + by[j]) & 0xFFFF)
        return out

    def rights(self):
        b = self.tables['name']
        count, start = be('HH', b, 2)
        for i in range(count):
            who, way, _, what, size, at = be('6H', b, 6 + 12 * i)
            if what == 0:
                return b[start + at:start + at + size].decode('utf-16-be' if who in (0, 3) else 'latin-1')
        return ''

    def normal(self, axis, v):
        _, low, usual, high = self.axes[axis]
        v = max(low, min(high, v))
        x = (v - usual) / (high - usual) if v > usual else (v - usual) / (usual - low) if v < usual else 0.0
        for (a, p), (b, q) in zip(self.bends[axis], self.bends[axis][1:]):
            if a <= x <= b and b > a:
                return p + (q - p) * (x - a) / (b - a)
        return x

    def outline(self, g):
        """The points of a glyph and the ends of its contours, or its parts; after the points the four that say how wide it is."""
        d = self.tables['glyf'][self.loca[g]:self.loca[g + 1]]
        wide, left = self.wide[g]
        if not d:
            return dict(points=[], on=[], ends=[], parts=None, edge=[(0, 0), (wide, 0), (0, 0), (0, 0)])
        n, low = be('hh', d)
        edge = [(low - left, 0), (low - left + wide, 0), (0, 0), (0, 0)]
        if n < 0:
            parts, at = [], 10
            while True:
                flags, glyph = be('HH', d, at)
                at += 4
                x, y = be('hh', d, at) if flags & 1 else be('bb', d, at)
                at += 4 if flags & 1 else 2
                size = 2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0
                assert flags & 2, 'a part that is put at a point'
                parts.append((glyph, x, y, [v / 16384 for v in be(f'{size // 2}h', d, at)]))
                at += size
                if not flags & 0x20:
                    break
            return dict(points=[(p[1], p[2]) for p in parts], on=None, ends=[], parts=parts, edge=edge)
        ends = list(be(f'{n}H', d, 10))
        at, count = 10 + 2 * n, ends[-1] + 1
        at += 2 + be('H', d, at)[0]
        flags = []
        while len(flags) < count:
            f = d[at]
            at += 1
            flags.append(f)
            if f & 8:
                flags += [f] * d[at]
                at += 1
        def axis(short, same):
            nonlocal at
            out, v = [], 0
            for f in flags:
                if f & short:
                    v += d[at] if f & same else -d[at]
                    at += 1
                elif not f & same:
                    v += be('h', d, at)[0]
                    at += 2
                out.append(v)
            return out
        x = axis(2, 16)
        y = axis(4, 32)
        return dict(points=list(zip(x, y)), on=[f & 1 for f in flags], ends=ends, parts=None, edge=edge)

    def moves(self, g, one):
        """What the axes do to a glyph: for each region, its span on every axis, and how far every point goes."""
        if not self.axes or self.places[g] == self.places[g + 1]:
            return []
        b, n = self.tables['gvar'], len(self.axes)
        base = self.data + self.places[g]
        count, at = be('HH', b, base)
        at += base
        points, out, head = one['points'] + one['edge'], [], base + 4
        everybody = None
        if count & 0x8000:
            everybody, at = self.numbers(b, at, len(points))
        for _ in range(count & 0xFFF):
            size, index = be('HH', b, head)
            head += 4
            if index & 0x8000:
                peak = [x / 16384 for x in be(f'{n}h', b, head)]
                head += 2 * n
            else:
                peak = self.shared[index & 0xFFF]
            if index & 0x4000:
                low = [x / 16384 for x in be(f'{n}h', b, head)]
                high = [x / 16384 for x in be(f'{n}h', b, head + 2 * n)]
                head += 4 * n
            else:
                low, high = [min(0, p) for p in peak], [max(0, p) for p in peak]
            here = at
            which, here = self.numbers(b, here, len(points)) if index & 0x2000 else (everybody, here)
            m = len(points) if which is None else len(which)
            xs, here = self.deltas(b, here, m)
            ys, here = self.deltas(b, here, m)
            at += size
            known = dict(zip(range(len(points)) if which is None else which, zip(xs, ys)))
            out.append((list(zip(low, peak, high)), filled(points, one['ends'], known), set(known)))
        return out

    @staticmethod
    def numbers(b, at, all):
        n = b[at]
        at += 1
        if n & 0x80:
            n = (n & 0x7F) << 8 | b[at]
            at += 1
        if n == 0:
            return None, at
        out, v = [], 0
        while len(out) < n:
            run = b[at]
            at += 1
            for _ in range((run & 0x7F) + 1):
                v += be('H', b, at)[0] if run & 0x80 else b[at]
                at += 2 if run & 0x80 else 1
                out.append(v)
        return out, at

    @staticmethod
    def deltas(b, at, n):
        out = []
        while len(out) < n:
            run = b[at]
            at += 1
            m = (run & 0x3F) + 1
            if run & 0x80:
                out += [0] * m
            elif run & 0x40:
                out += be(f'{m}h', b, at)
                at += 2 * m
            else:
                out += be(f'{m}b', b, at)
                at += m
        return out, at


def filled(points, ends, known):
    """How far each point goes: those that nobody names go along with their neighbours in the contour."""
    out = [known.get(i, None) for i in range(len(points))]
    start = 0
    for end in ends:
        ids = [i for i in range(start, end + 1) if out[i] is not None]
        if ids:
            for k, a in enumerate(ids):
                b = ids[(k + 1) % len(ids)]
                i = a
                while True:
                    i = i + 1 if i < end else start
                    if i == b:
                        break
                    out[i] = tuple(between(points[i][c], points[a][c], points[b][c], known[a][c], known[b][c]) for c in (0, 1))
        start = end + 1
    return [(0, 0) if d is None else d for d in out]


def between(v, a, b, da, db):
    if a == b:
        return da if da == db else 0
    if a > b:
        a, b, da, db = b, a, db, da
    return da if v <= a else db if v >= b else da + (db - da) * (v - a) / (b - a)


def share(region, at):
    """How much of a region's moves there is at a place."""
    k = 1.0
    for (low, peak, high), v in zip(region, at):
        if peak == 0 or v is None or v == peak:
            continue
        if v <= low or v >= high:
            return 0.0
        k *= (v - low) / (peak - low) if v < peak else (high - v) / (high - peak)
    return k


def whole(v):
    return int(v + 0.5) if v >= 0 else -int(-v + 0.5)


def cut(path, out, pins, names):
    f = Font(path)
    # A hyphen that lines don't end at looks like any other.
    if 0x2011 not in f.letters:
        f.letters[0x2011] = f.letters[0x2D]
    kept = [u for u in wanted() if u in f.letters]
    order, seen = [0], {0}
    for u in kept:
        todo = [f.letters[u]]
        while todo:
            g = todo.pop()
            if g in seen:
                continue
            seen.add(g)
            order.append(g)
            todo += [p[0] for p in f.outline(g)['parts'] or []]
    place = {g: i for i, g in enumerate(order)}
    weight = [a[0] for a in f.axes].index('wght') if f.axes else None
    at = [None if i == weight else f.normal(i, pins.get(a[0], a[2])) for i, a in enumerate(f.axes)]
    glyf, loca, hmtx, gvar, box, most = bytearray(), [0], [], [], [9999, 9999, -9999, -9999], [0, 0, 0, 0]
    regions = {}
    for g in order:
        one = f.outline(g)
        base, more = [list(p) for p in one['points'] + one['edge']], {}
        for region, deltas, _ in f.moves(g, one):
            k = share(region, at)
            if k == 0:
                continue
            into = base if region[weight][1] == 0 else more.setdefault(region[weight], [[0, 0] for _ in base])
            for p, d in zip(into, deltas):
                p[0] += k * d[0]
                p[1] += k * d[1]
        points = [(whole(x), whole(y)) for x, y in base]
        n, own = len(one['points']), points[:len(one['points'])]
        edge = points[n:]
        d = written(one, own, place)
        glyf += d
        glyf += bytes(-len(glyf) % 2)
        loca.append(len(glyf))
        if own and not one['parts']:
            xs, ys = [p[0] for p in own], [p[1] for p in own]
            box = [min(box[0], min(xs)), min(box[1], min(ys)), max(box[2], max(xs)), max(box[3], max(ys))]
        hmtx.append((max(0, edge[1][0] - edge[0][0]), (struct.unpack('>h', d[2:4])[0] if d else 0) - edge[0][0]))
        most = [max(most[0], n if not one['parts'] else 0), max(most[1], len(one['ends'])), 2 if one['parts'] else most[2], max(most[3], len(one['parts'] or []))]
        gvar.append([(r, [(whole(x), whole(y)) for x, y in m], one, points) for r, m in more.items() if any(whole(x) or whole(y) for x, y in m)])
        for r, *_ in gvar[-1]:
            regions[r] = regions.get(r, 0) + 1
    tables = {}
    head = bytearray(f.tables['head'][:54])
    struct.pack_into('>I', head, 8, 0)
    struct.pack_into('>4h', head, 36, *box)
    struct.pack_into('>h', head, 50, 1)
    tables['head'] = bytes(head)
    hhea = bytearray(f.tables['hhea'][:36])
    struct.pack_into('>H', hhea, 34, len(order))
    tables['hhea'] = bytes(hhea)
    tables['maxp'] = struct.pack('>IH13H', 0x10000, len(order), most[0], most[1], most[0], most[1], 1, 0, 0, 0, 0, 0, 0, most[3], most[2])
    tables['hmtx'] = b''.join(struct.pack('>Hh', *m) for m in hmtx)
    tables['glyf'], tables['loca'] = bytes(glyf), struct.pack(f'>{len(loca)}I', *loca)
    tables['cmap'] = letters({u: place[f.letters[u]] for u in kept})
    tables['OS/2'] = f.tables['OS/2']
    tables['post'] = struct.pack('>Iihh5I', 0x30000, be('i', f.tables['post'], 4)[0], *be('hh', f.tables['post'], 8), 0, 0, 0, 0, 0)
    words = [(0, f.rights()), (1, names), (2, 'Regular'), (4, names), (6, names.replace(' ', ''))] + [(256, 'Weight')] * bool(f.axes)
    text = b''.join(w.encode('utf-16-be') for _, w in words)
    spots = [sum(2 * len(w) for _, w in words[:i]) for i in range(len(words))]
    tables['name'] = struct.pack('>3H', 0, len(words), 6 + 12 * len(words)) + b''.join(struct.pack('>6H', 3, 1, 0x409, i, 2 * len(w), s) for (i, w), s in zip(words, spots)) + text
    pairs = near(f.tables.get('kern', b''), place)
    if pairs:
        tables['kern'] = pairs
    if f.axes:
        _, low, usual, high = f.axes[weight]
        tables['fvar'] = struct.pack('>HHHHHHHH', 1, 0, 16, 2, 1, 20, 0, 8) + struct.pack('>4siiiHH', b'wght', *(int(v * 65536) for v in (low, usual, high)), 0, 256)
        bend = f.bends[weight]
        if bend:
            tables['avar'] = struct.pack('>HHHHH', 1, 0, 0, 1, len(bend)) + b''.join(struct.pack('>hh', whole(a * 16384), whole(b * 16384)) for a, b in bend)
        tables['gvar'] = varied(gvar, sorted(regions, key=lambda r: -regions[r]))
    open(out, 'wb').write(packed(tables))
    missing = ''.join(chr(u) for u in wanted() if u not in f.letters)
    print(f'{out}: {len(kept)} letters, {len(order)} glyphs, glyf {len(glyf)}, gvar {len(tables.get("gvar", b""))}, plain {sum(map(len, tables.values()))}, {len(packed(tables))} bytes; not there: {missing}')


def near(b, place):
    """How much nearer pairs stand, of a `kern` table of the only kind that is in use."""
    if len(b) < 18 or be('HH', b) != (0, 1) or be('H', b, 8)[0] != 1:
        return b''
    all = []
    for i in range(be('H', b, 10)[0]):
        left, right, by = be('HHh', b, 18 + 6 * i)
        if left in place and right in place and by:
            all.append((place[left], place[right], by))
    by = 1
    while by * 2 <= len(all):
        by *= 2
    return struct.pack('>9H', 0, 1, 0, 14 + 6 * len(all), 1, len(all), 6 * by, by.bit_length() - 1, 6 * (len(all) - by)) + b''.join(struct.pack('>HHh', *p) for p in sorted(all))


def written(one, points, place):
    """A glyph as `glyf` has it, without hints."""
    if not points:
        return b''
    if one['parts']:
        out = bytearray(struct.pack('>h4h', -1, 0, 0, 0, 0))
        for i, ((glyph, _, _, scale), (x, y)) in enumerate(zip(one['parts'], points)):
            small = -128 <= x < 128 and -128 <= y < 128
            flags = 2 | (0 if small else 1) | (0x20 if i + 1 < len(points) else 0) | {0: 0, 1: 8, 2: 0x40, 4: 0x80}[len(scale)]
            out += struct.pack('>HH', flags, place[glyph]) + struct.pack('>bb' if small else '>hh', x, y) + b''.join(struct.pack('>h', whole(s * 16384)) for s in scale)
        return bytes(out)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    out = bytearray(struct.pack('>5h', len(one['ends']), min(xs), min(ys), max(xs), max(ys)) + struct.pack(f'>{len(one["ends"])}H', *one['ends']) + b'\0\0')
    flags, sides, was = [], [bytearray(), bytearray()], (0, 0)
    for p, on in zip(points, one['on']):
        flag = on
        for c, (short, same) in enumerate(((2, 16), (4, 32))):
            d = p[c] - was[c]
            if d == 0:
                flag |= same
            elif -256 < d < 256:
                flag |= short | (same if d > 0 else 0)
                sides[c].append(abs(d))
            else:
                sides[c] += struct.pack('>h', d)
        flags.append(flag)
        was = p
    i = 0
    while i < len(flags):
        n = 1
        while i + n < len(flags) and flags[i + n] == flags[i] and n < 256:
            n += 1
        if n > 2:
            out += bytes([flags[i] | 8, n - 1])
        else:
            out += bytes([flags[i]]) * n
        i += n
    return bytes(out + sides[0] + sides[1])


def letters(all):
    """A `cmap` of format 4."""
    runs = []
    for u in sorted(all):
        if runs and runs[-1][1] == u - 1 and all[u] - u == runs[-1][2]:
            runs[-1][1] = u
        else:
            runs.append([u, u, all[u] - u])
    runs.append([0xFFFF, 0xFFFF, 1])
    n = len(runs)
    body = struct.pack(f'>{n}H', *(r[1] for r in runs)) + b'\0\0' + struct.pack(f'>{n}H', *(r[0] for r in runs)) + struct.pack(f'>{n}H', *(r[2] & 0xFFFF for r in runs)) + bytes(2 * n)
    by = 2
    while by * 2 <= 2 * n:
        by *= 2
    return struct.pack('>HHHHI', 0, 1, 3, 1, 12) + struct.pack('>7H', 4, 14 + len(body), 0, 2 * n, by, (by // 2).bit_length() - 1, 2 * n - by) + body


def varied(all, regions):
    shared = [r for r in regions if r[0] == min(0, r[1]) and r[2] == max(0, r[1])]
    data, places = bytearray(), [0]
    for one in all:
        if one:
            heads, body = bytearray(), bytearray()
            for region, deltas, glyph, points in one:
                own = bytes_of(glyph, points, deltas)
                index = 0x2000
                if region in shared:
                    index |= shared.index(region)
                    more = b''
                else:
                    index |= 0xC000
                    more = struct.pack('>3h', *(whole(region[i] * 16384) for i in (1, 0, 2)))
                heads += struct.pack('>HH', len(own), index) + more
                body += own
            data += struct.pack('>HH', len(one), 4 + len(heads)) + heads + body
            data += bytes(-len(data) % 2)
        places.append(len(data))
    at = 20 + 4 * len(places)
    return struct.pack('>HHHHIHHI', 1, 0, 1, len(shared), at, len(all), 1, at + 2 * len(shared)) + struct.pack(f'>{len(places)}I', *places) + b''.join(struct.pack('>h', whole(r[1] * 16384)) for r in shared) + data


def bytes_of(glyph, points, deltas):
    """The moves of one region. Points that go along with their neighbours aren't named."""
    n, ends = len(points), glyph['ends']
    known = set(range(len(glyph['points']), n)) if not glyph['parts'] else set(range(n))
    start = 0
    for end in ends:
        ids = set()
        if any(deltas[i] != (0, 0) for i in range(start, end + 1)):
            ids = {max(range(start, end + 1), key=lambda i: abs(deltas[i][0]) + abs(deltas[i][1]))}
            while True:
                got = filled(points, [end] if start == 0 else [start - 1, end], {i: deltas[i] for i in ids})
                off = {i: max(abs(got[i][0] - deltas[i][0]), abs(got[i][1] - deltas[i][1])) for i in range(start, end + 1)}
                worst = max(off, key=off.get)
                if off[worst] <= 0.5:
                    break
                ids.add(worst)
        known |= ids
        start = end + 1
    named = sorted(known)
    def run(which):
        d = [deltas[i] for i in which]
        return stretch([x for x, _ in d]) + stretch([y for _, y in d])
    return min((spelled(named) + run(named), b'\0' + run(range(n))), key=len)


def spelled(named):
    out = bytearray([len(named)] if len(named) < 128 else [0x80 | len(named) >> 8, len(named) & 0xFF])
    steps = [b - a for a, b in zip([0] + named, named)]
    i = 0
    while i < len(steps):
        long, m = steps[i] > 255, 1
        while i + m < len(steps) and m < 128 and (steps[i + m] > 255) == long:
            m += 1
        out.append(m - 1 | (0x80 if long else 0))
        out += struct.pack(f'>{m}{"H" if long else "B"}', *steps[i:i + m])
        i += m
    return bytes(out)


def stretch(v):
    out, i = bytearray(), 0
    kind = lambda x: 0 if x == 0 else 1 if -128 <= x < 128 else 2
    while i < len(v):
        k, m = kind(v[i]), 1
        while i + m < len(v) and m < 64 and (kind(v[i + m]) == k or k == 1 and v[i + m] == 0 and i + m + 1 < len(v) and kind(v[i + m + 1]) == 1):
            m += 1
        out.append(m - 1 | (0x80, 0, 0x40)[k])
        if k:
            out += struct.pack(f'>{m}{"b" if k == 1 else "h"}', *v[i:i + m])
        i += m
    return bytes(out)


def packed(tables):
    at, heads, body, plain = 44 + 20 * len(tables), b'', b'', 12 + 16 * len(tables)
    for tag in sorted(tables):
        d = tables[tag]
        z = zlib.compress(d, 9)
        z = z if len(z) < len(d) else d
        total = sum(struct.unpack(f'>{(len(d) + 3) // 4}I', d + bytes(-len(d) % 4))) & 0xFFFFFFFF
        heads += struct.pack('>4s4I', tag.encode(), at + len(body), len(z), len(d), total)
        body += z + bytes(-len(z) % 4)
        plain += len(d) + 3 & ~3
    return struct.pack('>4sIIHHIHHIIIII', b'wOFF', 0x10000, at + len(body), len(tables), 0, plain, 1, 0, 0, 0, 0, 0, 0) + heads + body


if __name__ == '__main__':
    pins = dict((k, float(v)) for k, v in (a.split('=') for a in sys.argv[3:] if '=' in a))
    cut(sys.argv[1], sys.argv[2], pins, next((a for a in sys.argv[3:] if '=' not in a), 'Serif'))
