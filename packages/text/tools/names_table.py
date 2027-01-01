"""Writes data/names.bin: what Unicode calls each character, from the Unicode Character Database in ICU's data (Unicode License v3).

    python3 -I tools/names_table.py <ICU's source/data/unidata> data/names.bin

It is lines, packed by zstd: a name is that of the character after the one before; `@1F300` says which the next one is; `*52 CJK UNIFIED IDEOGRAPH-`
is as many names in a row that end in the number of their character. After 1000000 (hexadecimal) come the names that correct one with a mistake."""
import re, sys
import compression.zstd as zstd

folder, out = sys.argv[1:]
names, first = {}, None
for l in open(folder + '/UnicodeData.txt', encoding='ascii'):
    c, n = l.split(';')[:2]; c = int(c, 16)
    if n.endswith(', First>'): first = c
    elif n.endswith(', Last>'):
        # Syllables of Hangul are called by their letters, which the reader does by itself.
        kind = 'CJK UNIFIED IDEOGRAPH-' if 'CJK Ideograph' in n else 'TANGUT IDEOGRAPH-' if 'Tangut' in n else None
        if kind: names.update((x, f'{kind}{x:04X}') for x in range(first, c + 1))
    elif n[0] != '<': names[c] = n
for l in open(folder + '/ppucd.txt', encoding='utf-8'):
    m = re.match(r'cp;([0-9A-F]+);.*Name_Alias=(?:[^;]*,)?correction=([^;,]+)', l)
    if m: names[0x1000000 + int(m[1], 16)] = m[2]

lines, next_one, row = [], 0, None
for c, n in sorted(names.items()):
    ends = re.fullmatch(r'(.*-)%04X' % c, n)
    if c != next_one: lines.append(f'@{c:X}'); row = None
    next_one = c + 1
    if ends and row and row[1] == ends[1]: row[0] += 1; continue
    row = [1, ends[1]] if ends else None
    lines.append(row or n)
text = '\n'.join(l if isinstance(l, str) else f'*{l[0]:X} {l[1]}' for l in lines) + '\n'
packed = zstd.compress(text.encode(), options={zstd.CompressionParameter.compression_level: 22, zstd.CompressionParameter.window_log: 20, zstd.CompressionParameter.content_size_flag: 1, zstd.CompressionParameter.checksum_flag: 0})
# Every frame has the same first four bytes.
open(out, 'wb').write(packed[4:])
print(len(names), 'names,', len(text), 'bytes as lines,', len(packed), 'packed')
