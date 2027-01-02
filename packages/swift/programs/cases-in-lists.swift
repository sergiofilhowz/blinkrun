// A list, a dictionary or a tuple of `.case` says nothing of its type by itself: another `return` of the closure does.
indirect enum Case {
    case element(Int, attribute: String? = nil)
    case config([Case])
}
struct Item { var kind: Any; func `as`<T>(_ type: T.Type) -> T? { kind as? T } }
extension [Case] {
    init(items: [Item]) {
        self = items.flatMap {
            if let n = $0.as([Int].self) {
                return n.map { Case.element($0, attribute: "x") }
            }
            if let inner = $0.as([Item].self) {
                let configs = inner.flatMap { one -> [Case] in [Case](items: [one]) }
                return [.config(configs)]
            }
            return []
        }
    }
}
print([Case](items: [Item(kind: [1, 2]), Item(kind: [Item(kind: [3])]), Item(kind: "")]))
let all: [Case] = [1, 2].flatMap {
    if $0 == 1 { return [Case.element(1)] }
    return [.element($0)]
}
print(all)
enum E { case a, b(Int) }
func give<T>(_ n: Int, _ make: (Int) -> T) -> T { make(n) }
for i in 0..<3 {
    print(give(i) { if $0 == 0 { return ["x": E.a] }; if $0 == 1 { return ["y": .b(1), "z": .a] }; return [:] })
    print(give(i) { if $0 == 0 { return (1, E.a) }; if $0 == 1 { return (2, .b(1)) }; return (3, .a) })
    print(give(i) { n -> [E] in if n == 0 { return [.a] }; return [.b(2), .a] })
}
