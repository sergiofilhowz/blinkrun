// `do throws(E)`, and what `catch` gets of calls and of `throw`
enum E: Error { case a, b }
enum F: Error { case c }
func h(_ x: Int) throws(E) -> Int { if x == 0 { throw .a }; if x == 1 { throw .b }; return x }
func show(_ x: Int) {
    do throws(E) {
        if x == 3 { throw .b }
        print("went", try h(x))
    } catch {
        switch error { case .a: print("a"); case .b: print("b") }
    }
}
for i in 0...4 { show(i) }
func inner(_ x: Int) throws(F) {
    do throws(E) { _ = try h(x) } catch { print("inner", error); throw .c }
    print("past")
}
do { try inner(2); try inner(0) } catch { print(error, type(of: error)) }
// What is thrown by a statement is an `any Error`, whatever it is.
do { throw E.a } catch { let any: any Error = error; print(any is E, type(of: error)) }
do { _ = try h(1) } catch { let it: E = error; print(it, type(of: error)) }
struct Box<G: Error> { var it: G?; var v: Int { get throws(G) { if let it { throw it }; return 7 } } }
do { print(try Box<E>(it: nil).v); print(try Box(it: E.b).v) } catch { print(error) }
print(Box<Never>(it: nil).v)
func twice(_ f: () throws -> Int) rethrows -> Int { do { return try f() + f() } catch { print("once more"); throw error } }
print(twice { 2 }); print((try? twice { try h(1) }) ?? -1)
func all(_ s: AsyncThrowingStream<Int, any Error>) async { do { for try await x in s { print("got", x) } } catch { print("end", error) } }
await all(AsyncThrowingStream { c in c.yield(1); c.yield(2); c.finish(throwing: F.c) })
let t = Task { () throws -> Int in try h(0) }
do { print(try await t.value) } catch { print("task", error) }
let u = Task { 5 }; print(await u.value)
func later() async { defer { print("last") }; async let x = h(1); do { print(try await x) } catch { print("let", error) } }
await later()
