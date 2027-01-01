// A closure of a function that never comes back, which has others of its name
func stopHere(_ m: String) -> Never { print(m); exitNow() }
func stopHere<E: Error>(_ e: E) -> Never { stopHere("\(e)") }
func exitNow() -> Never { fatalError() }
struct Empty { var n: Int { stopHere("no") }; func f() -> String { stopHere("no") } }
func neverComing() {
    let c: () -> Int = { stopHere("no") }
    let d: (Int) throws -> [String] = { _ in stopHere("no") }
    print(type(of: c), type(of: d))
}
neverComing()
