# SQLite

`include/sqlite3.h` and `src/sqlite3.c.z` are SQLite 3.54.1 by its authors, who gave it to the public domain. They are made by
`ios/tools/sqlite.py` and are not to be edited: that script says how, with which options, and what it changes.

| | |
| --- | --- |
| From | `sqlite3.c` and `sqlite3.h` of https://sqlite.org/2026/sqlite-amalgamation-3540100.zip |
| SHA3-256 of its `sqlite3.c` | `e2b869d3003b33c942b7dd7063604fbc53553e1b66609570df39b9b7b558ee81`, which is the one in https://sqlite.org/releaselog/3_54_1.html |
| SHA-256 of its `sqlite3.h` | `d6c84557261893439b341d2e6c35187ae3ea24fbfd843ad94616f72d89242b8c` |
| SHA-256 of what is packed in `src/sqlite3.c.z` | `09442a7c99b36b0ad1eabf731922da5c10f8a3479143e697e6b293ffe708bdf3` |
| Left out | The comments |
| Put in | A notice, the options, and a message for who opens a store of Core Data, which is none of SQLite's here |

`import SQLite3` in Swift and `#include <sqlite3.h>` in C bring it. It is unpacked and compiled, function by function as they are called, only for a
program that calls one of its functions.
