// How a builder puts the ways of an `if` or a `switch` together: as a tree, and as an optional around all of it.
enum Tree: CustomStringConvertible { case leaf(String); indirect case l(Tree), r(Tree), o(Tree?), b([Tree]), a(Tree)
    var description: String { switch self { case .leaf(let s): s; case .l(let t): "L\(t)"; case .r(let t): "R\(t)"; case .o(let t): "O(\(t.map { "\($0)" } ?? "-"))"; case .b(let t): "\(t)"; case .a(let t): "A\(t)" } } }
@resultBuilder enum B { static func buildExpression(_ s: String) -> Tree { .leaf(s) }; static func buildBlock(_ t: Tree...) -> Tree { t.count == 1 ? t[0] : .b(t) }; static func buildEither(first t: Tree) -> Tree { .l(t) }; static func buildEither(second t: Tree) -> Tree { .r(t) }; static func buildOptional(_ t: Tree?) -> Tree { .o(t) }; static func buildLimitedAvailability(_ t: Tree) -> Tree { .a(t) } }
func made(@B _ f: () -> Tree) { print(f()) }
func k(_ n: Int) {
    made { if n == 0 { "a" } }
    made { if n == 0 { "a" } else { "b" } }
    made { if n == 0 { "a" } else if n == 1 { "b" } }
    made { if n == 0 { "a" } else if n == 1 { "b" } else { "c" } }
    made { if n == 0 { "a" } else if n == 1 { "b" } else if n == 2 { "c" } }
    made { if n == 0 { "a" } else if n == 1 { "b" } else if n == 2 { "c" } else { "d"; "e" } }
    made { switch n { case 0: "a"; case 1: "b"; case 2: "c"; case 3: "d"; default: "e" } }
    made { switch n { default: "e" } }
    made { switch n { case 0: "a"; default: "e" } }
    made { switch n { case 0: "a"; case 1: "b"; case 2: "c"; case 3: "d"; case 4: "e"; case 5: "f"; default: "g" } }
    made { if #available(iOS 15, *) { "a" } }
    made { if #available(iOS 15, *), n == 0 { "a" } else { "b" } }
    made { if n == 0 { "a" } else if #available(iOS 15, *) { "b" } else { "c" } }
    made { if #unavailable(iOS 15) { "a" } else { "b" } }
    made { if n == 0, #unavailable(iOS 15) { "a" } else if n == 1 { "b" } else { "c" } }
}
@resultBuilder enum G { static func buildBlock<T>(_ t: T) -> T { t }; static func buildEither<A, B>(first a: A) -> Either<A, B> { .a(a) }; static func buildEither<A, B>(second b: B) -> Either<A, B> { .b(b) }; static func buildIf<T>(_ t: T?) -> T? { t } }
enum Either<A, B> { case a(A), b(B) }
func typed<T>(@G _ f: () -> T) { print(T.self, f()) }
func g(_ n: Int) {
    typed { if n == 0 { 1 } else if n == 1 { "b" } else { 2.5 } }
    typed { if n == 0 { 1 } else if n == 1 { "b" } }
    typed { switch n { case 0: 1; case 1: "b"; case 2: true; case 3: 1.5; default: Character("c") } }
    typed { if n == 0 { if n == 1 { 5 } } else { [1] } }
}
(0..<7).forEach(k); (0..<5).forEach(g)
