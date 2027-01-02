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
    /// Whether others have to give or take before there is something to do with a file, as with a pipe, a socket and a keyboard. Who reads
    /// or writes one of those asks first whether it can be done: the kernel would hold up every thread.
    static func waits(_ f: Int32) -> Bool { let s = _native_stat(f); return !s.isEmpty && type(s) != fileBit && type(s) != folderBit }
    static func rest(_ f: Int32, hint: Int = 0) -> [UInt8]? {
        let waits = hint == 0 && Files.waits(f)
        var out: [UInt8] = [], next = hint > 0 ? hint : 4096
        while true {
            let had = out.count
            var got = 0
            if waits { _ = _waitFile(f, 1) }
            let piece = [UInt8](unsafeUninitializedCapacity: next) { b, n in got = _native_read(f, b.baseAddress!, next); n = max(0, got) }
            if got < 0 { if got == -4 { continue }; return nil }
            if had == 0 { out = piece } else { out += piece }
            if got == 0 || hint > 0 && out.count == hint { return out }
            next = hint > 0 ? hint - out.count : min(max(4096, out.count), 1 << 20)
        }
    }
    static func put(_ f: Int32, _ bytes: UnsafeRawBufferPointer) -> Int32 {
        var at = 0
        // So much is taken at once by a pipe that has said that there is room.
        let waits = Files.waits(f), most = waits ? 4096 : bytes.count
        while at < bytes.count {
            if waits { _ = _waitFile(f, 4) }
            let n = _native_write(f, bytes.baseAddress! + at, min(most, bytes.count - at))
            if n == -4 { continue }
            if n <= 0 { return n == 0 ? 5 : Int32(-n) }
            at += n
        }
        return 0
    }
    /// Written aside and then given its name, so that who reads never finds a half.
    static func save(_ bytes: UnsafeRawBufferPointer, _ path: String, atomic: Bool, new: Bool = false, mode: Int32? = nil) throws {
        if !there(path), isShut(path) || atomic && isShut(Paths.real(path)) { throw CocoaError.file(1, path, reading: false) }
        if atomic {
            let to = Paths.real(path), had = stat(to), aside = Paths.join(Paths.parent(to).isEmpty ? "." : Paths.parent(to), ".dat.nosync\(String(_native_pid(), radix: 16)).\(String(UInt32.random(in: 0 ... .max), radix: 36))")
            if let had, type(had) == folderBit { throw CocoaError.file(21, path, reading: false, folder: true) }
            if had.map({ $0[16] & (locked | growing) != 0 }) ?? false || isShut(to) { throw CocoaError.file(1, path, reading: false) }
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
        // When it was made goes along, and all that is marked on it: what is locked has a copy that is.
        setMade(to, made(from, s))
        for name in [finder, URL.backup, bsd] { if let m = _native_mark(from, name) { _ = _native_set_mark(to, name, m) } }
        return nil
    }
    static func remove(_ path: String) -> (Int32, String)? {
        guard let s = stat(path, follow: false) else { return (_native_error(), path) }
        if s[16] & (locked | growing) != 0 || isShut(path) { return (1, path) }
        if type(s) == folderBit {
            for name in _native_list(path) { if let failed = remove(path + "/" + name) { return failed } }
            let e = _native_rmdir(path)
            return e < 0 ? (-e, path) : nil
        }
        let e = _native_unlink(path)
        return e < 0 ? (-e, path) : nil
    }
    static func date(_ s: [Int], _ at: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double(s[at] - 978_307_200) + Double(s[at + 1]) / 1e9) }
    /// A date that is further away than a file can say, as `.distantFuture`, is the last that it can.
    static func nanoseconds(_ d: Date) -> Int {
        let s = d.seconds
        guard abs(s) < 8_000_000_000 else { return s < 0 ? -.max : .max }
        return (s + 978_307_200) * 1_000_000_000 + Int((d.timeIntervalSinceReferenceDate - Double(s)) * 1e9)
    }
    /// When it was made. Linux lets nobody change that, so what an app says of it is a mark on the file.
    static func made(_ path: String, _ s: [Int]) -> Date {
        guard let m = _native_mark(path, birth), m.count == 8 else { return date(s, 14) }
        let n = m.reversed().reduce(0) { $0 << 8 | Int($1) }
        return date([n / 1_000_000_000, n % 1_000_000_000], 0)
    }
    static func setMade(_ path: String, _ d: Date) { let n = nanoseconds(d); _ = _native_set_mark(path, birth, (0..<8).map { UInt8(truncatingIfNeeded: n >> ($0 * 8)) }) }
    private static let birth = "user.blinkrun.made"
    /// When it was read and written. What was written before it was made was made then.
    static func setTimes(_ path: String, _ s: [Int], read: Int? = nil, written: Date?) -> Int32 {
        let e = _native_utimes(path, read ?? s[8] * 1_000_000_000 + s[9], written.map(nanoseconds) ?? s[10] * 1_000_000_000 + s[11])
        if e >= 0, let written, written < made(path, s) { setMade(path, written) }
        return e
    }

    // MARK: Marks

    /// What BSD has for a file, in the bits and at the place that C's `chflags` has here: one answer for both. Locked, only to grow, unseen.
    static let locked = 2, growing = 4, unseen = 0x8000
    private static let bsd = "user.\u{1}flags"
    /// What the Finder has besides: an ending that isn't shown, and a folder that is one thing.
    enum Finder { static let ending: UInt8 = 1, package: UInt8 = 2 }
    private static let finder = "user.blinkrun.finder"
    static func finder(_ path: String) -> UInt8 { _native_mark(path, finder)?.first ?? 0 }
    static func setFinder(_ path: String, _ bit: UInt8, _ on: Bool) {
        let had = finder(path), now = on ? had | bit : had & ~bit
        if now != had { put(path, finder, now == 0 ? nil : [now]) }
    }
    static func setFlag(_ path: String, _ bit: Int, _ on: Bool) {
        let had = stat(path)?[16] ?? 0, now = on ? had | bit : had & ~bit
        if now != had { put(path, bsd, now == 0 ? nil : (0..<4).map { UInt8(truncatingIfNeeded: now >> ($0 * 8)) }) }
    }
    private static func put(_ path: String, _ name: String, _ value: [UInt8]?) {
        var e = _native_set_mark(path, name, value)
        // Who may not write a file may still mark it, if it's his.
        if e == -13, let s = stat(path), _native_chmod(path, Int32(s[0] & 0o7777 | 0o200)) >= 0 { e = _native_set_mark(path, name, value); _ = _native_chmod(path, Int32(s[0] & 0o7777)) }
        if e == -95 { unready("marks on files, as hidden and locked, on a volume that keeps none") }
    }
    static func isHidden(_ path: String) -> Bool { Paths.last(path).utf8.first == 46 || stat(path, follow: false).map { $0[16] & unseen != 0 } ?? false }
    /// Whether the folder that it is in is locked: nothing comes into it and nothing leaves.
    static func isShut(_ path: String) -> Bool { let up = Paths.parent(path); return stat(up.isEmpty ? "." : up).map { $0[16] & locked != 0 } ?? false }
    /// Its name as it is shown.
    static func shown(_ path: String) -> String { let n = Paths.last(path); return finder(path) & Finder.ending != 0 && !Paths.ext(n).isEmpty ? String(n.dropLast(Paths.ext(n).count + 1)) : n }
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
        public static let atomic = Self(rawValue: 1), atomicWrite = Self(rawValue: 1), withoutOverwriting = Self(rawValue: 2)
        public static let noFileProtection = Self(rawValue: 0x10000000), completeFileProtection = Self(rawValue: 0x20000000), completeFileProtectionUnlessOpen = Self(rawValue: 0x30000000)
        public static let completeFileProtectionUntilFirstUserAuthentication = Self(rawValue: 0x40000000), completeFileProtectionWhenUserInactive = Self(rawValue: 0x50000000), fileProtectionMask = Self(rawValue: 0xf0000000)
    }
    public init(contentsOf url: URL, options: ReadingOptions = []) throws {
        if url.scheme?.lowercased() == "data" { self = try Data.inside(url); return }
        if url.isFileURL { self.init(try Files.load(url.path)) } else { self = try NSURLConnection.contents(url).0 }
    }
    /// `data:text/plain;base64,aGk=`
    static func inside(_ url: URL) throws -> Data {
        let text = url.absoluteString.dropFirst(5)
        guard let comma = text.firstIndex(of: ",") else { throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url]) }
        // (What stands there is bytes, and a text only by chance.)
        let said = Data(Kinds.unescaped(String(text[text.index(after: comma)...])))
        if text[..<comma].hasSuffix(";base64") { guard let d = Data(base64Encoded: said, options: .ignoreUnknownCharacters) else { throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url]) }; return d }
        return said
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

