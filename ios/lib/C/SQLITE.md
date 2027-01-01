# SQLite

`include/sqlite3.h` and `src/sqlite3.c.z` are SQLite 3.54.0 by its authors, who gave it to the public domain. They are made by
`ios/tools/sqlite.py` and are not to be edited: that script says how, with which options, and what it changes.

| | |
| --- | --- |
| From | `sqlite3.c` and `sqlite3.h` of https://sqlite.org/2026/sqlite-amalgamation-3540000.zip |
| Also from | `tool/lemon.c`, `tool/lempar.c`, `src/parse.y`, `ext/misc/uuid.c` and `ext/misc/ieee754.c` of https://sqlite.org/2026/sqlite-src-3540000.zip |
| SHA3-256 of its `sqlite3.c` | `8efd453d08a7cfc4c79de5923153036cdc4dcaa254d4f1e617be6a2a98828f9e`, which is the one in https://sqlite.org/releaselog/3_54_0.html |
| SHA-256 of its `sqlite3.h` | `cd20a2877bc82b94e36c1093b727dd87cfa3c1d581aac6e240925535cbd90166` |
| SHA-256 of what is packed in `src/sqlite3.c.z` | `216ee8ee035b90c5cd59365d71e0216b7adb7edb2e206b47dd0296283e75e9dd` |
| Left out | The comments |
| Put in | A notice, the options that iOS's library says it has, the parser with `LIMIT` for `DELETE` and `UPDATE`, which these options ask for, two extensions that iOS has, what keeps a `-wal` when its database is closed, as on iOS, and a message for who opens a store of Core Data, which is none of SQLite's here |
| Not as on iOS | The encryption that Apple put in and keeps to itself (`CODEC`, `CCCRYPT256`), `sqlite3_stmt_scanstatus`, and `sqlite3_sourceid`: Apple's is of a day before the release |

`import SQLite3` in Swift and `#include <sqlite3.h>` in C bring it. It is unpacked and compiled, function by function as they are called, only for a
program that calls one of its functions.
