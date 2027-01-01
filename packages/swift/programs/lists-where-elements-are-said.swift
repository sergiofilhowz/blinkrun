protocol Block { var name: String { get } }
struct P: Block { var name = "p" }
func plain(_ c: some Sequence<Block>) { print("plain", type(of: c)) }
func made<C: Sequence>(_ c: C) where C.Element == Block { print("made", type(of: c)) }
func all<C: Collection>(_ c: C) where C.Element == Any { print("all", type(of: c)) }
func opt<C: Collection>(_ c: C) where C.Element == Int? { print("opt", type(of: c)) }
struct Q { init(_ c: some Sequence<Block>) { print("Q some") }; init(_ c: Block...) { print("Q list", c.count) } }
let ps = [P(), P()]
plain(ps); made(ps); all(ps); opt([1, 2])
let ns = [1, 2]
opt(ns)
made(Array(repeating: P(), count: 2))
made([P(), P()])
_ = Q(ps); _ = Q([P()]); _ = Q(P())
all(ns.map { $0 })
class A {}; class B: A {}
func above<C: Sequence>(_ c: C) where C.Element == A { print("above", type(of: c)) }
above([B()]); let bs = [B()]; above(bs)
