// What is made of a publisher whose values are there already, without anybody who subscribes: the closures run at once, and what
// comes of it is known too. By the types that Apple's give.

extension Just {
    public func map<T>(_ f: (Output) -> T) -> Just<T> { Just<T>(f(output)) }
    public func tryMap<T>(_ f: (Output) throws -> T) -> Result<T, any Error>.Publisher { .init(Result { try f(output) }) }
    public func mapError<E: Error>(_ f: (Never) -> E) -> Result<Output, E>.Publisher { .init(.success(output)) }
    public func setFailureType<E: Error>(to: E.Type) -> Result<Output, E>.Publisher { .init(.success(output)) }
    public func compactMap<T>(_ f: (Output) -> T?) -> Optional<T>.Publisher { .init(f(output)) }
    public func filter(_ f: (Output) -> Bool) -> Optional<Output>.Publisher { .init(f(output) ? output : nil) }
    public func scan<T>(_ first: T, _ f: (T, Output) -> T) -> Result<T, Never>.Publisher { .init(.success(f(first, output))) }
    public func tryScan<T>(_ first: T, _ f: (T, Output) throws -> T) -> Result<T, any Error>.Publisher { .init(Result { try f(first, output) }) }
    public func reduce<T>(_ first: T, _ f: (T, Output) -> T) -> Result<T, Never>.Publisher { .init(.success(f(first, output))) }
    public func tryReduce<T>(_ first: T, _ f: (T, Output) throws -> T) -> Result<T, any Error>.Publisher { .init(Result { try f(first, output) }) }

