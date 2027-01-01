#!/usr/bin/env python3
"""Makes what `import zlib` and `#include <zlib.h>` are of zlib's own source, which nobody edits by hand here:

  curl -O https://zlib.net/fossils/zlib-1.2.12.tar.gz
  python3 -I ios/tools/zlib_source.py zlib-1.2.12.tar.gz

writes ios/lib/C/include/zlib.h and zconf.h, and ios/lib/C/src/zlib.c.z, which is all of it in one file without comments."""
import hashlib
import os
import re
import sys
import tarfile
import zlib

C = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'lib', 'C')
# The version that iOS's library says it is
VERSION, SUM = '1.2.12', '91844808532e5ce316b3c010929493c0244f3d37593afd6de04f71821d5136d9'
# The notice of zlib.h has to stay where its source is, and who changed it has to say so.
NOTICE = '''/* zlib.h -- interface of the 'zlib' general purpose compression library, version {version}. {what} by blinkrun's ios/tools/zlib_source.py:
   don't change it here, and don't take it for the original, which is at https://zlib.net.
{licence}*/
'''
# What packs goes first: `code`, that is a type for what unpacks, is a number there.
FILES = 'zutil.h deflate.h zutil.c adler32.c crc32.c trees.c deflate.c compress.c inftrees.h inflate.h inffast.h inftrees.c inffast.c inflate.c infback.c uncompr.c gzguts.h gzlib.c gzread.c gzwrite.c gzclose.c'.split()
COMMENT = re.compile(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', re.S)
# What 1.2.13 cured: the extra of a header of gzip was written past the room for it.
EXTRA = '''if (state->head != Z_NULL &&
                        state->head->extra != Z_NULL) {
                        len = state->head->extra_len - state->length;
'''
CURED = '''if (state->head != Z_NULL &&
                        state->head->extra != Z_NULL &&
                        (len = state->head->extra_len - state->length) < state->head->extra_max) {
'''


def bare(text):
    text = COMMENT.sub(lambda m: m.group(0) if m.group(0)[0] in '"\'' else ' ', text.replace('\r', ''))
    text = re.sub(r'[ \t]+', ' ', text)
    return re.sub(r' ?\n\s*', '\n', text).lstrip()


def one_file(files):
    # The tables of crc32 are made when the first sum is asked for: written out they would be most of this.
    out = ['#define HAVE_UNISTD_H 1', '#define HAVE_STDARG_H 1', '#define HAVE_VSNPRINTF 1', '#define DYNAMIC_CRC_TABLE 1']
    for name in FILES:
        text = files[name]
        # All is one file, but for the tables that are written in one of their own.
        text = re.sub(r'^\s*#\s*include "(.*?)".*\n', lambda m: files[m[1]] if m[1] in ('inffixed.h', 'trees.h') else '#include "zlib.h"\n' if m[1] == 'zlib.h' else '', text, flags=re.M)
        if name.endswith('.c'):
            # A name that is only for its own file is gone after it.
            text = re.sub(r'\bfixedtables\b', 'fixedtables_' + name[:-2], text)
            made = dict.fromkeys(re.findall(r'^\s*#\s*define\s+(\w+)', COMMENT.sub(' ', text), re.M))
            text += ''.join(f'\n#undef {m}' for m in made if m not in ('ZLIB_INTERNAL', 'DYNAMIC_CRC_TABLE')) + '\n'
            if name == 'compress.c':
                text += ''.join(f'#undef {m}\n' for m in dict.fromkeys(re.findall(r'^\s*#\s*define\s+(\w+)', COMMENT.sub(' ', files['deflate.h']), re.M)))
        out.append(text)
    return '\n'.join(out)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    if hashlib.sha256(open(sys.argv[1], 'rb').read()).hexdigest() != SUM:
        sys.exit('this is not zlib ' + VERSION)
    with tarfile.open(sys.argv[1]) as t:
        files = {os.path.basename(m.name): t.extractfile(m).read().decode('latin-1') for m in t.getmembers() if m.isfile() and m.name.count('/') == 1 and m.name.endswith(('.c', '.h'))}
    if files['inflate.c'].count(EXTRA) != 1:
        sys.exit('the place of the cure has changed')
    files['inflate.c'] = files['inflate.c'].replace(EXTRA, CURED)
    # A module has the names of its header, not of those that this asks for.
    files['zlib.h'] = files['zlib.h'].replace('#include "zconf.h"\n', files['zconf.h'])
    # An iPhone is no Mac of 1995, as later versions know too.
    files['zutil.h'] = files['zutil.h'].replace('#if defined(MACOS) || defined(TARGET_OS_MAC)', '#if defined(MACOS)')
    licence = files['zlib.h'][files['zlib.h'].index('  Copyright (C)'):]
    licence = licence[:licence.index('*/')]
    c = NOTICE.format(version=VERSION, licence=licence, what='Put in one file, without its comments and with one cure,') + bare(one_file(files))
    packed = zlib.compress(c.encode('utf-8'), 9)
    with open(os.path.join(C, 'src', 'zlib.c.z'), 'wb') as f:
        f.write(packed)
    with open(os.path.join(C, 'include', 'zlib.h'), 'w', encoding='utf-8') as f:
        f.write(NOTICE.format(version=VERSION, licence=licence, what='Without its comments,') + bare(files['zlib.h']))
    print(f'{VERSION}: {len(c)} bytes, {len(packed)} packed')


if __name__ == '__main__':
    main()
