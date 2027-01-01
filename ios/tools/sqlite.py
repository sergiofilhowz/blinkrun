#!/usr/bin/env python3
"""Makes what `import SQLite3` is of SQLite's own source, which nobody edits by hand here:

  curl -O https://sqlite.org/2026/sqlite-amalgamation-3540000.zip -O https://sqlite.org/2026/sqlite-src-3540000.zip
  python3 ios/tools/sqlite.py sqlite-amalgamation-3540000.zip sqlite-src-3540000.zip

writes ios/lib/C/include/sqlite3.h and ios/lib/C/src/sqlite3.c.z, and into ios/lib/C/SQLITE.md what they were made of. The
sources lose their comments, which are more than half of them; the notice, the options below, one message of ours and two
extensions that the library of iOS has are put before and into sqlite3.c, and a `-wal` stays as it does there.

`DELETE … LIMIT` is no option of sqlite3.c, but of the program that writes the parser in it. That is SQLite's own too, in the
second file, and our C compiler runs it (packages/swift/kova-out/release/cc): what it writes without the option has to be what
is in sqlite3.c already.
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import zipfile
import zlib

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
C = os.path.join(HERE, 'lib', 'C')

# The version that iOS 26 has. SHA3-256 of sqlite3.c, as https://sqlite.org/releaselog/3_54_0.html has it: whoever takes another
# version writes its down.
VERSION, SUM = '3.54.0', '8efd453d08a7cfc4c79de5923153036cdc4dcaa254d4f1e617be6a2a98828f9e'

NOTICE = '''/* SQLite {version}, https://sqlite.org. The author disclaims copyright to this source code. In place of a legal notice, here is a
   blessing: May you do good and not evil. May you find forgiveness for yourself and forgive others. May you share freely, never
   taking more than you give. Made by ios/tools/sqlite.py, which took the comments out: don't change it here. */
'''

# What the library of iOS is compiled with: what Apple's simulator said to sqlite3_compileoption_get, but for its encryption
# (CODEC, CCCRYPT256, HAS_CODEC_RESTRICTED), MUTEX_UNFAIR and the log of all statements (ENABLE_SQLLOG), which sqlite3.c doesn't
# have, and STMT_SCANSTATUS, which takes the time of each step of a statement and makes all of them slower; and what its
# pragmas said.
OPTIONS = '''
API_ARMOR BYTECODE_VTAB CARRAY COLUMN_METADATA DBSTAT_VTAB FTS3 FTS3_PARENTHESIS FTS3_TOKENIZER FTS4 FTS5 MATH_FUNCTIONS NORMALIZE
PERCENTILE PREUPDATE_HOOK RTREE SESSION SETLK_TIMEOUT SNAPSHOT UNKNOWN_SQL_FUNCTION UPDATE_DELETE_LIMIT'''.split()
VALUES = {
    'THREADSAFE': 2, 'BUG_COMPATIBLE_20160819': 1, 'DEFAULT_AUTOVACUUM': 0, 'DEFAULT_CACHE_SIZE': 128, 'DEFAULT_CKPTFULLFSYNC': 1,
    'DEFAULT_JOURNAL_SIZE_LIMIT': 32768, 'DEFAULT_LEGACY_ALTER_TABLE': 1, 'DEFAULT_LOOKASIDE': '1200,40', 'DEFAULT_MEMSTATUS': 0,
    'DEFAULT_RECURSIVE_TRIGGERS': 0, 'DEFAULT_SYNCHRONOUS': 2, 'DEFAULT_WAL_SYNCHRONOUS': 1, 'DQS': 3,
    'ENABLE_LOCKING_STYLE': 1, 'FAST_SECURE_DELETE': 1,
    'MAX_FUNCTION_ARG': 127, 'MAX_LENGTH': 2147483645, 'MAX_MMAP_SIZE': 20971520, 'MAX_PAGE_COUNT': 1073741823,
    'MAX_SQL_LENGTH': 1000000000, 'MAX_VARIABLE_NUMBER': 500000, 'OMIT_AUTORESET': 1, 'OMIT_LOAD_EXTENSION': 1,
    'STMTJRNL_SPILL': 131072, 'SUBSTR_COMPATIBILITY': 1, 'SYSTEM_MALLOC': 1, 'TEMP_STORE': 1, 'USE_URI': 1,
}
HAVE = 'HAVE_USLEEP HAVE_GMTIME_R HAVE_LOCALTIME_R HAVE_ISNAN HAVE_STRCHRNUL HAVE_FDATASYNC'.split()
# Extensions of SQLite's that iOS has in its library: the file, and what begins it
MORE = [('uuid', 'sqlite3_uuid_init'), ('ieee754', 'sqlite3_ieee_init')]
EXTENSIONS = 'static int (*const sqlite3BuiltinExtensions[])(sqlite3*) = {\n'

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
# On iOS who closes a database last leaves its -wal and -shm there, as `SQLITE_FCNTL_PERSIST_WAL` has it, without being asked.
OPENED = 'pNew->ctrlFlags = (u8)ctrlFlags;\n'
STAYS = 'pNew->ctrlFlags = (u8)ctrlFlags | UNIXFILE_PERSIST_WAL;\n'

COMMENT = re.compile(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', re.S)


def bare(text):
    text = COMMENT.sub(lambda m: m.group(0) if m.group(0)[0] in '"\'' else ' ', text.replace('\r', ''))
    text = re.sub(r'[ \t]+', ' ', text)
    return re.sub(r' ?\n\s*', '\n', text).lstrip()


def begin(name):
    return f'/************** Begin file {name} '


def end(name):
    return f'/************** End of {name} '


def part_of(c, name):
    """Where a file of SQLite's is in sqlite3.c"""
    first = c.index('\n', c.index(begin(name))) + 1
    return first, c.index(end(name))


