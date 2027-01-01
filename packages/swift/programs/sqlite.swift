// The system's SQLite by its own functions, as apps call them that have no library for it.
import Foundation
import SQLite3

let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

final class Base {
    var db: OpaquePointer?
    init(_ at: String, _ flags: Int32 = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE) { print("open", sqlite3_open_v2(at, &db, flags, nil)) }
    deinit { print("close", sqlite3_close_v2(db)) }
    var said: String { String(cString: sqlite3_errmsg(db)) }

    /// The rows of some SQL, each value with a letter for what it is
    @discardableResult func ask(_ sql: String, _ given: Any?...) -> String {
        var s: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &s, nil) == SQLITE_OK else { return "error \(sqlite3_extended_errcode(db)): \(said)" }
        defer { sqlite3_finalize(s) }
        for (i, v) in given.enumerated() {
            let n = Int32(i + 1)
            switch v {
            case let v as Int: sqlite3_bind_int64(s, n, Int64(v))
            case let v as Double: sqlite3_bind_double(s, n, v)
            case let v as String: sqlite3_bind_text(s, n, v, -1, TRANSIENT)
            case let v as Data: _ = v.withUnsafeBytes { sqlite3_bind_blob(s, n, $0.baseAddress, Int32($0.count), TRANSIENT) }
            default: sqlite3_bind_null(s, n)
            }
        }
        var rows: [String] = []
        while true {
            let code = sqlite3_step(s)
            if code == SQLITE_DONE { return rows.joined(separator: " / ") }
            guard code == SQLITE_ROW else { return (rows + ["error \(sqlite3_extended_errcode(db)): \(said)"]).joined(separator: " / ") }
            rows.append((0..<sqlite3_column_count(s)).map { i in
                switch sqlite3_column_type(s, i) {
                case SQLITE_INTEGER: "i\(sqlite3_column_int64(s, i))"
                case SQLITE_FLOAT: "f\(sqlite3_column_double(s, i))"
                case SQLITE_TEXT: "t" + String(cString: sqlite3_column_text(s, i))
                case SQLITE_BLOB: "b" + Data(bytes: sqlite3_column_blob(s, i), count: Int(sqlite3_column_bytes(s, i))).map { String($0, radix: 16) }.joined(separator: ".")
                default: "null"
                }
            }.joined(separator: ", "))
        }
    }
}

let folder = FileManager.default.temporaryDirectory.appendingPathComponent("sqlite-\(UUID().uuidString)")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let path = folder.appendingPathComponent("a.db").path

func values(_ b: Base) {
    b.ask("create table v (id integer primary key, a, b text not null default 'x' unique)")
    b.ask("insert into v (a, b) values (?, ?)", Int.min, "least")
    b.ask("insert into v (a, b) values (?, ?)", 0.1, "é 日本 👍🏽")
    b.ask("insert into v (a, b) values (?, ?)", Data([0, 255, 7]), "")
    b.ask("insert into v (a, b) values (?, ?)", nil, "none")
    print(b.ask("select * from v"))
    print(b.ask("select typeof(a), length(b), hex(b) from v where id = 2"))
    print(sqlite3_last_insert_rowid(b.db), sqlite3_changes(b.db), sqlite3_total_changes(b.db))
    print(b.ask("insert into v (b) values ('none')"), "|", b.ask("insert into v (b) values (null)"))
    print(b.ask("select nothing from v"), "|", b.ask("selec 1"), "|", b.ask("select * from w"))
}
values(Base(path))

func statements(_ b: Base) {
    var s: OpaquePointer?, rest: UnsafePointer<CChar>?
    let all = "select :a + 1, @b as named; select 2"
    all.withCString {
        print(sqlite3_prepare_v2(b.db, $0, -1, &s, &rest), rest.map { String(cString: $0) } ?? "none")
    }
    print(sqlite3_bind_parameter_count(s), sqlite3_bind_parameter_index(s, "@b"), String(cString: sqlite3_bind_parameter_name(s, 1)), sqlite3_bind_parameter_name(s, 9) == nil)
    for i in 1...3 {
        sqlite3_bind_int(s, 1, Int32(i)); sqlite3_bind_text(s, 2, "n\(i)", -1, TRANSIENT)
        print(sqlite3_step(s) == SQLITE_ROW, sqlite3_column_int(s, 0), String(cString: sqlite3_column_text(s, 1)), String(cString: sqlite3_column_name(s, 1)), sqlite3_reset(s))
    }
    print(sqlite3_bind_int(s, 7, 1), b.said, sqlite3_stmt_readonly(s) != 0, String(cString: sqlite3_sql(s)))
    if let whole = sqlite3_expanded_sql(s) { print(String(cString: whole)); sqlite3_free(whole) }
    print(sqlite3_finalize(s), sqlite3_get_autocommit(b.db))
    var text: UnsafeMutablePointer<CChar>?
    print(sqlite3_exec(b.db, "create table e (x); insert into e values (1), (2); begin; delete from e", { _, _, _, _ in 0 }, nil, &text), sqlite3_get_autocommit(b.db), b.ask("select count(*) from e"))
    print(sqlite3_exec(b.db, "rollback; select x, x * 2 as twice from e", { context, n, values, names in
        context!.assumingMemoryBound(to: Int.self).pointee += Int(n)
        print((0..<Int(n)).map { String(cString: names![$0]!) + "=" + String(cString: values![$0]!) })
        return 0
    }, &seen, &text), seen)
    print(sqlite3_exec(b.db, "insert into nowhere values (1)", nil, nil, &text), text.map { String(cString: $0) } ?? "none"); sqlite3_free(text)
}
var seen = 0
statements(Base(":memory:"))

