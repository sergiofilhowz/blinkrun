import Darwin

// A store's file: a line that says what it is, and then one piece after the other for each time that something was saved. A piece is
// whole or it isn't there: who reads stops at one that was cut short, and the next one is written over it. So a program that ends in
// the middle of a save leaves what was there before, and nothing is ever written twice. What nobody needs any more goes when the
// store is opened the next time and most of it is such.

public final class _File {
    /// Sixteen bytes, as SQLite's own files begin
    static let mark = "blinkrun store 1"
    let path: String
    private(set) var number: Int32
    private(set) var end = 0
    private(set) var node: UInt64

    init(_ path: String, new: Bool, readOnly: Bool) throws {
        self.path = path
        number = Darwin.open(path, readOnly ? O_RDONLY | O_CLOEXEC : new ? O_RDWR | O_CREAT | O_CLOEXEC : O_RDWR | O_CLOEXEC, 0o644)
        node = 0
        if number < 0 { throw POSIXError(POSIXError.Code(rawValue: errno) ?? .EIO) }
        node = UInt64(about.st_ino)
    }
    deinit { if number >= 0 { _ = Darwin.close(number) } }
    private var about: stat { var s = stat(); _ = fstat(number, &s); return s }
    var size: Int { Int(about.st_size) }
    /// Whether the file is still the one that goes by its name, and nobody has written another one over it
    var isThere: Bool { var s = stat(); return Darwin.stat(path, &s) == 0 && UInt64(s.st_ino) == node && Int(s.st_size) >= end }
    func locked<T>(_ f: () throws -> T) rethrows -> T {
        while flock(number, LOCK_EX) != 0 && errno == EINTR {}
        defer { _ = flock(number, LOCK_UN) }
        return try f()
    }
    func read(_ at: Int, _ count: Int) -> Data {
        var d = Data(count: count)
        let got = d.withUnsafeMutableBytes { b in pread(number, b.baseAddress, count, off_t(at)) }
        if got != count { fatalError("CoreData: the store at \(path) was changed by somebody else") }
        return d
    }
    /// Goes through the pieces that came since the last time. Says false if the file is none of ours.
    func follow(_ f: (_ kind: UInt8, inout _Reading) -> Void) -> Bool {
        let size = self.size
        if size <= end { return true }
        guard let base = mmap(nil, size, PROT_READ, MAP_PRIVATE, number, 0), base != MAP_FAILED else { return false }
        defer { munmap(base, size) }
        if end == 0 {
            guard size >= 16, memcmp(base, _File.mark, 16) == 0 else { return false }
            end = 16
        }
        while end + 17 <= size {
            let body = Int(base.loadUnaligned(fromByteOffset: end, as: UInt32.self)), far = Int(base.loadUnaligned(fromByteOffset: end + 4, as: UInt64.self)), from = end + 13
            guard body <= size, far <= size, from + body + far + 4 <= size else { break }
            guard base.loadUnaligned(fromByteOffset: from + body + far, as: UInt32.self) == _File.sum(UnsafeRawPointer(base + from), body) else { break }
            var r = _Reading(base + from, body, self, from + body)
            f(base.load(fromByteOffset: end + 12, as: UInt8.self), &r)
            end = from + body + far + 4
        }
        return true
    }
    /// Adds a piece. What was given of large bytes is in the file after it: `far` says where each of them begins.
    func add(_ kind: UInt8, _ w: _Writing) throws {
        let body = w.count, far = w.far.reduce(0) { $0 + $1.count }
        // What a piece that was cut short left goes first: a shorter one over it would have the rest of it behind itself.
        if size > end { _ = ftruncate(number, off_t(end)) }
        var head = _Writing()
        if end == 0 { head.bytes(Array(_File.mark.utf8)); end = 16 }
        let start = head.count == 0 ? end : 0
        head.four(UInt32(body)); head.eight(UInt64(far)); head.one(kind)
        head.raw(w.start, body)
        var at = start
        if far == 0 {
            head.four(_File.sum(w.start, body))
            try put(head, &at)
        } else {
            try put(head, &at)
            for b in w.far { let d = b.data; try d.withUnsafeBytes { try put($0, &at) } }
            var tail = _Writing()
            tail.four(_File.sum(w.start, body))
            try put(tail, &at)
        }
        end = at
    }
    /// Where the large bytes of the next piece will be, if its body has this length
    func farPlace(_ body: Int) -> Int { max(end, 16) + 13 + body }
    private func put(_ w: _Writing, _ at: inout Int) throws { try put(UnsafeRawBufferPointer(start: w.start, count: w.count), &at) }
    private func put(_ b: UnsafeRawBufferPointer, _ at: inout Int) throws {
        var done = 0
        while done < b.count {
            let n = pwrite(number, b.baseAddress! + done, b.count - done, off_t(at + done))
            if n < 0 && errno == EINTR { continue }
            if n <= 0 { throw POSIXError(POSIXError.Code(rawValue: errno) ?? .EIO) }
            done += n
        }
        at += b.count
    }
    static func sum(_ p: UnsafeRawPointer, _ count: Int) -> UInt32 {
        var h: UInt64 = 0x9E37_79B9_7F4A_7C15 ^ UInt64(count), i = 0
        while i + 8 <= count { h = (h ^ p.loadUnaligned(fromByteOffset: i, as: UInt64.self)) &* 0xFF51_AFD7_ED55_8CCD; h ^= h >> 32; i += 8 }
        while i < count { h = (h ^ UInt64(p.load(fromByteOffset: i, as: UInt8.self))) &* 0x0000_0100_0000_01B3; i += 1 }
        return UInt32(truncatingIfNeeded: h ^ h >> 29)
    }
}

