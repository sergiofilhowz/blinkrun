// Text that is read as its bytes come: lines, characters and scalars.

/// Lines without what ends them: a return, a new line, both, or what Unicode has for it. Empty ones aren't given.
public struct AsyncLineSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = String
    let base: Base
    public struct AsyncIterator: AsyncIteratorProtocol {
        public typealias Element = String
        var bytes: Base.AsyncIterator, line: [UInt8] = [], over = false
        init(_ b: Base.AsyncIterator) { bytes = b }
        public mutating func next() async throws -> String? {
            while !over {
                guard let b = try await bytes.next() else { over = true; break }
                switch b {
                case 10...13: break
                case 0x85 where line.last == 0xC2: line.removeLast()
                case 0xA8 where line.count > 1 && line[line.count - 2] == 0xE2 && line[line.count - 1] == 0x80: line.removeLast(2)
                case 0xA9 where line.count > 1 && line[line.count - 2] == 0xE2 && line[line.count - 1] == 0x80: line.removeLast(2)
                default: line.append(b); continue
                }
                if !line.isEmpty { defer { line.removeAll(keepingCapacity: true) }; return String(decoding: line, as: UTF8.self) }
            }
            if line.isEmpty { return nil }
            defer { line = [] }
            return String(decoding: line, as: UTF8.self)
        }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base.makeAsyncIterator()) }
}
public struct AsyncUnicodeScalarSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = Unicode.Scalar
    let base: Base
    public struct AsyncIterator: AsyncIteratorProtocol {
        public typealias Element = Unicode.Scalar
        var bytes: Base.AsyncIterator, held: UInt8?
        init(_ b: Base.AsyncIterator) { bytes = b }
        public mutating func next() async throws -> Unicode.Scalar? {
            var first = held
            held = nil
            if first == nil { first = try await bytes.next() }
            guard let first else { return nil }
            if first < 128 { return Unicode.Scalar(first) }
            let more = first >= 0xC2 && first < 0xE0 ? 1 : first & 0xF0 == 0xE0 ? 2 : first >= 0xF0 && first < 0xF5 ? 3 : 0
            var all = [first]
            while all.count <= more {
                guard let b = try await bytes.next() else { break }
                if b & 0xC0 != 0x80 { held = b; break }
                all.append(b)
            }
            return String(decoding: all, as: UTF8.self).unicodeScalars.first
        }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base.makeAsyncIterator()) }
}
public struct AsyncCharacterSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = Character
    let base: Base
    public struct AsyncIterator: AsyncIteratorProtocol {
        public typealias Element = Character
        var scalars: AsyncUnicodeScalarSequence<Base>.AsyncIterator, text = ""
        init(_ b: AsyncUnicodeScalarSequence<Base>.AsyncIterator) { scalars = b }
        public mutating func next() async throws -> Character? {
            // A character is over when the next one has begun.
            while let s = try await scalars.next() {
                text.unicodeScalars.append(s)
                if text.count > 1 { return text.removeFirst() }
            }
            return text.isEmpty ? nil : text.removeFirst()
        }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(AsyncUnicodeScalarSequence(base: base).makeAsyncIterator()) }
}
extension AsyncLineSequence: Sendable where Base: Sendable {}
extension AsyncUnicodeScalarSequence: Sendable where Base: Sendable {}
extension AsyncCharacterSequence: Sendable where Base: Sendable {}
extension AsyncSequence where Self.Element == UInt8 {
    public var lines: AsyncLineSequence<Self> { AsyncLineSequence(base: self) }
    public var characters: AsyncCharacterSequence<Self> { AsyncCharacterSequence(base: self) }
    public var unicodeScalars: AsyncUnicodeScalarSequence<Self> { AsyncUnicodeScalarSequence(base: self) }
}
extension URL {
    /// The bytes of what it names, a file or not
    public var resourceBytes: AsyncBytes { AsyncBytes(url: self) }
    public var lines: AsyncLineSequence<AsyncBytes> { resourceBytes.lines }
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        let url: URL
        public typealias AsyncIterator = Iterator
        public struct Iterator: AsyncIteratorProtocol {
            public typealias Element = UInt8
            let url: URL
            var bytes: URLSession.AsyncBytes.AsyncIterator?
            init(url: URL) { self.url = url }
            public mutating func next() async throws -> UInt8? {
                if bytes == nil {
                    let (all, r) = try await URLSession.shared.bytes(from: url)
                    if let r = r as? HTTPURLResponse, r.statusCode >= 400 { throw NSError(domain: NSURLErrorDomain, code: -1011) }
                    bytes = all.makeAsyncIterator()
                }
                return try await bytes!.next()
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(url: url) }
    }
}
