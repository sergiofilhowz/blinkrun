// Files, whole: read, written and made one from another.

enum Files {
    enum Kind { case file, folder, link, other }
    static let folderBit = 0o040000, linkBit = 0o120000, fileBit = 0o100000
    static func stat(_ path: String, follow: Bool = true) -> [Int]? { let s = _native_stat(path, follow); return s.isEmpty ? nil : s }
    static func type(_ s: [Int]) -> Int { s[0] & 0o170000 }
    static func isFolder(_ path: String) -> Bool { stat(path).map { type($0) == folderBit } ?? false }
    static func there(_ path: String) -> Bool { _native_access(path, 0) == 0 }

    static func read(_ path: String) -> [UInt8]? { try? load(path) }
    static func load(_ path: String) throws -> [UInt8] {
        let f = _native_open(path, 0o2000000, 0)
        guard f >= 0 else { throw CocoaError.file(-f, path, reading: true) }
        defer { _ = _native_close(f) }
        let s = _native_stat(f)
        if !s.isEmpty, type(s) == folderBit { throw CocoaError.file(21, path, reading: true, folder: true) }
        guard let bytes = rest(f, hint: s.isEmpty ? 0 : s[1]) else { throw CocoaError.file(_native_error(), path, reading: true) }
        return bytes
    }
    /// All that is left of an open file. What says no size, as a pipe or /proc, is read until it ends.
    static func rest(_ f: Int32, hint: Int = 0) -> [UInt8]? {
        var out: [UInt8] = [], next = hint > 0 ? hint : 4096
        while true {
            let had = out.count
            var got = 0
            let piece = [UInt8](unsafeUninitializedCapacity: next) { b, n in got = _native_read(f, b.baseAddress!, next); n = max(0, got) }
            if got < 0 { if got == -4 { continue }; return nil }
            if had == 0 { out = piece } else { out += piece }
            if got == 0 || hint > 0 && out.count == hint { return out }
            next = hint > 0 ? hint - out.count : min(max(4096, out.count), 1 << 20)
        }
    }
    static func put(_ f: Int32, _ bytes: UnsafeRawBufferPointer) -> Int32 {
        var at = 0
        while at < bytes.count {
            let n = _native_write(f, bytes.baseAddress! + at, bytes.count - at)
            if n == -4 { continue }
            if n <= 0 { return n == 0 ? 5 : Int32(-n) }
            at += n
        }
        return 0
    }
    /// Written aside and then given its name, so that who reads never finds a half.
    static func save(_ bytes: UnsafeRawBufferPointer, _ path: String, atomic: Bool, new: Bool = false, mode: Int32? = nil) throws {
        if atomic {
            let to = Paths.real(path), had = stat(to), aside = Paths.join(Paths.parent(to).isEmpty ? "." : Paths.parent(to), ".dat.nosync\(String(_native_pid(), radix: 16)).\(String(UInt32.random(in: 0 ... .max), radix: 36))")
            if let had, type(had) == folderBit { throw CocoaError.file(21, path, reading: false, folder: true) }
            let f = _native_open(aside, 0o2000301, mode ?? 0o666)
            guard f >= 0 else { throw CocoaError.file(-f, path, reading: false, how: -f == 2 ? "Folder" : nil) }
            var failed = put(f, bytes)
            _ = _native_close(f)
            if failed == 0, let had { _ = _native_chmod(aside, Int32(had[0] & 0o7777)) }
            if failed == 0 { failed = -_native_rename(aside, to) }
            if failed != 0 { _ = _native_unlink(aside); throw CocoaError.file(failed, path, reading: false) }
            return
        }
        let f = _native_open(path, new ? 0o2000301 : 0o2001101, mode ?? 0o666)
        guard f >= 0 else { throw CocoaError.file(-f, path, reading: false, folder: -f == 21) }
        defer { _ = _native_close(f) }
        let failed = put(f, bytes)
        if failed != 0 { throw CocoaError.file(failed, path, reading: false) }
    }