def parser(source, folder, flags):
    """parse.c and parse.h, as they are in sqlite3.c"""
    cc = os.path.join(os.path.dirname(HERE), 'packages', 'swift', 'kova-out', 'release', 'cc')
    for name in ('tool/lemon.c', 'tool/lempar.c', 'src/parse.y'):
        with open(os.path.join(folder, os.path.basename(name)), 'wb') as f:
            f.write(source.read(source.namelist()[0].split('/')[0] + '/' + name))
    subprocess.run([cc, '--lib=' + C, 'lemon.c', '--', *flags, '-l', 'parse.y'], cwd=folder, check=True, stdout=subprocess.DEVNULL)
    out = [open(os.path.join(folder, name), encoding='utf-8').read() for name in ('parse.c', 'parse.h')]
    c = re.sub(r'^#include .*', r'/* \g<0> */', out[0], flags=re.M)
    return re.sub(r'^(void|int) \*?sqlite3Parser', r'SQLITE_PRIVATE \g<0>', c, flags=re.M), out[1]


def with_limits(c, source):
    """sqlite3.c with a parser that knows `DELETE … LIMIT`"""
    with tempfile.TemporaryDirectory() as folder:
        for flags in ([], ['-DSQLITE_UDL_CAPABLE_PARSER=1']):
            made = parser(source, folder, flags)
            for name, text in zip(('parse.c', 'parse.h'), made):
                first, last = part_of(c, name)
                if (name == 'parse.h' or not flags) and bare(c[first:last]) != bare(text):
                    sys.exit(f'{name} is made in another way than it was')
                c = c[:first] + text + c[last:]
    return c


