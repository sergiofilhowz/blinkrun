// Result builders that are generic over what their parts read: what a part is in, what goes into it
// and what comes before it each say what that is.
protocol Reader<Input, Output> {
    associatedtype Input
    associatedtype Output
    func read(_ input: inout Input) -> Output?
}

@resultBuilder
class Parts<Input> {
    static func buildExpression<R: Reader>(_ one: R) -> R where R.Input == Input { one }
    static func buildPartialBlock<R: Reader>(first: R) -> R where R.Input == Input { first }
    @_disfavoredOverload
    static func buildPartialBlock<A, B>(accumulated: A, next: B) -> AfterNothing<A, B>
    where A.Input == Input, B.Input == Input { AfterNothing(a: accumulated, b: next) }
    static func buildPartialBlock<A, B>(accumulated: A, next: B) -> BeforeNothing<A, B>
    where A.Input == Input, B.Input == Input { BeforeNothing(a: accumulated, b: next) }
    @_disfavoredOverload
    static func buildPartialBlock<A: Reader, B: Reader, each One, Last>(
        accumulated: A, next: B
    ) -> Both<A, B, (repeat each One, Last)>
    where A.Input == Input, B.Input == Input, A.Output == (repeat each One), B.Output == Last {
        Both(a: accumulated, b: next) { all, last in (repeat each all, last) }
    }
}
// It has what the one above it has.
@resultBuilder
final class PartsOf<Input, Output>: Parts<Input> {}

struct AfterNothing<A: Reader, B: Reader>: Reader where A.Input == B.Input, A.Output == Void {
    let a: A, b: B
    func read(_ input: inout A.Input) -> B.Output? {
        a.read(&input) == nil ? nil : b.read(&input)
    }
}
struct BeforeNothing<A: Reader, B: Reader>: Reader where A.Input == B.Input, B.Output == Void {
    let a: A, b: B
    func read(_ input: inout A.Input) -> A.Output? {
        guard let found = a.read(&input), b.read(&input) != nil else { return nil }
        return found
    }
}
struct Both<A: Reader, B: Reader, Output>: Reader where A.Input == B.Input {
    let a: A, b: B
    let join: (A.Output, B.Output) -> Output
    func read(_ input: inout A.Input) -> Output? {
        guard let one = a.read(&input), let other = b.read(&input) else { return nil }
        return join(one, other)
    }
}

extension String: Reader {
    func read(_ input: inout Substring) -> Void? {
        guard input.hasPrefix(self) else { return nil }
        input.removeFirst(count)
        return ()
    }
}
struct Take<Input: Collection>: Reader where Input.SubSequence == Input {
    let most: Int
    let test: ((Input.Element) -> Bool)?
    init(_ most: Int = .max, while test: ((Input.Element) -> Bool)? = nil) {
        self.most = most
        self.test = test
    }
    func read(_ input: inout Input) -> Input? {
        let found = input.prefix(most).prefix { test?($0) ?? true }
        input = input[found.endIndex...]
        return found.isEmpty ? nil : found
    }
}
struct Maybe<Input, Of: Reader>: Reader where Of.Input == Input {
    let of: Of
    init(@Parts<Input> _ of: () -> Of) { self.of = of() }
    func read(_ input: inout Input) -> Of.Output?? { .some(of.read(&input)) }
}
struct Same<Input, Output, Of: Reader>: Reader where Of.Input == Input, Of.Output == Output {
    let of: Of
    init(_ input: Input.Type = Input.self, @PartsOf<Input, Output> _ of: () -> Of) { self.of = of() }
    func read(_ input: inout Input) -> Output? { of.read(&input) }
}
struct Made<Of: Reader, Output>: Reader {
    let of: Of
    let make: (Of.Output) -> Output
    func read(_ input: inout Of.Input) -> Output? { of.read(&input).map(make) }
}
struct Read<Input, Of: Reader>: Reader where Of.Input == Input {
    let of: Of
    init(_ input: Input.Type = Input.self, @Parts<Input> _ of: () -> Of) { self.of = of() }
    // That the one is a `Reader` is said by the other, where it is used.
    init<One, Output>(
        _ input: Input.Type = Input.self, _ make: @escaping (One.Output) -> Output,
        @Parts<Input> _ one: () -> One
    ) where Of == Made<One, Output> { of = Made(of: one(), make: make) }
    func read(_ input: inout Input) -> Of.Output? { of.read(&input) }
}

var text = "ab12-cd;e"[...]
// By what it is in
let inside = Read(Substring.self) {
    Maybe { Take(2) { $0.isLetter || $0 == "_" } }
    Same { Take { $0.isNumber } }
}
if let (letters, digits) = inside.read(&text) { print(letters ?? "-", digits, text) }
// By what comes before it
let after = Read {
    "-"
    Take(1)
    Maybe { Take(1) }
}
if let (one, other) = after.read(&text) { print(one, other ?? "-", text) }
// By what it goes to
func rest() {
    let end: some Reader<Substring, Substring> = Maybe2 { Take(9) }
    print(end.read(&text) ?? "-", text.isEmpty)
}
struct Maybe2<Input, Of: Reader>: Reader where Of.Input == Input {
    let of: Of
    init(@Parts<Input> _ of: () -> Of) { self.of = of() }
    func read(_ input: inout Input) -> Of.Output? { of.read(&input) }
}
struct Name: Reader {
    struct Whole { var first, last: Substring }
    var body: some Reader<Substring, Whole> {
        Read(Substring.self, Whole.init) {
            Take { $0 != "," }
            ","
            Take()
        }
    }
    func read(_ input: inout Substring) -> Whole? { body.read(&input) }
}
rest()
text = "Ada,Lovelace"
print(Name().read(&text)!)
text = "1:2:3"
let pairs = Read {
    Read { Take<Substring>(1); ":"; Take(1) }
    ":"
    Take(1)
}
print(pairs.read(&text)!)
