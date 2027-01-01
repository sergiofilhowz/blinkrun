protocol Handler { var meta: [String: String] { get set }; subscript(key k: String) -> String? { get set } }
struct Counting: Handler {
    final class Box { var meta: [String: String] = [:]; var copies = 0 }
    private var box = Box()
    var copies: Int { box.copies }
    var meta: [String: String] { get { box.meta } set { unique(); box.meta = newValue } }
    subscript(key k: String) -> String? { get { box.meta[k] } set { unique(); box.meta[k] = newValue } }
    private mutating func unique() {
        if !isKnownUniquelyReferenced(&self.box) { let c = Box(); c.meta = box.meta; c.copies = box.copies + 1; self.box = c }
    }
}
final class Storage { var handler: any Handler; init(_ h: any Handler) { handler = h }; func copy() -> Storage { Storage(handler) } }
struct Logger {
    var storage = Storage(Counting())
    var handler: any Handler {
        _read { yield storage.handler }
        set { if !isKnownUniquelyReferenced(&storage) { storage = storage.copy() }; storage.handler = newValue }
        _modify { if !isKnownUniquelyReferenced(&storage) { storage = storage.copy() }; yield &storage.handler }
    }
    subscript(key k: String) -> String? { get { handler[key: k] } set { handler[key: k] = newValue } }
}
var h: any Handler = Counting()
h[key: "a"] = "1"; h[key: "b"] = "1"; h.meta["c"] = "2"
print((h as! Counting).copies)
var l = Logger()
for i in 0..<5 { l[key: "k\(i)"] = "v" }
print((l.handler as! Counting).copies)
var m = l
for i in 0..<5 { m[key: "k\(i)"] = "w" }
print((m.handler as! Counting).copies, (l.handler as! Counting).copies, l[key: "k0"]!)