    /// A file, a link or a folder with all that is in it. Gives the errno and where it was.
    static func copy(_ from: String, _ to: String) -> (Int32, String)? {
        guard let s = stat(from, follow: false) else { return (_native_error(), from) }
        switch type(s) {
        case linkBit:
            let e = _native_symlink(_native_readlink(from) ?? "", to)
            return e < 0 ? (-e, to) : nil
        case folderBit:
            let e = _native_mkdir(to, 0o700)
            if e < 0 { return (-e, to) }
            for name in _native_list(from) { if let failed = copy(from + "/" + name, to + "/" + name) { return failed } }
        default:
            let a = _native_open(from, 0o2000000, 0)
            if a < 0 { return (-a, from) }
            defer { _ = _native_close(a) }
            let b = _native_open(to, 0o2000301, 0o600)
            if b < 0 { return (-b, to) }
            defer { _ = _native_close(b) }
            var piece = [UInt8](repeating: 0, count: 1 << 16)
            while true {
                let n = piece.withUnsafeMutableBytes { _native_read(a, $0.baseAddress!, $0.count) }
                if n < 0 { return (Int32(-n), from) }
                if n == 0 { break }
                let e = piece.withUnsafeBytes { put(b, UnsafeRawBufferPointer(rebasing: $0[..<n])) }
                if e != 0 { return (e, to) }
            }
        }
        _ = _native_chmod(to, Int32(s[0] & 0o7777))
        _ = _native_utimes(to, s[8] * 1_000_000_000 + s[9], s[10] * 1_000_000_000 + s[11])
        return nil
    }
    static func remove(_ path: String) -> (Int32, String)? {
        guard let s = stat(path, follow: false) else { return (_native_error(), path) }
        if type(s) == folderBit {
            for name in _native_list(path) { if let failed = remove(path + "/" + name) { return failed } }
            let e = _native_rmdir(path)
            return e < 0 ? (-e, path) : nil
        }
        let e = _native_unlink(path)
        return e < 0 ? (-e, path) : nil
    }
    static func date(_ s: [Int], _ at: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double(s[at] - 978_307_200) + Double(s[at + 1]) / 1e9) }
    static func nanoseconds(_ d: Date) -> Int { let s = d.seconds; return (s + 978_307_200) * 1_000_000_000 + Int((d.timeIntervalSinceReferenceDate - Double(s)) * 1e9) }
    /// Whom a number stands for, as /etc/passwd and /etc/group have it.
    static func owner(_ id: Int, _ file: String) -> String? {
        for line in (read(file) ?? []).split(separator: 10) {
            let words = line.split(separator: 58, omittingEmptySubsequences: false)
            if words.count > 2, Int(String(decoding: words[2], as: UTF8.self)) == id { return String(decoding: words[0], as: UTF8.self) }
        }
        return nil
    }
}

extension Data {
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mappedIfSafe = Self(rawValue: 1), uncached = Self(rawValue: 2), alwaysMapped = Self(rawValue: 8)
    }
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let atomic = Self(rawValue: 1), withoutOverwriting = Self(rawValue: 2)
        public static let noFileProtection = Self(rawValue: 0x10000000), completeFileProtection = Self(rawValue: 0x20000000), completeFileProtectionUnlessOpen = Self(rawValue: 0x30000000)
        public static let completeFileProtectionUntilFirstUserAuthentication = Self(rawValue: 0x40000000), completeFileProtectionWhenUserInactive = Self(rawValue: 0x50000000), fileProtectionMask = Self(rawValue: 0xf0000000)
    }
    public init(contentsOf url: URL, options: ReadingOptions = []) throws {
        if url.scheme?.lowercased() == "data" { self = try Data.inside(url); return }
        guard url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme, userInfo: [NSURLErrorKey: url]) }
        self.init(try Files.load(url.path))
    }
    /// `data:text/plain;base64,aGk=`
    static func inside(_ url: URL) throws -> Data {
        let text = url.absoluteString.dropFirst(5)
        guard let comma = text.firstIndex(of: ",") else { throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url]) }
        let said = String(text[text.index(after: comma)...]).removingPercentEncoding ?? ""
        if text[..<comma].hasSuffix(";base64") { guard let d = Data(base64Encoded: said, options: .ignoreUnknownCharacters) else { throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url]) }; return d }
        return Data(said.utf8)
    }
    public func write(to url: URL, options: WritingOptions = []) throws {
        guard url.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        precondition(!(options.contains(.atomic) && options.contains(.withoutOverwriting)), "withoutOverwriting is not supported with atomic")
        try withUnsafeBytes { try Files.save($0, url.path, atomic: options.contains(.atomic), new: options.contains(.withoutOverwriting)) }
    }
}
public func NSHomeDirectory() -> String { ProcessInfo.processInfo.value("HOME").map(Paths.trimmed) ?? "/" }
public func NSTemporaryDirectory() -> String { let t = ProcessInfo.processInfo.value("TMPDIR") ?? "/tmp"; return t.hasSuffix("/") ? t : t + "/" }
public func NSUserName() -> String { ProcessInfo.processInfo.userName }
public func NSFullUserName() -> String { ProcessInfo.processInfo.fullUserName }
public func NSHomeDirectoryForUser(_ name: String?) -> String? { name == nil || name == NSUserName() ? NSHomeDirectory() : nil }

