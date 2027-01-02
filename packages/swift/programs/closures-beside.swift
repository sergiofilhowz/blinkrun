// Closures after a call, and what they say of it.
var said: [String] = []
func run(_ body: () -> Void) { body() }

// A closure that begins a statement isn't one more for the call before it.
run { said.append("a") }
{ said.append("b") }()
run {
    said.append("c")
}
{
    said.append("d")
}()
print(said)

// The first closure goes to `not`, as the next one is for the parameter without a name.
func ask(
    _ all: [Int], not: ((Int) -> Bool)? = nil, failed: ((String) -> Void)? = nil,
    _ done: @escaping (Int) -> Void
) -> Bool {
    done(1)
    return not?(3) ?? false
}
print(ask([1]) { number in
    print("not", number)
    return true
} _: { _ in
    print("done")
})
print(ask([1]) { print("done", $0) })

// That a closure gives nothing says what is known of its parameter.
struct Peer<Output> {
    let number: Int
    func open<R>(_ more: Int, _ body: (Int) throws -> R) throws -> R { try body(more + number) }
    func say(_ text: Int) { print("said", text, Output.self) }
}
func with<Output>(
    _ number: Int, returning: Output.Type = Output.self, peer: (Peer<Output>) throws -> Output,
    test: (Peer<Output>) throws -> Void
) rethrows -> Output {
    let it = Peer<Output>(number: number)
    try test(it)
    return try peer(it)
}
func nested() throws {
    try with(1) { peer in
        try peer.open(2) { it in
            peer.say(it)
            peer.say(it + 1)
        }
    } test: { peer in
        peer.say(0)
    }
    with(2) { peer in
        peer.say(1)
        peer.say(2)
    } test: { _ in
    }
}
try nested()

// What is thrown in a `defer` or before a `catch` of all stays there, so that the call doesn't throw.
// A `try` elsewhere makes it one that may, also where somebody takes the value for later.
func stop() throws { throw CancellationError() }
func tried<T>(_ value: @autoclosure () throws -> T) { print((try? value()) == nil) }
func later<T>(_ body: (Int) throws -> T) rethrows -> T { try body(1) }
later { number in
    defer { tried(try stop()) }
    do { try stop() } catch { print("caught", number) }
}
try later { _ in
    tried(try stop())
}

// Of two `init`s that take a text, the one that can't fail is the one that is meant.
struct Name: Equatable {
    var text: String
    init(text: String) { self.text = text }
    init(hex: String) throws { text = "0x" + hex }
}
print(["a", "b"].map(Name.init) == [Name(text: "a"), Name(text: "b")])

// `for` goes through what is in a `T!`.
var all: [Int]! = [4, 5]
for one in all { print(one) }

// A pointer that writes goes to where one that only reads is.
var bytes = [UInt8(1), 2]
bytes.withUnsafeMutableBytes { written in
    let read = UnsafeRawPointer(written.baseAddress!)
    func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
    print(same(read, written.baseAddress!), same(written.baseAddress!, read))
}