open class FileHandle: NSObject, NSSecureCoding, @unchecked Sendable {
    /// One that stands for a file can't be kept for later.
    public required init?(coder c: NSCoder) { nil }
    open func encode(with c: NSCoder) { unready("an open file in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public private(set) var fileDescriptor: Int32
    private var closes: Bool
    /// Are called again and again, each on a stack of its own, as long as there is something to read or room for more.
    open var readabilityHandler: (@Sendable (FileHandle) -> Void)? { didSet { tell(&reader, 1) } }
    open var writeabilityHandler: (@Sendable (FileHandle) -> Void)? { didSet { tell(&writer, 4) } }
    private var reader = 0, writer = 0
    private func handler(_ events: UInt16) -> ((FileHandle) -> Void)? { events == 1 ? readabilityHandler : writeabilityHandler }
    private func tell(_ stack: inout Int, _ events: UInt16) {
        if stack != 0 { return _wake(stack) }
        if handler(events) == nil { return }
        stack = _spawn { [weak self] in
            while let file = self?.fileDescriptor, file >= 0, self?.handler(events) != nil {
                let came = _waitFiles([(file, events)])[0]
                // Somebody else has closed it.
                if came & 32 != 0 { break }
                if came != 0, let h = self, h.fileDescriptor == file { h.handler(events)?(h) }
            }
            if events == 1 { self?.reader = 0 } else { self?.writer = 0 }
        }
    }
    /// Who waits for something of this file finds that it is gone.
    private func leave() { for s in [reader, writer] where s != 0 { _wake(s) } }
    private lazy var waits = Files.waits(fileDescriptor)

    public init(fileDescriptor f: Int32, closeOnDealloc: Bool) { (fileDescriptor, closes) = (f, closeOnDealloc) }
    public convenience init(fileDescriptor f: Int32) { self.init(fileDescriptor: f, closeOnDealloc: false) }
    deinit { leave(); if closes, fileDescriptor >= 0 { leaveFile(fileDescriptor) } }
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
            if waits { _ = _waitFile(fileDescriptor, 1) }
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
    open func close() throws { if fileDescriptor >= 0 { leave(); leaveFile(fileDescriptor); fileDescriptor = -1 } }

    open var availableData: Data {
        let n = 1 << 16
        if waits { _ = _waitFile(fileDescriptor, 1) }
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
    public override init() {
        var ends: [Int32] = [-1, -1]
        // pipe2, and that it ends where another program begins
        ends.withUnsafeMutableBytes { _ = _native_call(293, Int(bitPattern: $0.baseAddress!), 0o2000000) }
        (fileHandleForReading, fileHandleForWriting) = (FileHandle(fileDescriptor: ends[0], closeOnDealloc: true), FileHandle(fileDescriptor: ends[1], closeOnDealloc: true))
    }
}

// MARK: Told once by a notification

public let NSFileHandleNotificationDataItem = "NSFileHandleNotificationDataItem", NSFileHandleNotificationFileHandleItem = "NSFileHandleNotificationFileHandleItem"
extension NSNotification.Name {
    public static let NSFileHandleDataAvailable = Self("NSFileHandleDataAvailableNotification"), NSFileHandleConnectionAccepted = Self("NSFileHandleConnectionAcceptedNotification"), NSFileHandleReadToEndOfFileCompletion = Self("NSFileHandleReadToEndOfFileCompletionNotification")
}
extension FileHandle {
    public static let readCompletionNotification = Notification.Name("NSFileHandleReadCompletionNotification")
    /// Does it beside all else, and tells of it on the run loop of who has asked.
    private func beside(_ name: Notification.Name, _ modes: [RunLoop.Mode]?, _ work: @escaping () -> [String: Any]?) {
        let loop = RunLoop.current
        _ = _spawn { let all = work(); loop.perform(inModes: modes ?? [.default]) { NotificationCenter.default.post(name: name, object: self, userInfo: all) } }
    }
    public func readInBackgroundAndNotify(forModes modes: [RunLoop.Mode]?) { beside(Self.readCompletionNotification, modes) { [NSFileHandleNotificationDataItem: self.availableData] } }
    public func readInBackgroundAndNotify() { readInBackgroundAndNotify(forModes: nil) }
    public func readToEndOfFileInBackgroundAndNotify(forModes modes: [RunLoop.Mode]?) { beside(.NSFileHandleReadToEndOfFileCompletion, modes) { [NSFileHandleNotificationDataItem: self.readDataToEndOfFile()] } }
    public func readToEndOfFileInBackgroundAndNotify() { readToEndOfFileInBackgroundAndNotify(forModes: nil) }
    public func waitForDataInBackgroundAndNotify(forModes modes: [RunLoop.Mode]?) { beside(.NSFileHandleDataAvailable, modes) { _ = _waitFile(self.fileDescriptor, 1); return [:] } }
    public func waitForDataInBackgroundAndNotify() { waitForDataInBackgroundAndNotify(forModes: nil) }
    public func acceptConnectionInBackgroundAndNotify(forModes modes: [RunLoop.Mode]?) {
        beside(.NSFileHandleConnectionAccepted, modes) {
            _ = _waitFile(self.fileDescriptor, 1)
            return [NSFileHandleNotificationFileHandleItem: FileHandle(fileDescriptor: _accept(self.fileDescriptor).file, closeOnDealloc: true)]
        }
    }
    public func acceptConnectionInBackgroundAndNotify() { acceptConnectionInBackgroundAndNotify(forModes: nil) }
}

extension FileHandle {
    public struct AsyncBytes: AsyncSequence, @unchecked Sendable {
        public typealias Element = UInt8
        let from: FileHandle
        public typealias AsyncIterator = Iterator
        public struct Iterator: AsyncIteratorProtocol {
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