open class FileHandle: NSObject, @unchecked Sendable {
    public private(set) var fileDescriptor: Int32
    private var closes: Bool
    /// The runtime puts here what looks after a handle whose handlers change.
    nonisolated(unsafe) public static var watcher: ((FileHandle) -> Void)?
    open var readabilityHandler: (@Sendable (FileHandle) -> Void)? { didSet { tell() } }
    open var writeabilityHandler: (@Sendable (FileHandle) -> Void)? { didSet { tell() } }
    private func tell() { if let w = FileHandle.watcher { w(self) } else { unready("a FileHandle's handlers") } }

    public init(fileDescriptor f: Int32, closeOnDealloc: Bool) { (fileDescriptor, closes) = (f, closeOnDealloc) }
    public convenience init(fileDescriptor f: Int32) { self.init(fileDescriptor: f, closeOnDealloc: false) }
    deinit { if closes, fileDescriptor >= 0 { _ = _native_close(fileDescriptor) } }
    private convenience init(_ url: URL, _ flags: Int32) throws {
        let f = _native_open(url.path, flags | 0o2000000, 0)
        guard f >= 0 else { var e = CocoaError.file(-f, url.path, reading: false).userInfo; e[NSURLErrorKey] = nil; throw CocoaError(-f == 2 ? .fileNoSuchFile : CocoaError.file(-f, url.path, reading: flags == 0).code, userInfo: e) }
        self.init(fileDescriptor: f, closeOnDealloc: true)
    }
    public convenience init(forReadingFrom url: URL) throws { try self.init(url, 0) }
    public convenience init(forWritingTo url: URL) throws { try self.init(url, 1) }
    public convenience init(forUpdating url: URL) throws { try self.init(url, 2) }
    public convenience init?(forReadingAtPath path: String) { try? self.init(URL(fileURLWithPath: path), 0) }
    public convenience init?(forWritingAtPath path: String) { try? self.init(URL(fileURLWithPath: path), 1) }
    public convenience init?(forUpdatingAtPath path: String) { try? self.init(URL(fileURLWithPath: path), 2) }
    public class var standardInput: FileHandle { input }
    public class var standardOutput: FileHandle { output }
    public class var standardError: FileHandle { error }
    public class var nullDevice: FileHandle { null }
    private static let input = FileHandle(fileDescriptor: 0), output = FileHandle(fileDescriptor: 1), error = FileHandle(fileDescriptor: 2), null = FileHandle(fileDescriptor: _native_open("/dev/null", 2, 0))