/// Bytes that are being put together
public struct _Writing {
    private final class Room { var at: UnsafeMutableRawPointer, room: Int; init(_ n: Int) { at = .allocate(byteCount: n, alignment: 8); room = n }; deinit { at.deallocate() } }
    private let r = Room(256)
    private(set) var count = 0
    /// Large bytes, which come after all others
    private(set) var far: [_Blob] = []
    var start: UnsafeRawPointer { UnsafeRawPointer(r.at) }
    private mutating func grow(_ n: Int) -> UnsafeMutableRawPointer {
        if count + n > r.room {
            let room = max(r.room * 2, count + n), new = UnsafeMutableRawPointer.allocate(byteCount: room, alignment: 8)
            new.copyMemory(from: r.at, byteCount: count)
            r.at.deallocate()
            (r.at, r.room) = (new, room)
        }
        let p = r.at + count
        count += n
        return p
    }
    mutating func one(_ x: UInt8) { grow(1).storeBytes(of: x, as: UInt8.self) }
    mutating func four(_ x: UInt32) { grow(4).storeBytes(of: x, as: UInt32.self) }
    mutating func eight(_ x: UInt64) { grow(8).storeBytes(of: x, as: UInt64.self) }
    mutating func raw(_ p: UnsafeRawPointer, _ n: Int) { if n > 0 { grow(n).copyMemory(from: p, byteCount: n) } }
    mutating func bytes(_ b: [UInt8]) { b.withUnsafeBytes { if let p = $0.baseAddress { raw(p, $0.count) } } }
    mutating func number(_ n: Int) { var x = UInt64(bitPattern: Int64(n &<< 1 ^ n >> 63)); while x > 127 { one(UInt8(truncatingIfNeeded: x) | 128); x >>= 7 }; one(UInt8(x)) }
    mutating func text(_ s: String) { var s = s; s.withUTF8 { b in number(b.count); if let p = b.baseAddress { raw(p, b.count) } } }
    mutating func data(_ d: Data) { number(d.count); d.withUnsafeBytes { if let p = $0.baseAddress { raw(p, $0.count) } } }

    mutating func value(_ v: _Kept) {
        switch v {
        case .none, .one, .many, .fault: one(0)
        case .whole(let n): one(1); number(Int(n))
        case .real(let d): one(2); eight(d.bitPattern)
        case .text(let s): one(3); text(s)
        case .pair(let a, let b): one(4); eight(a); eight(b)
        case .blob(let b):
            if b.count > 4096 { one(6); number(farCount); number(b.count); farCount += b.count; far.append(b) } else { one(5); data(b.data) }
        case .any(let t): if let u = t.value as? URL { one(8); text(u.absoluteString) } else { one(7); text((t.value as? NSDecimalNumber)?.stringValue ?? "") }
        case .link(let l): one(9); number(Int(l.entity)); number(Int(l.pk))
        case .links(let all): one(10); number(all.count); for l in all { number(Int(l.entity)); number(Int(l.pk)) }
        }
    }
    private var farCount = 0
    init() {}
}
/// Bytes of a piece, read one after the other
public struct _Reading {
    private var at: UnsafeRawPointer
    private let stop: UnsafeRawPointer, file: _File, far: Int
    init(_ p: UnsafeRawPointer, _ n: Int, _ f: _File, _ far: Int) { (at, stop, file, self.far) = (p, p + n, f, far) }
    var isAtEnd: Bool { at >= stop }
    mutating func one() -> UInt8 { defer { at += 1 }; return at.load(as: UInt8.self) }
    mutating func eight() -> UInt64 { defer { at += 8 }; return at.loadUnaligned(as: UInt64.self) }
    mutating func number() -> Int {
        var x: UInt64 = 0, shift: UInt64 = 0
        while true { let b = one(); x |= UInt64(b & 127) << shift; if b < 128 { break }; shift += 7 }
        return Int(bitPattern: UInt(x >> 1)) ^ -Int(bitPattern: UInt(x & 1))
    }
    mutating func text() -> String { let n = number(); defer { at += n }; return String(decoding: UnsafeRawBufferPointer(start: at, count: n), as: UTF8.self) }
    mutating func data() -> Data { let n = number(); defer { at += n }; return n == 0 ? Data() : Data(bytes: at, count: n) }
    mutating func value() -> _Kept {
        switch one() {
        case 1: return .whole(Int64(number()))
        case 2: return .real(Double(bitPattern: eight()))
        case 3: return .text(text())
        case 4: let a = eight(); return .pair(a, eight())
        case 5: return .blob(_Blob(data()))
        case 6: let from = number(); return .blob(_Blob(file, far + from, number()))
        case 7: return .any(_Thing(NSDecimalNumber(string: text())))
        case 8: let s = text(); return URL(string: s).map { .any(_Thing($0)) } ?? .none
        case 9: let e = number(); return .link(_Link(entity: Int32(e), pk: Int64(number())))
        case 10: let n = number(); return .links((0..<n).map { _ in let e = number(); return _Link(entity: Int32(e), pk: Int64(number())) })
        default: return .none
        }
    }
}
