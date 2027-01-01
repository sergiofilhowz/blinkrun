// What iOS's SQLite is compiled with, as far as statements tell: functions and tables that it has, `LIMIT` for `DELETE`, limits.
import Foundation
import SQLite3

func rows(_ db: OpaquePointer?, _ sql: String) -> String {
    var s: OpaquePointer?, out: [String] = []
    let code = sqlite3_prepare_v2(db, sql, -1, &s, nil)
    if code != SQLITE_OK { return "error \(code) \(sqlite3_extended_errcode(db)) \(String(cString: sqlite3_errmsg(db)))" }
    while true {
        let r = sqlite3_step(s)
        if r != SQLITE_ROW { if r != SQLITE_DONE { out.append("error \(r) \(String(cString: sqlite3_errmsg(db)))") }; break }
        out.append((0..<sqlite3_column_count(s)).map { sqlite3_column_text(s, $0).map { String(cString: $0) } ?? "NULL" }.joined(separator: "|"))
    }
    sqlite3_finalize(s)
    return out.joined(separator: "; ")
}


var db: OpaquePointer?
print("open", sqlite3_open(":memory:", &db), sqlite3_libversion_number(), sqlite3_threadsafe())
for s in [
    "select json('{\"a\":1}'), jsonb('[1]') is not null, '{\"a\":5}'->>'a'",
    "create virtual table f using fts5(x)",
    "create virtual table g using fts4(x)",
    "create virtual table g3 using fts3(x)",
    "create virtual table r using rtree(id, a, b)",
    "create virtual table ge using geopoly(a)",
    "create virtual table d using dbstat",
    "select load_extension('x')",
    "select sqrt(4), pow(2,3), pi()",
    "select soundex('abc')",
    "select \"nothing\"",
    "create table t(\"a\", b, check (a = \"b\"))",
    "select 1 limit 1 offset 0",
    "create table u(a); insert into u values (1)",
    "insert into u values (1),(2),(3)",
    "delete from u order by a limit 1",
    "update u set a = 9 order by a limit 1",
    "select percentile(a, 50) from u",
    "select string_agg(a, ',') from u",
    "select 'ä' like 'Ä', 'a' like 'A'",
    "select unicode('é'), char(233), octet_length('é')",
    "select * from generate_series(1,3)",
    "select a, row_number() over (order by a) from u",
    "create table st(a int) strict",
    "insert into st values ('x')",
    "select 1 is distinct from 2, iif(1,2)",
    "explain query plan select * from u where a = 1",
    "select lower('ÀÉ'), upper('ß')",
    "select unhex('41'), concat('a', null, 'b')",
    "select date('2024-01-31', '+1 month'), strftime('%F %T', 0, 'unixepoch'), timediff('2024-02-01','2024-01-01')",
    "pragma foreign_key_check",
    "select 9007199254740993, 1e400, 0.1+0.2, 1/0",
    "select format('%.3f %s', 1.5, 'x')",
] { print(s, "->", rows(db, s)) }
for p in ["synchronous", "cache_size", "foreign_keys", "auto_vacuum", "secure_delete", "trusted_schema", "legacy_alter_table", "checkpoint_fullfsync", "recursive_triggers", "max_page_count"] { print(p, "=", rows(db, "pragma \(p)")) }
print((0...11).map { sqlite3_limit(db, Int32($0), -1) })
print("open", sqlite3_open_v2("/nowhere/x", &db, SQLITE_OPEN_READWRITE, nil), String(cString: sqlite3_errmsg(db)), String(cString: sqlite3_errstr(14)))
