#!/usr/bin/env python3
"""Where the months of the calendars begin that go by the moon, as ICU reckons them: run with the library of ICU 78 that this system has.

    python3 -I tools/almanac_table.py > ../../ios/lib/Foundation/AlmanacTables.swift

A year takes four letters (three in the Islamic calendars), six bits each, the first the highest: a bit for each month, 1 when it has 30 days and not 29, the first month the lowest;
then, in the Chinese one, four bits that say which month in a row is a leap one; then how many days the year begins after 20 January, or after what the mean moon says less 8."""
import ctypes, ctypes.util, glob

lib = glob.glob('/usr/lib/*/libicui18n.so.78')[0]
icu = ctypes.CDLL(lib)
LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
# The years of the Chinese calendar whose moons or leap month a simulator of iOS 27.2 has on another day than ICU 78.3, of all from 1600 to 2308: as almanacs in print have them.
PHONE = {1914: 'Sq2G', 1915: 'KrQZ', 1916: 'FagP', 1917: 'LaTD', 1920: 'Nkgf', 1922: 'aTWI', 1953: 'FsgZ', 1954: 'NpQO', 1955: 'dSkE', 1987: 'FtXJ', 1998: 'WyWI', 2012: 'KrVD', 2018: 'NSgb',
         2026: 'HJQc', 2027: 'GSwR', 2029: 'MqwY', 2030: 'FWgO', 2070: 'LSgW', 2097: 'LJQX'}
# And those of the Islamic one that goes by the moon itself, from 1000 to 1672.
PHONE_ISLAMIC = {1360: 'KtH', 1376: 'raH', 1448: 'W0I', 1510: 'KtH', 1518: 'q1H'}
YEAR, MONTH, DAY, EXTENDED, LEAP = 1, 2, 5, 19, 22


class Calendar:
    def __init__(self, kind):
        e = ctypes.c_int(0); icu.ucal_open_78.restype = ctypes.c_void_p
        zone = (ctypes.c_uint16 * 4)(*map(ord, 'UTC'), 0)
        self.c = ctypes.c_void_p(icu.ucal_open_78(zone, 3, ('en@calendar=' + kind).encode(), 0, ctypes.byref(e))); assert e.value <= 0, e.value

    def at(self, day):
        """Of a day since 1970: year, month from 0, whether it is a leap one, and day."""
        e = ctypes.c_int(0); icu.ucal_setMillis_78(self.c, ctypes.c_double(day * 86400000.0), ctypes.byref(e))
        return tuple(icu.ucal_get_78(self.c, f, ctypes.byref(e)) for f in (EXTENDED, MONTH, LEAP, DAY))


def years(kind, first, last):
    """For each year where it begins, and the months with their lengths."""
    c, out, day = Calendar(kind), {}, first
    while c.at(day)[3] != 1: day += 1
    while day < last:
        y, m, leap, d = c.at(day); assert d == 1
        n = 30 if c.at(day + 29)[3] == 30 else 29
        out.setdefault(y, []).append((day, m, leap, n)); day += n
    return {y: all for y, all in out.items() if all[0][1] == 0 and len(all) >= 12 and y + 1 in out}


def civil(y, m, d):
    import datetime
    return (datetime.date(y, m, d) - datetime.date(1970, 1, 1)).days


def letters(v, n): return ''.join(LETTERS[v >> 6 * i & 63] for i in reversed(range(n)))


def moons(kind):
    out, base = [], None
    for y, all in sorted(years(kind, civil(1599, 12, 1), civil(2402, 1, 1)).items()):
        g = 1970 + round(all[0][0] / 365.2425); base = base or g; assert g == base + len(out), (g, len(out))
        leap = next((i + 1 for i, x in enumerate(all) if x[2]), 0); off = all[0][0] - civil(g, 1, 20); assert 0 <= off < 64 and len(all) == 12 + bool(leap), (y, all)
        out.append(PHONE.get(g) or letters(sum((x[3] == 30) << i for i, x in enumerate(all)) << 10 | leap << 6 | off, 4))
    return base, ''.join(out)


# The first day of the calendar: 16 July 622 of the Julian one.
HIJRA = 1948440 - 2440588


def islamic(kind, first, last):
    got = years(kind, HIJRA + first * 354 - 40, HIJRA + (last + 1) * 355 + 40); out = []
    for y in range(first, last + 1):
        all = got[y]; off = all[0][0] - (HIJRA + (y - 1) * 10631 // 30) + 8; assert 0 <= off < 64 and len(all) == 12, (y, off)
        out.append(kind == 'islamic' and PHONE_ISLAMIC.get(y) or letters(sum((x[3] == 30) << i for i, x in enumerate(all)) << 6 | off, 3))
    return first, ''.join(out)


if __name__ == '__main__':
    print('// Made by packages/text/tools/almanac_table.py, which says how to read it.\n\nenum AlmanacTable {')
    for name, (first, text) in dict(chinese=moons('chinese'), islamic=islamic('islamic', 1000, 1700), ummAlQura=islamic('islamic-umalqura', 1300, 1600)).items():
        print(f'    static let {name}: (first: Int, years: StaticString) = ({first}, "{text}")')
    print('}')
