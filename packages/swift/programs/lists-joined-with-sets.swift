// A list whose kind is said by what comes after it, and things that are there no more.
struct Kept { var all: Set<Int> }
struct Old { func make(_ body: (Int) -> Void) -> Int { body(1); return 1 } }
struct New { func make(_ body: (Int) -> Void) -> Int { body(2); return 2 } }
struct Maker {}
protocol Making {}
extension Maker: Making {
    @available(iOS, obsoleted: 14.0, message: "it is in the library now") var it: Old { Old() }
    @available(*, unavailable) func that() -> Old { Old() }
}
extension Making {
    var it: New { New() }
    func that() -> New { New() }
}

enum Size: String { case small = "s", wide }
extension Optional where Wrapped: RawRepresentable, Wrapped.RawValue: Equatable {
    static func == (left: Optional, right: Wrapped.RawValue?) -> Bool { left?.rawValue == right }
}

func joined() {
    let one: Int? = 3, set: Set<Int> = [1, 2], kept = [Kept(all: set)]
    let a = one.map { [$0] } ?? set
    let b = one.map { set.contains($0) ? [$0] : [] } ?? set
    let c = one.map { kept[0].all.contains($0) ? [] : [$0] } ?? kept[0].all
    print(a, type(of: b), b.count, c)
    var seen: [Int] = [], last: Int! = 0
    last = Maker().it.make { seen.append($0) }
    print(last!, seen, Maker().that().make { _ in })
    let size = Size.small, text = "s"
    print(size == text, Size.wide == text, (nil as Size?) == text)
}
joined()
