enum Bad: Error { case no(Int), other }
struct S {
    var v: Int { get throws(Bad) { throw .no(1) } }
    var w: Int { get async throws(Bad) { throw .no(2) } }
    subscript(_ i: Int) -> Int { get throws(Bad) { throw .no(i) } }
    static var s: Int { get throws(Bad) { throw .other } }
}
func r() async -> Result<Int, Bad> { do { return .success(try await S().w) } catch { return .failure(error) } }
do { _ = try S().v } catch { guard case let .no(n) = error else { fatalError() }; print(n) }
do { _ = try S()[5] } catch { if case .no(let n) = error { print(n) } }
do { _ = try S.s } catch { switch error { case .no: print("no"); case .other: print("other") } }
do { let s = S(); _ = [1, try s.v] } catch { print(error == .no(1) ? "one" : "?") }
extension Bad: Equatable {}
print(await r())
func f() throws(Bad) -> Int { try S()[7] + (try S().v) }
do { _ = try f() } catch { print(error) }
