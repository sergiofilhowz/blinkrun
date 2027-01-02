// ways: --language=6 --warnings
// All of this is right in Swift 6, and nothing may be said of it.
import Foundation
@MainActor protocol Shows { func show(); var title: String { get } }
@MainActor class Screen: Shows {
    private(set) var title = "a"
    private var task: Task<Void, Never>?
    let store = Store()
    var done: (@MainActor () -> Void)?
    lazy var long: String = { title + title }()
    init() {}
    func show() {
        task?.cancel()
        task = Task { [weak self] in
            guard let self else { return }
            self.title = await self.store.load("x")
            done?()
            for await n in self.store.numbers() { title = "\(n)" }
        }
        let again = { [unowned self] in self.title = "b" }
        again()
        [1, 2].forEach { _ in title += "c" }
        withUnsafeMutablePointer(to: &title) { _ in }
        DispatchQueue.main.async { self.title = "d" }
    }
    func wait() async throws -> Int {
        async let a = store.count
        async let b = store.count
        try await Task.sleep(for: .seconds(0))
        defer { title = "e" }
        return await a + b
    }
    static let all = Screen()
    nonisolated static let size = 3
    nonisolated func name() -> String { "screen \(Self.size)" }
    isolated deinit { task?.cancel() }
}
final class Wide: Screen {
    override func show() { super.show(); _ = title }
    override init() { super.init(); show() }
}
actor Store {
    private var kept = [String: String]()
    private let codes = [1, 2, 3]
    private(set) var count = 0
    init() { kept = [:]; count = codes.count }
    init(names: [String]) { self.init(); Task { await add(names) } }
    func add(_ names: [String]) { for n in names { kept[n] = n }; count = kept.count }
    func load(_ name: String) async -> String {
        if let known = kept[name] { return known }
        let made = await Task.detached { name.uppercased() }.value
        kept[name] = made
        update { $0 += 1 }
        return made
    }
    private func update(_ change: (inout Int) -> Void) { change(&count) }
    nonisolated func numbers() -> AsyncStream<Int> {
        AsyncStream { more in
            let task = Task { more.yield(await self.count); more.finish() }
            more.onTermination = { _ in task.cancel() }
        }
    }
    nonisolated var description: String { "store of \(codes.count)" }
}
struct Value: Sendable, Equatable, Codable { var n = 1, words = ["a"]; enum Kind: Sendable { case one(Int), two }; var kind: Int? }
func gather(_ stores: [Store]) async -> Int {
    await withTaskGroup(of: Int.self) { group in
        for s in stores { group.addTask { await s.count } }
        var all = 0
        for await n in group { all += n }
        return all
    }
}
func old() async throws -> Value {
    let value = Value()
    return try await withCheckedThrowingContinuation { c in
        DispatchQueue.global().async { c.resume(returning: value) }
    }
}
@MainActor func use(_ shows: some Shows) async { shows.show(); _ = shows.title; _ = await gather([Store()]) }
func other(_ shows: any Shows) async { await shows.show(); _ = await shows.title; await MainActor.run { shows.show() } }
enum Ways { @TaskLocal static var deep = 0; static func run() async { await $deep.withValue(1) { await Task.yield() } } }
func run(on actor: isolated (any Actor)? = #isolation, _ f: () async -> Void) async { await f() }
extension Screen { func twice() async { await run { self.show() }; await run { title = "f" } } }

// Promises that are kept
let fine = 3
let words = ["a"]
let first = Value()
@MainActor var shownNow = 0
nonisolated(unsafe) var byHand = 0
let run: @Sendable () -> Void = {}
let same = fine.description
final class Fixed: Sendable { let n = 1; let value: Value? = nil; @MainActor var now = 0; static let all = [1]; static var count: Int { all.count } }
class Lock: @unchecked Sendable { var n = 0 }
class SubLock: Lock, @unchecked Sendable { var m = 0 }
struct Wrapper<T> { var value: T }
extension Wrapper: Sendable where T: Sendable {}
struct Both<T: Sendable>: Sendable { let wrapped: Wrapper<T>; let maybe: T? }
enum Failing: Error { case text(String), other(any Error), value(Value), both(Int, [String]) }
struct Named: LocalizedError { var errorDescription: String? { "no" }; let code: Int }
protocol Quiet: Sendable { var n: Int { get } }
struct Silent: Quiet { var n = 1; var made: @Sendable () -> Void = {} }
class Older { func wait() async {}; nonisolated func stay() {}; func plain() {} }
class Newer: Older { @MainActor override func wait() async {}; override func stay() {}; override func plain() {} }
@MainActor class Panel { func draw() {}; nonisolated func id() -> Int { 1 } }
final class Glass: Panel { override func draw() {}; override func id() -> Int { 2 }; weak var other: Glass?; var changes = 0 }
