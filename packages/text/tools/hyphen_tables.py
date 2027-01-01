#!/usr/bin/env python3
"""Writes src/hyphens/<language>_table.kova from TeX's patterns.

    python3 tools/hyphen_tables.py <folder with hyph-en-us.tex, hyph-de-1996.tex, …>

The files are those of https://github.com/hyphenation/tex-hyphen, hyph-utf8/tex/generic/hyph-utf8/patterns/tex. Each says its licence,
and THIRD_PARTY_NOTICES.md has them. An iPhone cuts words of Czech, Hungarian and Romanian too, whose patterns aren't taken: they are
under the GPL, or say nothing.
"""
import os
import re
import sys

LANGUAGES = {
    "en": "en-us", "en_gb": "en-gb", "de": "de-1996", "fr": "fr", "es": "es", "it": "it", "pt": "pt", "nl": "nl",
    "ca": "ca", "da": "da", "el": "el-monoton", "fi": "fi", "hr": "hr", "nb": "no", "pl": "pl", "ru": "ru", "sk": "sk", "sv": "sv", "uk": "uk",
}
EVERY = 16
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "hyphens")


def block(text, name):
    m = re.search(r"\\" + name + r"\s*\{(.*?)\}", text, re.S)
    return m.group(1).split() if m else []


def letters(pattern):
    return re.sub(r"\d", "", pattern).encode()


for name, file in LANGUAGES.items():
    with open(os.path.join(sys.argv[1], f"hyph-{file}.tex"), encoding="utf-8") as f:
        text = re.sub(r"%.*", "", f.read())
    all = {letters(p): p for p in block(text, "patterns")}
    # A word that is cut in its own way is a pattern of the whole word that nothing goes above.
    for word in block(text, "hyphenation"):
        p = "." + "9".join("8".join(part) for part in word.split("-")) + "."
        all[letters(p)] = p
    rows = [all[k] for k in sorted(all)]
    starts, at = [], 0
    for i, row in enumerate(rows):
        if i % EVERY == 0:
            starts.append(at)
        at += len(row.encode()) + 1
    longest = max(len(k) for k in all)
    const = name.upper()
    with open(os.path.join(OUT, f"{name}_table.kova"), "w", encoding="utf-8") as f:
        f.write(f"// Written by tools/hyphen_tables.py out of hyph-{file}.tex: the patterns by their letters, and where each {EVERY}th begins.\n\n")
        f.write(f"pub const {const}_LONGEST: usize = {longest}\n")
        f.write(f"pub const {const}_STARTS: [{len(starts)}]u32 = [\n")
        for i in range(0, len(starts), 12):
            f.write("    " + ", ".join(map(str, starts[i:i + 12])) + ",\n")
        f.write("]\n")
        f.write(f'pub const {const}: String = "' + " ".join(rows) + ' "\n')
    print(name, len(rows), "patterns", at, "bytes", longest)
