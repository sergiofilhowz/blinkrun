#!/usr/bin/env python3
"""Writes src/segment/<language>_words.kova from ICU's dictionaries of languages that have no blanks between words.

    python3 -I tools/word_tables.py <folder with thaidict.txt, laodict.txt, khmerdict.txt, burmesedict.txt> <src/segment>

The files are ICU 77's, icu4c/source/data/brkitr/dictionaries; THIRD_PARTY_NOTICES.md has their licences.
A dictionary is a graph whose ends are shared too. Each way from a letter to the next is five digits to the base 57, from `#` on,
the highest first: the place where the ways from there begin, times 512; 256 if a word may end there, 128 if it is the last way
from its place, and the letter, counted from the first of its block.
"""
import os
import sys

LANGUAGES = {"thai": ("thaidict", 0xE00), "lao": ("laodict", 0xE80), "khmer": ("khmerdict", 0x1780), "burmese": ("burmesedict", 0x1000)}
sys.setrecursionlimit(10000)


def words(path):
    out = set()
    with open(path, encoding="utf-8-sig") as f:
        for line in f:
            line = line.split("#")[0].strip()
            if line:
                out.add(line.split()[0])
    return sorted(out)


def graph(all):
    nodes, known = [], {}

    def build(depth, low, high):
        ends = len(all[low]) == depth
        low += ends
        ways = []
        while low < high:
            after = low
            while after < high and all[after][depth] == all[low][depth]:
                after += 1
            ways.append((all[low][depth],) + build(depth + 1, low, after))
            low = after
        key = tuple(ways)
        if key not in known:
            known[key] = len(nodes)
            nodes.append(key)
        return known[key], ends

    return nodes, build(0, 0, len(all))[0]


for name, (file, first) in LANGUAGES.items():
    # A word with a joiner in it is never found: a joiner ends the stretch of letters that is looked at.
    nodes, root = graph([w for w in words(os.path.join(sys.argv[1], file + ".txt")) if all(first <= ord(c) < first + 128 for c in w)])
    # The root comes first; what has no ways on is at 0 too, and nothing goes there.
    order = [root] + [i for i in range(len(nodes)) if i != root and nodes[i]]
    at, place = {}, 0
    for i in order:
        at[i] = place
        place += len(nodes[i])
    out = []
    for i in order:
        for k, (c, to, ends) in enumerate(nodes[i]):
            letter = ord(c) - first
            n = at.get(to, 0) * 512 + ends * 256 + (k == len(nodes[i]) - 1) * 128 + letter
            digits = ""
            for _ in range(5):
                digits = chr(35 + n % 57) + digits
                n //= 57
            assert n == 0
            out.append(digits)
    with open(os.path.join(sys.argv[2], name + "_words.kova"), "w", encoding="utf-8") as f:
        f.write(f"// Written by tools/word_tables.py out of ICU's {file}.txt; it says how this is to be read.\n\n")
        f.write(f'pub const {name.upper()}_WORDS: String = "' + "".join(out) + '"\n')
    print(name, len(out), "ways", len(out) * 5, "bytes")
