func d<T: Equatable>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String? = nil, operation: (() throws -> Void)? = nil, changes up: (inout T) throws -> Void, f: StaticString = #fileID) { print("sync") }
func d<T: Equatable>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String? = nil, operation: () async throws -> Void, changes up: (inout T) throws -> Void, f: StaticString = #fileID) async { print("async") }
struct U: Equatable { var id = 1 }
struct TT {
func h() { var u = U(); func inc<V>(_ v: inout V, at k: WritableKeyPath<V, Int>) { v[keyPath: k] += 1 }
 d(u) { inc(&u, at: \.id) } changes: { $0.id = 3 } }
func i() { var u = U(); func inc<V>(_ v: inout V, at k: Int) { }
 d(u) { inc(&u, at: 3) } changes: { $0.id = 3 } }
func j() { var u = U(); func inc(_ v: inout U, at k: Int) { }
 d(u) { inc(&u, at: 3) } changes: { $0.id = 3 } }
}
TT().h()
TT().i()
TT().j()
func a(_ m: @autoclosure () -> String? = nil, o: (() -> Void)? = nil, c: () -> Int) { o?(); print("a", m() ?? "-", c()) }
a { print("o") } c: { 3 }
a("x") { 4 }
