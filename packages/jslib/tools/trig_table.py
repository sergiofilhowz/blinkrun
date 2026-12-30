#!/usr/bin/env python3
"""Writes src/fdlibm/trig_table.kova: sine and cosine of k/128 with what a double leaves out,
and the bits of 2/π."""
import pathlib
from decimal import Decimal, getcontext

getcontext().prec = 70


def series(x, start):
    term = Decimal(1) if start == 0 else x
    total, n = Decimal(0), start
    while abs(term) > Decimal(10) ** -65:
        total += term
        term = -term * x * x / ((n + 1) * (n + 2))
        n += 2
    return total


rows = []
for k in range(112):
    x = Decimal(k) / 128
    for exact in (series(x, 1), series(x, 0)):
        high = float(exact)
        rows += [high, float(exact - Decimal(high))]


def arctan_inverse(n, scale):
    total, power, k = 0, scale // n, 0
    while power:
        total += (-power if k % 2 else power) // (2 * k + 1)
        power //= n * n
        k += 1
    return total


BITS = 1280
scale = 1 << (BITS + 128)
pi = 4 * (4 * arctan_inverse(5, scale) - arctan_inverse(239, scale))
inverse = ((scale * scale * 2) // pi) >> 128
words = [f"0x{(inverse >> (BITS - 32 * (i + 1))) & 0xFFFFFFFF:08X}" for i in range(BITS // 32)]
word_lines = ["    " + ", ".join(words[i : i + 8]) + "," for i in range(0, len(words), 8)]
lines = [", ".join(repr(v) for v in rows[i : i + 4]) for i in range(0, len(rows), 4)]
target = pathlib.Path(__file__).parent.parent / "src/fdlibm/trig_table.kova"
target.write_text(
    "// Written by tools/trig_table.py: don't edit.\n\n"
    "// For each k the sine of k/128, what a double leaves out of it, and the same of the cosine.\n"
    f"const TRIG_TABLE: [{len(rows)}]f64 = [\n" + "\n".join(f"    {l}," for l in lines) + "\n]\n\n"
    "// The first bits of 2/π behind the point, in words.\n"
    f"const TWO_OVER_PI: [{len(words)}]u32 = [\n" + "\n".join(word_lines) + "\n]\n"
)
