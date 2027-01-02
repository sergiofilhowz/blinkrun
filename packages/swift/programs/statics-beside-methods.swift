// A static function and a method of one name: `.merge(…)` is the one that gives what is asked for, and a closure in it with several statements knows what it gives.
struct Effect<Action> {
    var said: [String] = []
    static var none: Self { Self() }
    static func say(_ s: String) -> Self { Self(said: [s]) }
    static func merge(_ all: Self...) -> Self { Self(said: ["each"] + all.flatMap(\.said)) }
    static func merge(_ all: some Sequence<Self>) -> Self { Self(said: ["all"] + all.flatMap(\.said)) }
    func merge(with other: Self) -> Self { Self(said: said + ["with"] + other.said) }
    func twice(_ n: Int) -> [String] { Array(repeating: said.joined(), count: n) }
    static func twice(_ s: Self) -> Int { s.said.count * 2 }
}
func effects(_ x: [Int]) -> Effect<Int> { .merge(x.map { n in let s = "\(n)"; return n == 2 ? .none : .say(s) }) }
func chained(_ x: Set<Int>) -> Effect<Int> { .merge(x.map { n in let s = "\(n)"; return .say(s).merge(with: .merge(.none, .say("b"))) }) }
func halves() {
    let e = Effect<Int>.say("e")
    print(effects([1, 2, 3]).said, chained([4]).said)
    print(Effect.merge(e)(.say("f")).said, Effect.merge(e).said, Effect.merge(e, e).said)
    let half: (Effect<Int>) -> Effect<Int> = Effect.merge(e), whole: (Effect<Int>) -> (Effect<Int>) -> Effect<Int> = Effect.merge
    print(half(.say("g")).said, whole(e)(.say("h")).said)
    let n: Int = Effect.twice(e), l: [String] = Effect.twice(e)(2), t: (Int) -> [String] = Effect.twice(e)
    print(n, l, t(1), Effect.twice(e) + 1)
}
halves()