/// Functions, orders and watchers in Swift
final class Heard { var all: [String] = [] }
func functions(_ b: Base) {
    let heard = Heard(), me = Unmanaged.passUnretained(heard).toOpaque()
    print(sqlite3_create_function_v2(b.db, "joined", -1, SQLITE_UTF8 | SQLITE_DETERMINISTIC, me, { c, n, v in
        let parts = (0..<Int(n)).map { sqlite3_value_type(v![$0]) == SQLITE_NULL ? "-" : String(cString: sqlite3_value_text(v![$0])) }
        Unmanaged<Heard>.fromOpaque(sqlite3_user_data(c)).takeUnretainedValue().all.append("called with \(n)")
        sqlite3_result_text(c, parts.joined(separator: "+"), -1, TRANSIENT)
    }, nil, nil, nil))
    print(b.ask("select joined(1, 'b', null, 2.5), joined()"), heard.all)
    sqlite3_create_function(b.db, "product", 1, SQLITE_UTF8, nil, nil, { c, _, v in
        let at = sqlite3_aggregate_context(c, 16)!.assumingMemoryBound(to: Int64.self)
        if at[1] == 0 { (at[0], at[1]) = (1, 1) }
        at[0] *= sqlite3_value_int64(v![0])
    }, { c in
        let at = sqlite3_aggregate_context(c, 0)?.assumingMemoryBound(to: Int64.self)
        if let at { sqlite3_result_int64(c, at[0]) } else { sqlite3_result_error(c, "nothing to multiply", -1) }
    })
    b.ask("create table n (x, y text)"); b.ask("insert into n values (2, 'b10'), (3, 'B9'), (7, 'a')")
    print(b.ask("select product(x) from n"), "|", b.ask("select product(x) from n where x > 9"))
    sqlite3_create_collation_v2(b.db, "numeric_", SQLITE_UTF8, nil, { _, n, p, m, q in
        let a = String(decoding: UnsafeRawBufferPointer(start: p, count: Int(n)), as: UTF8.self), b = String(decoding: UnsafeRawBufferPointer(start: q, count: Int(m)), as: UTF8.self)
        return Int32(a.lowercased().filter(\.isNumber).count - b.lowercased().filter(\.isNumber).count)
    }, nil)
    print(b.ask("select y from n order by y collate numeric_"), "|", b.ask("select y from n order by y"), "|", b.ask("select y from n order by y collate nocase"))
    heard.all = []
    sqlite3_update_hook(b.db, { me, what, _, table, row in
        Unmanaged<Heard>.fromOpaque(me!).takeUnretainedValue().all.append("\(what == SQLITE_INSERT ? "insert" : what == SQLITE_DELETE ? "delete" : "update") \(String(cString: table!)) \(row)")
    }, me)
    sqlite3_commit_hook(b.db, { me in Unmanaged<Heard>.fromOpaque(me!).takeUnretainedValue().all.append("commit"); return 0 }, me)
    sqlite3_rollback_hook(b.db, { me in Unmanaged<Heard>.fromOpaque(me!).takeUnretainedValue().all.append("rollback") }, me)
    b.ask("insert into n values (1, 'z')"); b.ask("begin"); b.ask("update n set x = 0 where x < 3"); b.ask("rollback"); b.ask("delete from n where x = 7")
    print(heard.all)
    sqlite3_set_authorizer(b.db, { _, what, _, _, _, _ in what == SQLITE_DELETE ? SQLITE_DENY : SQLITE_OK }, nil)
    print(b.ask("delete from n"), "|", b.ask("select count(*) from n"))
}
functions(Base(":memory:"))

