// Swift 6
// `@isolated(any)`: a function says itself which actor it belongs to.
func whose(_ f: @escaping @isolated(any) @Sendable () -> Void) -> String {
    guard let a = f.isolation else { return "nobody's" }
    return a === MainActor.shared ? "the main actor's" : "\(type(of: a))'s"
}
func inherits(@_inheritActorContext _ f: @escaping @isolated(any) @Sendable () -> Void) -> (any Actor)? { f.isolation }
actor Bank {
    var n = 0
    func ask() -> [Bool] { [inherits { print("") } == nil, inherits { self.n += 1 } === self] }
    func bound() {}
    func give() -> Bool { let f: @isolated(any) @Sendable () -> Void = bound; return f.isolation === self }
}
@globalActor actor Shop: GlobalActor { static let shared = Shop() }
@MainActor func onMain() {}
@Shop func inShop() {}
func free() {}
func under(_ a: isolated (any Actor)?) -> Bool { let b = inherits { _ = a }; return b === a }
@MainActor struct Screen { func ask() -> String { inherits {} === MainActor.shared ? "main" : "other" } }
enum Emit {
    case one(@isolated(any) @Sendable () -> Void)
    var isolation: (any Actor)? { switch self { case .one(let f): f.isolation } }
}
func run(_ f: @escaping @isolated(any) @Sendable () async -> Int) async -> (Int, Bool) { (await f(), f.isolation == nil) }
@MainActor func actors() async {
    print(whose {}, whose { @MainActor in }, whose { @Shop in })
    print(whose(onMain), whose(inShop), whose(free))
    let kept: @MainActor @Sendable () -> Void = {}
    print(whose(kept))
    print(await Bank().ask(), await Bank().give())
    print(await under(Bank()), under(nil))
    print(Screen().ask())
    print(Emit.one(onMain).isolation === MainActor.shared, Emit.one {}.isolation == nil)
    print(await run { @MainActor in 3 }, await run { 4 })
}
await actors()