    public func collect() -> Just<[Output]> { .init([output]) }
    public func count() -> Just<Int> { .init(1) }
    public func allSatisfy(_ f: (Output) -> Bool) -> Just<Bool> { .init(f(output)) }
    public func tryAllSatisfy(_ f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { .init(Result { try f(output) }) }
    public func contains(where f: (Output) -> Bool) -> Just<Bool> { .init(f(output)) }
    public func tryContains(where f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { .init(Result { try f(output) }) }
    public func min(by less: (Output, Output) -> Bool) -> Just<Output> { self }
    public func max(by less: (Output, Output) -> Bool) -> Just<Output> { self }
    public func ignoreOutput() -> Empty<Output, Never> { .init() }

    public func first() -> Just<Output> { self }
    public func last() -> Just<Output> { self }
    public func first(where f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func last(where f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func drop(while f: (Output) -> Bool) -> Optional<Output>.Publisher { .init(f(output) ? nil : output) }
    public func dropFirst(_ n: Int = 1) -> Optional<Output>.Publisher { precondition(n >= 0, "count must not be negative"); return .init(n > 0 ? nil : output) }
    public func prefix(_ n: Int) -> Optional<Output>.Publisher { precondition(n >= 0, "maxLength must not be negative"); return .init(n > 0 ? output : nil) }
    public func prefix(while f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func output(at i: Int) -> Optional<Output>.Publisher { precondition(i >= 0, "index must not be negative"); return .init(i == 0 ? output : nil) }
    public func output<R: RangeExpression>(in r: R) -> Optional<Output>.Publisher where R.Bound == Int { .init(r.relative(to: 0..<Int.max).contains(0) ? output : nil) }

    public func removeDuplicates(by same: (Output, Output) -> Bool) -> Just<Output> { self }
    public func tryRemoveDuplicates(by same: (Output, Output) throws -> Bool) -> Result<Output, any Error>.Publisher { .init(.success(output)) }
    public func replaceError(with v: Output) -> Just<Output> { self }
    public func replaceEmpty(with v: Output) -> Just<Output> { self }
    public func retry(_ n: Int) -> Just<Output> { self }

    public func prepend(_ all: Output...) -> Publishers.Sequence<[Output], Never> { .init(sequence: all + [output]) }
    public func prepend<S: Swift.Sequence>(_ all: S) -> Publishers.Sequence<[Output], Never> where S.Element == Output { .init(sequence: Array(all) + [output]) }
    public func append(_ all: Output...) -> Publishers.Sequence<[Output], Never> { .init(sequence: [output] + all) }
    public func append<S: Swift.Sequence>(_ all: S) -> Publishers.Sequence<[Output], Never> where S.Element == Output { .init(sequence: [output] + all) }
}
extension Just where Output: Equatable {
    public func contains(_ v: Output) -> Just<Bool> { .init(output == v) }
    public func removeDuplicates() -> Just<Output> { self }
}
extension Just where Output: Comparable {
    public func min() -> Just<Output> { self }
    public func max() -> Just<Output> { self }
}

extension Optional.Publisher {
    public func map<T>(_ f: (Output) -> T) -> Optional<T>.Publisher { .init(output.map(f)) }
    public func compactMap<T>(_ f: (Output) -> T?) -> Optional<T>.Publisher { .init(output.flatMap(f)) }
    public func filter(_ f: (Output) -> Bool) -> Optional<Output>.Publisher { .init(output.flatMap { f($0) ? $0 : nil }) }
    public func scan<T>(_ first: T, _ f: (T, Output) -> T) -> Optional<T>.Publisher { .init(output.map { f(first, $0) }) }
    public func reduce<T>(_ first: T, _ f: (T, Output) -> T) -> Optional<T>.Publisher { .init(output.map { f(first, $0) }) }

    public func collect() -> Optional<[Output]>.Publisher { .init(output.map { [$0] } ?? []) }
    /// Of nothing it says nothing, and not 0: measured.
    public func count() -> Optional<Int>.Publisher { .init(output.map { _ in 1 }) }
    public func allSatisfy(_ f: (Output) -> Bool) -> Optional<Bool>.Publisher { .init(output.map(f)) }
    public func contains(where f: (Output) -> Bool) -> Optional<Bool>.Publisher { .init(output.map(f)) }
    public func min(by less: (Output, Output) -> Bool) -> Optional<Output>.Publisher { self }
    public func max(by less: (Output, Output) -> Bool) -> Optional<Output>.Publisher { self }
    public func ignoreOutput() -> Empty<Output, Never> { .init() }

    public func first() -> Optional<Output>.Publisher { self }
    public func last() -> Optional<Output>.Publisher { self }
    public func first(where f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func last(where f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func drop(while f: (Output) -> Bool) -> Optional<Output>.Publisher { filter { !f($0) } }
    public func dropFirst(_ n: Int = 1) -> Optional<Output>.Publisher { precondition(n >= 0, "count must not be negative"); return .init(n > 0 ? nil : output) }
    public func prefix(_ n: Int) -> Optional<Output>.Publisher { precondition(n >= 0, "maxLength must not be negative"); return .init(n > 0 ? output : nil) }
    public func prefix(while f: (Output) -> Bool) -> Optional<Output>.Publisher { filter(f) }
    public func output(at i: Int) -> Optional<Output>.Publisher { precondition(i >= 0, "index must not be negative"); return .init(i == 0 ? output : nil) }
    public func output<R: RangeExpression>(in r: R) -> Optional<Output>.Publisher where R.Bound == Int { .init(r.relative(to: 0..<Int.max).contains(0) ? output : nil) }

    public func removeDuplicates(by same: (Output, Output) -> Bool) -> Optional<Output>.Publisher { self }
    public func replaceError(with v: Output) -> Optional<Output>.Publisher { self }
    public func replaceEmpty(with v: Output) -> Just<Output> { .init(output ?? v) }
    public func retry(_ n: Int) -> Optional<Output>.Publisher { self }
}
extension Optional.Publisher where Wrapped: Equatable {
    public func contains(_ v: Output) -> Optional<Bool>.Publisher { .init(output.map { $0 == v }) }
    public func removeDuplicates() -> Optional<Output>.Publisher { self }
}
extension Optional.Publisher where Wrapped: Comparable {
    public func min() -> Optional<Output>.Publisher { self }
    public func max() -> Optional<Output>.Publisher { self }
}

extension Result.Publisher {
    private func trying<T>(_ f: (Output) throws -> T) -> Result<T, any Error>.Publisher { switch result { case .success(let v): .init(Result<T, any Error> { try f(v) }); case .failure(let e): .init(.failure(e)) } }
    public func map<T>(_ f: (Output) -> T) -> Result<T, Failure>.Publisher { .init(result.map(f)) }
    public func tryMap<T>(_ f: (Output) throws -> T) -> Result<T, any Error>.Publisher { trying(f) }
    public func mapError<E: Error>(_ f: (Failure) -> E) -> Result<Output, E>.Publisher { .init(result.mapError(f)) }
    public func scan<T>(_ first: T, _ f: (T, Output) -> T) -> Result<T, Failure>.Publisher { map { f(first, $0) } }
    public func tryScan<T>(_ first: T, _ f: (T, Output) throws -> T) -> Result<T, any Error>.Publisher { trying { try f(first, $0) } }
    public func reduce<T>(_ first: T, _ f: (T, Output) -> T) -> Result<T, Failure>.Publisher { map { f(first, $0) } }
    public func tryReduce<T>(_ first: T, _ f: (T, Output) throws -> T) -> Result<T, any Error>.Publisher { trying { try f(first, $0) } }

    public func collect() -> Result<[Output], Failure>.Publisher { map { [$0] } }
    public func count() -> Result<Int, Failure>.Publisher { map { _ in 1 } }
    public func allSatisfy(_ f: (Output) -> Bool) -> Result<Bool, Failure>.Publisher { map(f) }
    public func tryAllSatisfy(_ f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { trying(f) }
    public func contains(where f: (Output) -> Bool) -> Result<Bool, Failure>.Publisher { map(f) }
    public func tryContains(where f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { trying(f) }
    public func min(by less: (Output, Output) -> Bool) -> Result<Output, Failure>.Publisher { self }
    public func max(by less: (Output, Output) -> Bool) -> Result<Output, Failure>.Publisher { self }
    public func ignoreOutput() -> Empty<Output, Failure> { .init() }

    public func first() -> Result<Output, Failure>.Publisher { self }
    public func last() -> Result<Output, Failure>.Publisher { self }
    public func removeDuplicates(by same: (Output, Output) -> Bool) -> Result<Output, Failure>.Publisher { self }
    public func tryRemoveDuplicates(by same: (Output, Output) throws -> Bool) -> Result<Output, any Error>.Publisher { trying { $0 } }
    public func replaceError(with v: Output) -> Result<Output, Never>.Publisher { switch result { case .success(let v): .init(.success(v)); case .failure: .init(.success(v)) } }
    public func replaceEmpty(with v: Output) -> Result<Output, Failure>.Publisher { self }
    public func retry(_ n: Int) -> Result<Output, Failure>.Publisher { self }
}
extension Result.Publisher where Failure == Never {
    public func setFailureType<E: Error>(to: E.Type) -> Result<Output, E>.Publisher { switch result { case .success(let v): .init(.success(v)) } }
}
extension Result.Publisher where Success: Equatable {
    public func contains(_ v: Output) -> Result<Bool, Failure>.Publisher { map { $0 == v } }
    public func removeDuplicates() -> Result<Output, Failure>.Publisher { self }
}
extension Result.Publisher where Success: Comparable {
    public func min() -> Result<Output, Failure>.Publisher { self }
    public func max() -> Result<Output, Failure>.Publisher { self }
}

extension Publishers.Sequence {
    public func map<T>(_ f: (Output) -> T) -> Publishers.Sequence<[T], Failure> { .init(sequence: sequence.map(f)) }
    public func compactMap<T>(_ f: (Output) -> T?) -> Publishers.Sequence<[T], Failure> { .init(sequence: sequence.compactMap(f)) }
    /// What comes of it are optionals still: so Apple's has it.
    public func replaceNil<T>(with v: T) -> Publishers.Sequence<[Elements.Element], Failure> where Elements.Element == T? { .init(sequence: sequence.map { $0 ?? v }) }
    public func filter(_ f: (Output) -> Bool) -> Publishers.Sequence<[Output], Failure> { .init(sequence: sequence.filter(f)) }
    public func scan<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Publishers.Sequence<[T], Failure> { var now = first; return .init(sequence: sequence.map { now = f(now, $0); return now }) }
    public func setFailureType<E: Error>(to: E.Type) -> Publishers.Sequence<Elements, E> { .init(sequence: sequence) }

    public func reduce<T>(_ first: T, _ f: @escaping (T, Output) -> T) -> Result<T, Failure>.Publisher { .init(.success(sequence.reduce(first, f))) }
    public func tryReduce<T>(_ first: T, _ f: @escaping (T, Output) throws -> T) -> Result<T, any Error>.Publisher { .init(Result { try sequence.reduce(first, f) }) }
    public func collect() -> Result<[Output], Failure>.Publisher { .init(.success(Array(sequence))) }
    public func allSatisfy(_ f: (Output) -> Bool) -> Result<Bool, Failure>.Publisher { .init(.success(sequence.allSatisfy(f))) }
    public func tryAllSatisfy(_ f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { .init(Result { try sequence.allSatisfy(f) }) }
    public func contains(where f: (Output) -> Bool) -> Result<Bool, Failure>.Publisher { .init(.success(sequence.contains(where: f))) }
    public func tryContains(where f: (Output) throws -> Bool) -> Result<Bool, any Error>.Publisher { .init(Result { try sequence.contains(where: f) }) }
    public func ignoreOutput() -> Empty<Output, Failure> { .init() }

    public func drop(while f: (Elements.Element) -> Bool) -> Publishers.Sequence<DropWhileSequence<Elements>, Failure> { .init(sequence: sequence.drop(while: f)) }
    public func dropFirst(_ n: Int = 1) -> Publishers.Sequence<DropFirstSequence<Elements>, Failure> { .init(sequence: sequence.dropFirst(n)) }
    public func prefix(_ n: Int) -> Publishers.Sequence<PrefixSequence<Elements>, Failure> { .init(sequence: sequence.prefix(n)) }
    public func prefix(while f: (Elements.Element) -> Bool) -> Publishers.Sequence<[Elements.Element], Failure> { .init(sequence: sequence.prefix(while: f)) }
}
extension Publishers.Sequence where Elements.Element: Equatable {
    public func removeDuplicates() -> Publishers.Sequence<[Output], Failure> { var all: [Output] = []; for v in sequence where all.last != v { all.append(v) }; return .init(sequence: all) }
    public func contains(_ v: Elements.Element) -> Result<Bool, Failure>.Publisher { .init(.success(sequence.contains(v))) }
}
extension Publishers.Sequence where Failure == Never {
    public func min(by less: (Output, Output) -> Bool) -> Optional<Output>.Publisher { .init(sequence.min(by: less)) }
    public func max(by less: (Output, Output) -> Bool) -> Optional<Output>.Publisher { .init(sequence.max(by: less)) }
    public func first(where f: (Output) -> Bool) -> Optional<Output>.Publisher { .init(sequence.first(where: f)) }
}
extension Publishers.Sequence where Failure == Never, Elements.Element: Comparable {
    public func min() -> Optional<Output>.Publisher { .init(sequence.min()) }
    public func max() -> Optional<Output>.Publisher { .init(sequence.max()) }
}
extension Publishers.Sequence where Elements: Collection, Failure == Never {
    public func first() -> Optional<Output>.Publisher { .init(sequence.first) }
    public func output(at i: Elements.Index) -> Optional<Output>.Publisher { .init(sequence.indices.contains(i) ? sequence[i] : nil) }
}
extension Publishers.Sequence where Elements: Collection {
    public func count() -> Result<Int, Failure>.Publisher { .init(.success(sequence.count)) }
    public func output(in r: Range<Elements.Index>) -> Publishers.Sequence<[Output], Failure> { .init(sequence: Array(sequence[r])) }
}
extension Publishers.Sequence where Elements: RandomAccessCollection, Failure == Never { public func count() -> Just<Int> { .init(sequence.count) } }
extension Publishers.Sequence where Elements: BidirectionalCollection, Failure == Never {
    public func last() -> Optional<Output>.Publisher { .init(sequence.last) }
    public func last(where f: (Output) -> Bool) -> Optional<Output>.Publisher { .init(sequence.last(where: f)) }
}
extension Publishers.Sequence where Elements: RangeReplaceableCollection {
    public func prepend(_ all: Output...) -> Publishers.Sequence<Elements, Failure> { .init(sequence: Elements(all) + sequence) }
    public func prepend<S: Swift.Sequence>(_ all: S) -> Publishers.Sequence<Elements, Failure> where S.Element == Output { .init(sequence: Elements(all) + sequence) }
    public func prepend(_ other: Publishers.Sequence<Elements, Failure>) -> Publishers.Sequence<Elements, Failure> { .init(sequence: other.sequence + sequence) }
    public func append(_ all: Output...) -> Publishers.Sequence<Elements, Failure> { .init(sequence: sequence + all) }
    public func append<S: Swift.Sequence>(_ all: S) -> Publishers.Sequence<Elements, Failure> where S.Element == Output { .init(sequence: sequence + all) }
    public func append(_ other: Publishers.Sequence<Elements, Failure>) -> Publishers.Sequence<Elements, Failure> { .init(sequence: sequence + other.sequence) }
}
