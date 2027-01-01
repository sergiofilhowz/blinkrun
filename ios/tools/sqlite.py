#!/usr/bin/env python3
"""Makes what `import SQLite3` is of SQLite's own source, which nobody edits by hand here:

  curl -O https://sqlite.org/2026/sqlite-amalgamation-3540100.zip
  python3 ios/tools/sqlite.py sqlite-amalgamation-3540100.zip

writes ios/lib/C/include/sqlite3.h and ios/lib/C/src/sqlite3.c.z, and into ios/lib/C/SQLITE.md what they were made of. The
sources lose their comments, which are more than half of them; the notice, the options below and one message of ours are put
before and into sqlite3.c. Run packages/ios/tools/embed.py after it if a name has changed.
"""
import hashlib
import os
import re
import sys
import zipfile
import zlib

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
C = os.path.join(HERE, 'lib', 'C')

# SHA3-256 of sqlite3.c, as https://sqlite.org/releaselog/3_54_1.html has it: whoever takes another version writes its down.
VERSION, SUM = '3.54.1', 'e2b869d3003b33c942b7dd7063604fbc53553e1b66609570df39b9b7b558ee81'

NOTICE = '''/* SQLite {version}, https://sqlite.org. The author disclaims copyright to this source code. In place of a legal notice, here is a
   blessing: May you do good and not evil. May you find forgiveness for yourself and forgive others. May you share freely, never
   taking more than you give. Made by ios/tools/sqlite.py, which took the comments out: don't change it here. */
'''

# What the library of iOS is compiled with, as far as a program can tell.
OPTIONS = '''
API_ARMOR COLUMN_METADATA DBSTAT_VTAB FTS3 FTS3_PARENTHESIS FTS3_TOKENIZER FTS4 FTS5 NORMALIZE PREUPDATE_HOOK RTREE SESSION SNAPSHOT
UNKNOWN_SQL_FUNCTION'''.split()
VALUES = {'THREADSAFE': 2, 'DEFAULT_MEMSTATUS': 0, 'OMIT_LOAD_EXTENSION': 1, 'USE_URI': 1, 'TEMP_STORE': 1, 'DEFAULT_WAL_SYNCHRONOUS': 1}
HAVE = 'HAVE_USLEEP HAVE_GMTIME_R HAVE_LOCALTIME_R HAVE_ISNAN HAVE_STRCHRNUL HAVE_FDATASYNC'.split()

# Core Data's store is no database here, and who opens it as one hears why.
MESSAGE = '''#include <stdio.h>
static void storeOfCoreData(const void *page, const char *at) {
  static int said;
  if (memcmp(page, "blinkrun store ", 15) == 0 && !said++)
    fprintf(stderr, "not ready: SQLite opens %s, which is a store of Core Data or SwiftData: blinkrun keeps these in a form of its own\\n", at);
}
'''
REFUSED = 'if( memcmp(page1, zMagicHeader, 16)!=0 ){\n'
TELLS = REFUSED + 'storeOfCoreData(page1, sqlite3PagerFilename(pBt->pPager, 0));\n'

COMMENT = re.compile(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', re.S)


def bare(text):
    text = COMMENT.sub(lambda m: m.group(0) if m.group(0)[0] in '"\'' else ' ', text.replace('\r', ''))
    text = re.sub(r'[ \t]+', ' ', text)
    return re.sub(r' ?\n\s*', '\n', text).lstrip()


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    with zipfile.ZipFile(sys.argv[1]) as z:
        found = {os.path.basename(n): z.read(n) for n in z.namelist() if n.endswith(('/sqlite3.c', '/sqlite3.h'))}
    if hashlib.sha3_256(found['sqlite3.c']).hexdigest() != SUM:
        sys.exit('this is not sqlite3.c of ' + VERSION)
    c, h = (bare(found[n].decode('utf-8')) for n in ('sqlite3.c', 'sqlite3.h'))
    if c.count(REFUSED) != 1:
        sys.exit('the place where a file is refused has changed')
    notice = NOTICE.format(version=VERSION)
    says = [f'#define SQLITE_ENABLE_{o} 1' for o in OPTIONS] + [f'#define SQLITE_{o} {v}' for o, v in VALUES.items()] + [f'#define {o} 1' for o in HAVE]
    c = notice + '\n'.join(says) + '\n#include <string.h>\n' + MESSAGE + c.replace(REFUSED, TELLS)
    packed = zlib.compress(c.encode('utf-8'), 9)
    with open(os.path.join(C, 'src', 'sqlite3.c.z'), 'wb') as f:
        f.write(packed)
    with open(os.path.join(C, 'include', 'sqlite3.h'), 'w', encoding='utf-8') as f:
        f.write(notice + h)
    with open(os.path.join(C, 'SQLITE.md'), 'w', encoding='utf-8') as f:
        f.write(f'''# SQLite

`include/sqlite3.h` and `src/sqlite3.c.z` are SQLite {VERSION} by its authors, who gave it to the public domain. They are made by
`ios/tools/sqlite.py` and are not to be edited: that script says how, with which options, and what it changes.

| | |
| --- | --- |
| From | `sqlite3.c` and `sqlite3.h` of https://sqlite.org/2026/sqlite-amalgamation-{''.join(p.zfill(2) for p in VERSION.split('.')).lstrip('0')}00.zip |
| SHA3-256 of its `sqlite3.c` | `{SUM}`, which is the one in https://sqlite.org/releaselog/{VERSION.replace('.', '_')}.html |
| SHA-256 of its `sqlite3.h` | `{hashlib.sha256(found['sqlite3.h']).hexdigest()}` |
| SHA-256 of what is packed in `src/sqlite3.c.z` | `{hashlib.sha256(c.encode('utf-8')).hexdigest()}` |
| Left out | The comments |
| Put in | A notice, the options, and a message for who opens a store of Core Data, which is none of SQLite's here |

`import SQLite3` in Swift and `#include <sqlite3.h>` in C bring it. It is unpacked and compiled, function by function as they are called, only for a
program that calls one of its functions.
''')
    print(f'{VERSION}: {len(c)} bytes, {len(packed)} packed, {len(h)} in the header')


if __name__ == '__main__':
    main()
