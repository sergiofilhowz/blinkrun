// Which of several functions takes a closure, by what it throws
enum Mine: Error { case bad }
struct Oth: Error {}
enum I {
    static func pool<T>(_ c: () -> T) -> T { print("none"); return c() }
    static func pool<T>(_ c: () throws(any Error) -> T) throws(any Error) -> T { print("any"); return try c() }
    static func pool<T>(_ c: () throws(Mine) -> T) throws(Mine) -> T { print("mine"); return try c() }
}
func thr(_ n: Int) throws -> Int { if n == 0 { throw Oth() }; return n }
func thm(_ n: Int) throws(Mine) -> Int { if n == 0 { throw .bad }; return n }
func go() throws -> Int? {
    return try I.pool {
        guard 1 == 1 else { return nil }
        let a = try thr(3)
        return a
    }
}
func more() throws {
    _ = try I.pool { () throws -> Int in try thr(3) }
    I.pool { print("x") }
    _ = I.pool { do { return try thm(0) } catch { return 1 } }
}
func soon(_ f: () -> Void) { f() }
func takesAll() {
    soon { do { _ = try thr(0) } catch _ { print("any of them") } }
    soon { do { _ = try thr(0) } catch _ as Mine { print("mine") } catch _ { print("another") } }
    soon { do { _ = try thr(0) } catch _ as any Error { print("as an error") } }
}
func closuresByTheirErrors() {
    takesAll()
    print((try? go()) as Any)
    do { try more(); print("|") } catch { print(error) }
}
closuresByTheirErrors()
