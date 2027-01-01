import Foundation
func on() -> String { Thread.isMainThread ? "main" : "off" }
func free() async -> String { on() }
func finish(_ f: @escaping @MainActor () async -> Void) { var done = false; Task { @MainActor in await f(); done = true }; while !done { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) } }
func takes(_ f: () async -> String) async -> String { on() + "/" + (await f()) + "/" + on() }
func takesS(_ f: @Sendable () async -> String) async -> String { on() + "/" + (await f()) + "/" + on() }
func takesM(_ f: @MainActor () async -> String) async -> String { on() + "/" + (await f()) + "/" + on() }
@MainActor func mainTakes(_ f: () async -> String) async -> String { on() + "/" + (await f()) + "/" + on() }
func inherits(@_inheritActorContext _ f: @escaping @Sendable () async -> String) async -> String { on() + "/" + (await f()) + "/" + on() }
func sameActor(isolation: isolated (any Actor)? = #isolation) async -> String { on() }
@MainActor class V {
    func all() async {
        func local() async -> String { on() }
        func localS() -> String { on() }
        @Sendable func localSend() async -> String { on() }
        print("1", await local(), localS(), await localSend())
        print("2", await takes { on() }, await takesS { on() }, await takesM { on() }, await mainTakes { on() }, await inherits { on() })
        print("3", await takes(free), await takes(self.me), await mainTakes(free), await sameActor(), on())
        let k = { () async -> String in on() }; print("4", await k(), await takes(k))
        lazy var z = on(); print("5", z)
        print("6", await Nest().go(), await Nest.stat(), await V.stat(), await nope(), on())
        print("7", await [1, 2].asyncMap { _ in on() }, on())
        let t = Task { [weak self] in _ = self; return on() }; print("8", await t.value)
        await withTaskGroup(of: Void.self) { g in for _ in 0..<1 { g.addTask { [self] in let a = on(); let b = await me(); print("9", a, b, on()) } } }
        print("10", await Task { await free() + on() }.value)
        NotificationCenter.default.addObserver(forName: .init("x"), object: nil, queue: .main) { _ in print("11", on()); Task { print("12", on()) } }
        NotificationCenter.default.post(name: .init("x"), object: nil); await Task.yield(); await Task.yield(); try? await Task.sleep(nanoseconds: 5_000_000)
        DispatchQueue.main.async { Task { print("13", on()) } }; DispatchQueue.main.asyncAfter(deadline: .now()) { Task { print("14", on()) } }; try? await Task.sleep(nanoseconds: 5_000_000)
        Timer.scheduledTimer(withTimeInterval: 0, repeats: false) { _ in print("15", on()); Task { print("16", on()) } }; try? await Task.sleep(nanoseconds: 9_000_000)
        let c = await { () async -> String in on() }(); print("17", c)
        do { try await fails() } catch { print("18", on()) }
        for await x in Seq() { print("19", x, on()) }
        print("20", await lot, await Self.slot)
    }
    func me() async -> String { on() }
    nonisolated func nope() async -> String { await self.me() + on() }
    static func stat() async -> String { on() }
    var lot: String { get async { on() } }
    nonisolated static var slot: String { get async { on() } }
    nonisolated func fails() async throws { throw CancellationError() }
    enum Nest { init() { self = .a }; case a; func go() async -> String { on() }; static func stat() async -> String { on() } }
}
struct Seq: AsyncSequence { typealias Element = String; struct It: AsyncIteratorProtocol { var n = 0; mutating func next() async -> String? { n += 1; return n < 3 ? on() : nil } }; func makeAsyncIterator() -> It { It() } }
extension Sequence { func asyncMap<T>(_ f: (Element) async -> T) async -> [T] { var out: [T] = []; for x in self { out.append(await f(x)) }; return out } }
finish { await V().all() }