def extension(source, name, init):
    """A file of ext/misc as a part of sqlite3.c"""
    c = source.read(source.namelist()[0].split('/')[0] + f'/ext/misc/{name}.c').decode('utf-8')
    c = re.sub(r'#include .*\n|#ifdef _WIN32\n.*\n#endif\n|SQLITE_EXTENSION_INIT1\n|SQLITE_EXTENSION_INIT2\(pApi\);', '', c)
    c = re.sub(r'int ' + init + r'\(.*?\)\{', f'static int {init}(sqlite3 *db){{', c, flags=re.S)
    return c.replace('(void)pzErrMsg;', '')


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    with zipfile.ZipFile(sys.argv[1]) as z:
        found = {os.path.basename(n): z.read(n) for n in z.namelist() if n.endswith(('/sqlite3.c', '/sqlite3.h'))}
    if hashlib.sha3_256(found['sqlite3.c']).hexdigest() != SUM:
        sys.exit('this is not sqlite3.c of ' + VERSION)
    c, h = (found[n].decode('utf-8') for n in ('sqlite3.c', 'sqlite3.h'))
    with zipfile.ZipFile(sys.argv[2]) as source:
        c = with_limits(c, source)
        more = ''.join(extension(source, *one) for one in MORE)
    if c.count(EXTENSIONS) != 1:
        sys.exit('the place where extensions are listed has changed')
    c = c.replace(EXTENSIONS, more + EXTENSIONS + ''.join(f'  {init},\n' for _, init in MORE))
    c, h = bare(c), bare(h)
    if c.count(REFUSED) != 1:
        sys.exit('the place where a file is refused has changed')
    if c.count(OPENED) != 1:
        sys.exit('the place where a file is opened has changed')
    notice = NOTICE.format(version=VERSION)
    says = [f'#define SQLITE_ENABLE_{o} 1' for o in OPTIONS] + [f'#define SQLITE_{o} {v}' for o, v in VALUES.items()] + [f'#define {o} 1' for o in HAVE]
    c = notice + '\n'.join(says) + '\n#include <string.h>\n' + MESSAGE + c.replace(REFUSED, TELLS).replace(OPENED, STAYS)
    packed = zlib.compress(c.encode('utf-8'), 9)
    with open(os.path.join(C, 'src', 'sqlite3.c.z'), 'wb') as f:
        f.write(packed)
    with open(os.path.join(C, 'include', 'sqlite3.h'), 'w', encoding='utf-8') as f:
        f.write(notice + h)
    number = ''.join(p.zfill(2) for p in VERSION.split('.')).lstrip('0') + '00'
    with open(os.path.join(C, 'SQLITE.md'), 'w', encoding='utf-8') as f:
        f.write(f'''# SQLite

`include/sqlite3.h` and `src/sqlite3.c.z` are SQLite {VERSION} by its authors, who gave it to the public domain. They are made by
`ios/tools/sqlite.py` and are not to be edited: that script says how, with which options, and what it changes.

| | |
| --- | --- |
| From | `sqlite3.c` and `sqlite3.h` of https://sqlite.org/2026/sqlite-amalgamation-{number}.zip |
| Also from | `tool/lemon.c`, `tool/lempar.c`, `src/parse.y`, `ext/misc/uuid.c` and `ext/misc/ieee754.c` of https://sqlite.org/2026/sqlite-src-{number}.zip |
| SHA3-256 of its `sqlite3.c` | `{SUM}`, which is the one in https://sqlite.org/releaselog/{VERSION.replace('.', '_')}.html |
| SHA-256 of its `sqlite3.h` | `{hashlib.sha256(found['sqlite3.h']).hexdigest()}` |
| SHA-256 of what is packed in `src/sqlite3.c.z` | `{hashlib.sha256(c.encode('utf-8')).hexdigest()}` |
| Left out | The comments |
| Put in | A notice, the options that iOS's library says it has, the parser with `LIMIT` for `DELETE` and `UPDATE`, which these options ask for, two extensions that iOS has, what keeps a `-wal` when its database is closed, as on iOS, and a message for who opens a store of Core Data, which is none of SQLite's here |
| Not as on iOS | The encryption that Apple put in and keeps to itself (`CODEC`, `CCCRYPT256`), `sqlite3_stmt_scanstatus`, and `sqlite3_sourceid`: Apple's is of a day before the release |

`import SQLite3` in Swift and `#include <sqlite3.h>` in C bring it. It is unpacked and compiled, function by function as they are called, only for a
program that calls one of its functions.
''')
    print(f'{VERSION}: {len(c)} bytes, {len(packed)} packed, {len(h)} in the header')


if __name__ == '__main__':
    main()
