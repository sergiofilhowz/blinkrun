// Closures of several statements that return `[]` or `[:]` in one place and more in another
enum Rule { case named(String) }
struct Failed: Error {}
func rules(_ text: String) throws -> [String] { if text == "-" { throw Failed() }; return [text] }
func show(_ all: [Rule]) { print(all) }

func small(_ all: [Int]) -> [Int] {
    all.flatMap { one in if one > 2 { return [] } else { return [one] } }
}
func large(_ all: [Int]) -> [Int] {
    all.flatMap { one in
        if one > 2 { return [one, one] }
        return []
    }
}
print(small([1, 2, 3]), large([1, 2, 3]))
print(["a", "-"].flatMap { text in do { return try rules(text) } catch { print(error); return [] } })
show([1, 2].flatMap { n in if n == 2 { return [] } else { return [.named("x")] } })
show([1, 2].compactMap { if $0 == 2 { return nil } else { return .named("y") } })
var kept: [Rule] = []
kept.append(contentsOf: [1].compactMap { if $0 == 2 { return nil } else { return .named("z") } })
print(kept)
print([1, 2].map { n in if n == 2 { return [:] }; return ["a": n] })
print([1, 2].map { n in if n == 2 { return (n, []) }; return (n, [n]) })
print([1, 2].map { n in if n == 2 { return [] }; return Set([n]) })
print(["a,b"].map { text in
    let parts = text.split(separator: ",")
    return parts.map(String.init)
})
