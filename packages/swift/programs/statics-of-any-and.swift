// Static members of `any (A & B).Type`, from an extension for what is both
protocol Fetched {}
protocol Made { init?(_ n: Int) }
extension Fetched where Self: Made {
    static func sure(_ n: Int) throws -> Self { Self(n)! }
    static func maybe(_ n: Int) throws -> Self? { Self(n) }
}
struct Row: Fetched, Made { var n: Int; init?(_ n: Int) { if n < 0 { return nil }; self.n = n } }
func maybeMade<T>(_ t: T.Type, _ n: Int) throws -> T? {
    if let type = T.self as? any (Fetched & Made).Type { return try type.maybe(n) as! T? }
    return nil
}
func surelyMade<T>(_ t: T.Type, _ n: Int) throws -> T? {
    guard let type = t as? any (Fetched & Made).Type else { return nil }
    return try type.sure(n) as? T
}
func statics() {
    print((try? maybeMade(Row.self, 3)) as Any, (try? maybeMade(Row.self, -3)) as Any, (try? maybeMade(Int.self, 3)) as Any, (try? surelyMade(Row.self, 4)) as Any)
}
statics()