    private func failed(_ e: Int32, reading: Bool) -> any Error {
        CocoaError(reading ? .fileReadUnknown : e == 28 || e == 69 ? .fileWriteOutOfSpace : .fileWriteUnknown, userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(e))])
    }
    open func readToEnd() throws -> Data? {
        let s = _native_stat(fileDescriptor), at = !s.isEmpty && Files.type(s) == Files.fileBit ? _native_seek(fileDescriptor, 0, 1) : 0
        guard let b = Files.rest(fileDescriptor, hint: s.isEmpty || Files.type(s) != Files.fileBit ? 0 : max(0, s[1] - at)) else { throw failed(_native_error(), reading: true) }
        return b.isEmpty ? nil : Data(b)
    }
    open func read(upToCount n: Int) throws -> Data? {
        guard n > 0 else { return n == 0 ? Data() : nil }
        var out: [UInt8] = []
        while out.count < n {
            let want = min(n - out.count, 1 << 20)
            var got = 0
            let piece = [UInt8](unsafeUninitializedCapacity: want) { b, k in got = _native_read(fileDescriptor, b.baseAddress!, want); k = max(0, got) }
            if got == -4 { continue }
            if got < 0 { throw failed(Int32(-got), reading: true) }
            if got == 0 { break }
            if out.isEmpty { out = piece } else { out += piece }
        }
        return out.isEmpty ? nil : Data(out)
    }
    open func write<T: DataProtocol>(contentsOf data: T) throws {
        let d = data as? Data ?? Data(data), e = d.withUnsafeBytes { Files.put(fileDescriptor, $0) }
        if e != 0 { throw failed(e, reading: false) }
    }
    private func move(_ to: Int, _ from: Int32) throws -> UInt64 { let r = _native_seek(fileDescriptor, to, from); if r < 0 { throw failed(Int32(-r), reading: true) }; return UInt64(r) }
    open func offset() throws -> UInt64 { try move(0, 1) }
    @discardableResult open func seekToEnd() throws -> UInt64 { try move(0, 2) }
    open func seek(toOffset n: UInt64) throws { _ = try move(Int(n), 0) }
    open func truncate(atOffset n: UInt64) throws { let e = _native_truncate(fileDescriptor, Int(n)); if e < 0 { throw failed(-e, reading: false) }; _ = try move(Int(n), 0) }
    open func synchronize() throws { let e = _native_sync(fileDescriptor); if e < 0 { throw failed(-e, reading: false) } }
    open func close() throws { if fileDescriptor >= 0 { _ = _native_close(fileDescriptor); fileDescriptor = -1 } }

    open var availableData: Data {
        let n = 1 << 16
        return Data([UInt8](unsafeUninitializedCapacity: n) { b, k in k = max(0, _native_read(fileDescriptor, b.baseAddress!, n)) })
    }
    open func readDataToEndOfFile() -> Data { (try? readToEnd()) ?? Data() }
    open func readData(ofLength n: Int) -> Data { (try? read(upToCount: n)) ?? Data() }
    open func write(_ data: Data) { try? write(contentsOf: data) }
    open var offsetInFile: UInt64 { (try? offset()) ?? 0 }
    @discardableResult open func seekToEndOfFile() -> UInt64 { (try? seekToEnd()) ?? 0 }
    open func seek(toFileOffset n: UInt64) { try? seek(toOffset: n) }
    open func truncateFile(atOffset n: UInt64) { try? truncate(atOffset: n) }
    open func synchronizeFile() { try? synchronize() }
    open func closeFile() { try? close() }
}
open class Pipe: NSObject, @unchecked Sendable {
    public let fileHandleForReading: FileHandle, fileHandleForWriting: FileHandle
    public override init() { unready("Pipe") }
}

extension FileHandle {
    public struct AsyncBytes: AsyncSequence, @unchecked Sendable {
        public typealias Element = UInt8
        let from: FileHandle
        public struct AsyncIterator: AsyncIteratorProtocol {
            let from: FileHandle
            var kept = Data(), at = 0, done = false
            public mutating func next() async throws -> UInt8? {
                if at == kept.count {
                    guard !done else { return nil }
                    try Task.checkCancellation()
                    kept = from.availableData
                    at = 0
                    if kept.isEmpty { done = true; return nil }
                }
                defer { at += 1 }
                return kept[kept.startIndex + at]
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: from) }
    }
    public var bytes: AsyncBytes { AsyncBytes(from: self) }
}
