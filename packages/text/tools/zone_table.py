#!/usr/bin/env python3
"""Writes data/zones.bin: every time zone of the tz database, packed (`src/date/stored.kova` reads it).

Usage: python3 -I tools/zone_table.py <tzdata.zi> data/zones.bin

`tzdata.zi` is the database as one text, in the public domain: https://www.iana.org/time-zones has the sources, and every
Linux the text in `/usr/share/zoneinfo`. Debian's is made with `PACKRATDATA=backzone PACKRATLIST=zone.tab`, which keeps what
each country's own zone did before 1970. `zic`, which belongs to the database, works out the moments.

All numbers are little-endian:

    8 bytes   the version, as `2026f`
    5 × u16   how many names, zones, kinds, abbreviations and rules there are
    names     u16 where its text is, u16 its zone; by the order of their bytes
    zones     u16 where its data is
    kinds     i32 seconds from GMT, u8 whether it is summer, u8 its abbreviation
    abbreviations, rules   u16 where its text is
    texts     each with a 0 after it; u16 before them all: how many bytes they are
    data      of a zone: u8 how many kinds it has and u16 for each, the first is that before all changes; u8 its rule;
              u16 how many changes, and those

A change is one byte if it has the kind of the one but one before it, 52 weeks later and up to 63 days more or less: 64
and those days. Else 128 and its kind, and the quarters of an hour since 1830 in three bytes; or 192 and its kind, and the
seconds since then in five."""
import os
import struct
import subprocess
import sys
import tempfile

source, out = sys.argv[1], sys.argv[2]
SINCE = -4417977600  # 1830
YEAR = 364 * 86400


def read(path):
    b = open(path, 'rb').read()
    at = 0
    for wide in (4, 8):
        isut, isstd, leap, times, types, chars = struct.unpack('>6l', b[at + 20:at + 44])
        first = at + 44
        at = first + times * (wide + 1) + types * 6 + chars + leap * (wide + 4) + isstd + isut
    when = struct.unpack(f'>{times}q', b[first:first + 8 * times])
    which = b[first + 8 * times:first + 9 * times]
    first += 9 * times
    names = b[first + 6 * types:first + 6 * types + chars]
    kinds = []
    for i in range(types):
        offset, summer, name = struct.unpack('>lBB', b[first + 6 * i:first + 6 * i + 6])
        kinds.append((offset, summer, names[name:names.index(0, name)].decode()))
    return when, which, kinds, b[at:].strip(b'\n').decode()


def packed(zone, kind_of, rule_of):
    when, which, kinds, rule = zone
    data = bytearray([len(kinds)]) + b''.join(struct.pack('<H', kind_of(k)) for k in kinds)
    data += bytes([rule_of(rule)]) + struct.pack('<H', len(when))
    for i, (t, k) in enumerate(zip(when, which)):
        if i > 1 and which[i - 2] == k:
            days, rest = divmod(t - when[i - 2] - YEAR, 86400)
            if rest == 0 and abs(days) < 64:
                data.append(64 + days)
                continue
        quarters, rest = divmod(t - SINCE, 900)
        assert k < 64
        data += bytes([(192 if rest else 128) | k]) + ((t - SINCE).to_bytes(5, 'little') if rest else quarters.to_bytes(3, 'little'))
    return bytes(data)


class Kept:
    """Each thing once, by its number."""
    def __init__(self):
        self.all = {}

    def __call__(self, one):
        return self.all.setdefault(one, len(self.all))


with tempfile.TemporaryDirectory() as folder:
    subprocess.run(['zic', '-b', 'slim', '-d', folder, source], check=True)
    files = {os.path.relpath(os.path.join(d, f), folder): os.path.join(d, f) for d, _, fs in os.walk(folder) for f in fs}
    found = {name: read(path) for name, path in files.items()}
version = open(source).readline().split()[2]
kinds, rules, zones, short = Kept(), Kept(), Kept(), Kept()
names = {name: zones(packed(found[name], kinds, rules)) for name in sorted(found, key=str.encode)}
texts, places = bytearray(), {}


def text(s):
    if s not in places:
        places[s] = len(texts)
        texts.extend(s.encode() + b'\0')
    return places[s]


data, starts = bytearray(), []
for one in zones.all:
    starts.append(len(data))
    data += one
head = b''.join(struct.pack('<HH', text(n), z) for n, z in names.items()) + struct.pack(f'<{len(starts)}H', *starts)
head += b''.join(struct.pack('<lBB', offset, summer, short(name)) for offset, summer, name in kinds.all)
head += b''.join(struct.pack('<H', text(s)) for s in short.all) + b''.join(struct.pack('<H', text(s)) for s in rules.all)
whole = version.encode().ljust(8, b'\0') + struct.pack('<5H', len(names), len(starts), len(kinds.all), len(short.all), len(rules.all))
whole += head + struct.pack('<H', len(texts)) + texts + data
open(out, 'wb').write(whole)
print(f'{version}: {len(names)} names, {len(starts)} zones, {len(whole)} bytes, {len(data)} of them changes')
