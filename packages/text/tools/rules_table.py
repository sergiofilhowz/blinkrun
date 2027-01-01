"""Writes data/rules.bin: the rules by which CLDR writes the text of one script in another (Unicode License v3), from ICU's data.

    python3 -I tools/rules_table.py <ICU's source/data/translit> data/rules.bin

Parts are frames of Zstandard as in kinds.bin. Part 0 has a line for each name in small letters: `latin-ascii 12 >`, file 12 as it stands or backwards (with a dash at the end for what only other rules ask for), or `cyrillic-latin
cyrl-latn`, another name for it. File n is the (n % 1000)th of part n / 1000 + 1, each ending with U+0001: the first part has what programs ask for, and Han
is a part of its own for its size."""
import re, sys
import compression.zstd as zstd

folder, out = sys.argv[1:]
root = open(folder + '/root.txt', encoding='utf-8-sig').read()
root = root[root.index('RuleBasedTransliteratorIDs{'):]

def rules(name):
    """A file's rules without what is only for a reader"""
    lines = []
    for l in open(folder + '/' + name, encoding='utf-8-sig').read().split('\n'):
        kept, quoted, i = '', False, 0
        while i < len(l):
            if l[i] == '\\' and not quoted: kept += l[i:i + 2]; i += 2; continue
            if l[i] == "'": quoted = not quoted
            if l[i] == '#' and not quoted: break
            kept += l[i]; i += 1
        if "'" not in kept: kept = re.sub(r'\s*(→|←|↔|;|(?<!\\)[={}+*])\s*', r'\1', kept)
        if kept.strip(): lines.append(kept.strip())
    return '\n'.join(lines)

files, index, parts = {}, [], [[], [], []]
def number(f):
    if f not in files:
        k = 1 if f == 'Hani_Latn.txt' else 2 if re.match('[a-z]|Hans_Hant|Ethi_|Latn_(Bopo|Ethi)|Zawgyi', f) else 0
        files[f] = k * 1000 + len(parts[k]); parts[k].append(rules(f))
    return files[f]
for name, body in re.findall(r'^        ([^\s{}"]+)\{(.*?)^        \}', root, re.M | re.S):
    if name.count('-') > 1: continue # `und-Latn-t-und-cyrl`: ICU itself does not find these by that name
    if m := re.search(r'alias\{"([^"]+)"\}', body): index.append(f'{name.lower()} {m[1].lower()}')
    else: index.append(f'{name.lower()} {number(re.search(r'\(transliterator\)\{"([^"]+)"', body)[1])} {"<" if "REVERSE" in body else ">"}{" -" if "internal{" in body else ""}')
texts = ['\n'.join(index)] + ['\x01'.join(p) for p in parts]
pack = lambda s: zstd.compress(s.encode(), options={zstd.CompressionParameter.compression_level: 22, zstd.CompressionParameter.content_size_flag: 1, zstd.CompressionParameter.checksum_flag: 0})[4:]
packed = [pack(t) for t in texts]
at = 2 + 3 * (len(packed) + 1)
where = [at + sum(map(len, packed[:i])) for i in range(len(packed) + 1)]
open(out, 'wb').write(len(packed).to_bytes(2, 'little') + b''.join(w.to_bytes(3, 'little') for w in where) + b''.join(packed))
print(len(index), 'names,', len(files), 'files;', *(f'{len(t.encode())} -> {len(p)}' for t, p in zip(texts, packed)))
