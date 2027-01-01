#!/usr/bin/env python3
"""Writes data/words.bin out of a dictionary of Hunspell's, here SCOWL's en_US (THIRD_PARTY_NOTICES.md):

    python3 packages/text/tools/words.py /usr/share/hunspell/en_US

Every form of every word, one in a line, sorted by their bytes and packed with Zstandard, without the four bytes that say so. A word that isn't to be
offered in place of another ends in `!`.
"""
import compression.zstd as zstd
import os
import re
import sys


def rules(text):
    """Each flag: whether it stands in front, whether it goes with one at the other end, and what it does."""
    out = {}
    for line in text.split('\n'):
        p = line.split()
        if len(p) < 4 or p[0] not in ('PFX', 'SFX'):
            continue
        if p[1] not in out:
            out[p[1]] = (p[0] == 'PFX', p[2] == 'Y', [])
        else:
            cut, more, where = p[2].replace('0', ''), p[3].replace('0', ''), p[4]
            out[p[1]][2].append((cut, more, re.compile('^' + where if p[0] == 'PFX' else where + '$')))
    return out


def grown(word, rule):
    front, _, ways = rule
    for cut, more, where in ways:
        if where.search(word) and (word.startswith(cut) if front else word.endswith(cut)):
            yield more + word[len(cut):] if front else word[:len(word) - len(cut)] + more


def main():
    base = sys.argv[1]
    with open(base + '.aff', encoding='utf-8') as f:
        known = rules(f.read())
    with open(base + '.dic', encoding='utf-8') as f:
        lines = f.read().split('\n')[1:]
    words, hidden = set(), set()
    for line in lines:
        word, _, flags = line.strip().partition('/')
        # Those with digits are the parts of `21st`, which are for a rule and not for a list.
        if not word or any(c.isdigit() for c in word):
            continue
        forms = {word}
        for a in flags:
            if a not in known:
                continue
            for one in grown(word, known[a]):
                forms.add(one)
                for b in flags:
                    if b in known and known[a][1] and known[b][1] and not known[a][0] and known[b][0]:
                        forms.update(grown(one, known[b]))
        (hidden if '!' in flags else words).update(forms)
    text = '\n'.join(sorted([w for w in words] + [w + '!' for w in hidden - words], key=lambda w: w.encode())) + '\n'
    packed = zstd.compress(text.encode(), options={zstd.CompressionParameter.compression_level: 22, zstd.CompressionParameter.content_size_flag: 1, zstd.CompressionParameter.checksum_flag: 0})[4:]
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'data', 'words.bin'), 'wb') as f:
        f.write(packed)
    print(f'{len(words)} words, {len(hidden - words)} that are not offered, {len(text.encode())} bytes, {len(packed)} packed')


if __name__ == '__main__':
    main()
