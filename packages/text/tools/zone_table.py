#!/usr/bin/env python3
"""Writes data/zones.bin: every time zone of the tz database, packed (`src/date/stored.kova` reads it).

Usage: python3 -I tools/zone_table.py <folder of tzdata2026f.tar.gz, unpacked> data/zones.bin

The database is in the public domain: https://data.iana.org/time-zones/releases. `zic`, which belongs to it, works out the moments.
An iPhone has the zones as they are without `backzone` (what went on before 1970 where clocks have agreed since then isn't told apart), and
nowhere is summer behind winter: `plainly` writes the few rules that say so the other way round, as the database's own `rearguard` form does.
It also knows the names that ICU has from the old days of Java and of System V.

All numbers are little-endian:

    8 bytes   the version, as `2026f`
    5 × u16   how many names, zones, kinds, abbreviations and rules there are
    names     u16 where its text is, u16 its zone, 32768 more when it isn't one of those that an iPhone lists; by the order of their bytes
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
import re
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


FILES = 'africa antarctica asia australasia europe northamerica southamerica etcetera factory backward'.split()
OLD = """ACT Australia/Darwin AET Australia/Sydney AGT America/Argentina/Buenos_Aires ART Africa/Cairo AST America/Anchorage BET America/Sao_Paulo BST Asia/Dhaka
CAT Africa/Maputo CNT America/St_Johns CST America/Chicago CTT Asia/Shanghai EAT Africa/Nairobi ECT Europe/Paris IET America/Indiana/Indianapolis IST Asia/Kolkata
JST Asia/Tokyo MIT Pacific/Apia NET Asia/Yerevan NST Pacific/Auckland PLT Asia/Karachi PNT America/Phoenix PRT America/Puerto_Rico PST America/Los_Angeles
SST Pacific/Guadalcanal VST Asia/Ho_Chi_Minh US/Pacific-New America/Los_Angeles Canada/East-Saskatchewan America/Regina""".split()
SYSTEM_V = """Rule SystemV 1902 1973 - Apr lastSun 2:00 1:00 D
Rule SystemV 1902 1973 - Oct lastSun 2:00 0 S
Rule SystemV 1974 only - Jan 6 2:00 1:00 D
Rule SystemV 1974 only - Nov lastSun 2:00 0 S
Rule SystemV 1975 only - Feb 23 2:00 1:00 D
Rule SystemV 1975 only - Oct lastSun 2:00 0 S
Rule SystemV 1976 max - Apr lastSun 2:00 1:00 D
Rule SystemV 1976 max - Oct lastSun 2:00 0 S
""" + ''.join(f'Zone SystemV/{a}ST{n}{a}DT -{n}:00 SystemV {a}%sT\nZone SystemV/{a}ST{n} -{n}:00 - {a}ST\n' for a, n in (('A', 4), ('E', 5), ('C', 6), ('M', 7), ('P', 8), ('Y', 9))) + 'Zone SystemV/HST10 -10:00 - HST\n'
# The names of an iPhone's list (iOS 27) are those of zone.tab but for one, and these links.
LISTED = """America/Godthab America/Montreal America/Nipigon America/Pangnirtung America/Rainy_River America/Santa_Isabel America/Shiprock America/Thunder_Bay
America/Yellowknife Antarctica/South_Pole Asia/Calcutta Asia/Choibalsan Asia/Chongqing Asia/Harbin Asia/Kashgar Asia/Katmandu Asia/Rangoon Australia/Currie
Europe/Kiev Europe/Uzhgorod Europe/Zaporozhye GMT Pacific/Enderbury Pacific/Johnston Pacific/Ponape Pacific/Truk""".split()


def plainly(text):
    """The files have the other lines in them, as remarks between `Rearguard` and `End of rearguard`; only Morocco's are told in words."""
    out, part = [], ''
    for l in text.split('\n'):
        if l.startswith('# Vanguard section'): part = 'new' if 'negative DST' in l else ''
        elif l.startswith('# Rearguard section') and part: part = 'old'
        elif l.startswith('# End of rearguard'): part = ''
        elif part == 'new': l = '#' + l
        elif part == 'old' and re.match(r'#(\t|Rule|Zone)', l): l = l[1:]
        w = l.split()
        if w[:2] == ['Rule', 'Morocco'] and int(w[2]) >= 2019: w[8] = {'-1:00': '0', '0': '1:00'}[w[8]]; l = ' '.join(w)
        elif w[1:2] == ['Morocco'] and w[0] == '1:00': l = '\t\t\t0:00\tMorocco\t' + '\t'.join(w[2:])
        elif w[:2] == ['Rule', 'Morocco'] and w[2:4] == ['2013', '2018'] and w[5] == 'Oct': w[3] = '2017'; l = ' '.join(w)
        out.append(l)
    return '\n'.join(out)


with tempfile.TemporaryDirectory() as folder:
    made = folder + '/made'
    with open(folder + '/all', 'w', encoding='utf-8') as f:
        for n in FILES: f.write(plainly(open(f'{source}/{n}', encoding='utf-8').read()) + '\n')
        f.write(SYSTEM_V + ''.join(f'Link {old} {name}\n' for name, old in zip(OLD[::2], OLD[1::2])))
    for kind in 'slim', 'fat': subprocess.run(['zic', '-b', kind, '-d', made + kind, folder + '/all'], check=True)
    files = {os.path.relpath(os.path.join(d, f), made + 'slim'): os.path.join(d, f) for d, _, fs in os.walk(made + 'slim') for f in fs}
    # The short form leaves out a last change that moves no clock, as from a summer to what is the usual time from then on; the long one has all
    # years of what goes on for ever.
    found = {name: read(path) for name, path in files.items()}
    for name, (when, which, kinds, rule) in found.items():
        if ',' in rule: continue
        when, which, kinds, rule = read(f'{made}fat/{name}')
        skip = sum(1 for t in when if t < SINCE)
        found[name] = when[skip:], which[skip:], kinds, rule
version = open(source + '/version').read().strip()
listed = {l.split('\t')[2].strip() for l in open(source + '/zone.tab', encoding='utf-8') if l[0] != '#'} - {'Asia/Kolkata'} | set(LISTED)
assert listed <= set(found) and len(listed) == 443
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
head = b''.join(struct.pack('<HH', text(n), z | (0 if n in listed else 0x8000)) for n, z in names.items()) + struct.pack(f'<{len(starts)}H', *starts)
head += b''.join(struct.pack('<lBB', offset, summer, short(name)) for offset, summer, name in kinds.all)
head += b''.join(struct.pack('<H', text(s)) for s in short.all) + b''.join(struct.pack('<H', text(s)) for s in rules.all)
whole = version.encode().ljust(8, b'\0') + struct.pack('<5H', len(names), len(starts), len(kinds.all), len(short.all), len(rules.all))
whole += head + struct.pack('<H', len(texts)) + texts + data
open(out, 'wb').write(whole)
print(f'{version}: {len(names)} names, {len(starts)} zones, {len(whole)} bytes, {len(data)} of them changes')