/// Two that have the same file open
func sharing() {
    let a = Base(path), b = Base(path)
    print(a.ask("pragma journal_mode = wal"), a.ask("create table s (x)"), FileManager.default.fileExists(atPath: path + "-wal"))
    a.ask("begin immediate"); a.ask("insert into s values (1)")
    print(b.ask("select count(*) from s"), "|", b.ask("begin immediate"), "|", a.ask("commit"), "|", b.ask("select count(*) from s"))
    b.ask("begin"); print(b.ask("select count(*) from s")); a.ask("insert into s values (2)")
    print(b.ask("select count(*) from s"), "|", b.ask("insert into s values (3)"), "|", b.ask("rollback"), b.ask("select count(*) from s"))
    a.ask("savepoint one"); a.ask("delete from s"); a.ask("savepoint two"); a.ask("insert into s values (9)")
    print(a.ask("select * from s"), a.ask("rollback to one"), a.ask("select * from s"), a.ask("release one"))
    sqlite3_busy_timeout(b.db, 50)
    a.ask("begin exclusive"); let from = Date(); print(b.ask("insert into s values (4)"), Date().timeIntervalSince(from) >= 0.05); a.ask("commit")
    print(a.ask("pragma wal_checkpoint(truncate)"), a.ask("pragma integrity_check"))
    let c = Base(path, SQLITE_OPEN_READONLY); print(c.ask("insert into s values (5)"), "|", c.ask("select count(*) from s"))
}
sharing()
print(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted())

/// What it was compiled with
func more(_ b: Base) {
    b.ask("create virtual table words using fts5(title, body, tokenize = 'porter unicode61 remove_diacritics 2')")
    b.ask("insert into words values ('Running', 'the cafés were open'), ('Walks', 'run to the café'), ('Other', 'nothing')")
    print(b.ask("select title, highlight(words, 1, '<', '>') from words where words match 'run OR cafe' order by rowid"), "|", b.ask("select title from words where words match 'title : runs'"))
    b.ask("create virtual table boxes using rtree(id, x0, x1, y0, y1)"); b.ask("insert into boxes values (1, 0, 10, 0, 10), (2, 20, 30, 20, 30)")
    print(b.ask("select id from boxes where x1 >= 5 and x0 <= 15"))
    print(b.ask("select json_extract(?, '$.a[1].b'), json_array(1, 'x', null), json_group_array(value) from json_each('[3, 4]')", "{\"a\": [0, {\"b\": \"c\"}]}"))
    print(b.ask("with recursive f(a, b) as (values (0, 1) union all select b, a + b from f where b < 50) select group_concat(a, ' '), max(b) from f"))
    b.ask("create table p (who, at, much)"); b.ask("insert into p values ('a', 1, 5), ('a', 2, 7), ('b', 1, 1), ('b', 2, 9)")
    print(b.ask("select who, at, sum(much) over (partition by who order by at), rank() over (order by much desc) from p order by who, at"))
    b.ask("create unique index pu on p (who, at)")
    print(b.ask("insert into p values ('a', 1, 100) on conflict (who, at) do update set much = much + excluded.much returning much"))
    print(b.ask("select date('2024-02-28', '+2 days'), strftime('%H:%M', 90061, 'unixepoch'), julianday('2000-01-01')"))
    print(b.ask("select 1 / 2, 1 / 2.0, 7 % 3, 1 / 0, '12abc' + 1, 'a' || 1, 9223372036854775807 + 1, round(2.5), abs(-3), 5 between 1 and 9, 'B' like 'b', 'B' = 'b' collate nocase"))
    b.ask("create trigger t after insert on p begin update p set much = 0 where who = new.who; end"); b.ask("insert into p values ('b', 3, 3)")
    print(b.ask("select sum(much) from p where who = 'b'"))
    b.ask("pragma foreign_keys = on"); b.ask("create table o (id integer primary key)"); b.ask("create table c (o references o on delete cascade)")
    b.ask("insert into o values (1)"); b.ask("insert into c values (1)")
    print(b.ask("insert into c values (2)"), "|", b.ask("delete from o"), b.ask("select count(*) from c"))
}
more(Base(":memory:"))

/// A copy of a database, and a value that is read and written piece by piece
func pieces() {
    let from = Base(path), to = Base(":memory:")
    if let copy = sqlite3_backup_init(to.db, "main", from.db, "main") {
        print(sqlite3_backup_step(copy, -1) == SQLITE_DONE, sqlite3_backup_remaining(copy), sqlite3_backup_finish(copy))
    }
    to.ask("insert into v (a, b) values (zeroblob(6), 'piece')")
    var blob: OpaquePointer?
    print(sqlite3_blob_open(to.db, "main", "v", "a", sqlite3_last_insert_rowid(to.db), 1, &blob), sqlite3_blob_bytes(blob))
    print(sqlite3_blob_write(blob, [1, 2, 3] as [UInt8], 3, 2), sqlite3_blob_write(blob, [1, 2, 3] as [UInt8], 3, 5), sqlite3_blob_close(blob))
    print(to.ask("select a from v where b = 'piece'"), from.ask("select count(*) from v"))
    print(String(cString: sqlite3_errstr(SQLITE_CONSTRAINT)), String(cString: sqlite3_errstr(SQLITE_NOTADB)), sqlite3_complete("select 1;"), sqlite3_complete("select"))
}
pieces()
try Data("this is no database, and it's long enough for that to be seen: a header has a hundred bytes, and this has some more of them".utf8).write(to: folder.appendingPathComponent("b.db"))
print(Base(folder.appendingPathComponent("b.db").path).ask("select * from sqlite_master"))
print(Base("/nowhere/at/all.db").said)
try FileManager.default.removeItem(at: folder)
