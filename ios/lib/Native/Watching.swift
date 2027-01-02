// What is done to files and folders, whoever does it: what the kernel's `kqueue` tells of a file that is open, over Linux's inotify.
// Nothing is open and nobody waits before the first file is watched.

/// What is told, with the numbers of `NOTE_…` and `DispatchSource.FileSystemEvent`
public enum _Told { public static let delete: UInt32 = 1, write: UInt32 = 2, extend: UInt32 = 4, attrib: UInt32 = 8, link: UInt32 = 16, rename: UInt32 = 32 }

/// Somebody who watches the file of a number of the program's.
public final class _Watch {
    fileprivate let file: Int32, hear: (UInt32) -> Void
    fileprivate unowned let node: Node
    fileprivate init(_ file: Int32, _ node: Node, _ hear: @escaping (UInt32) -> Void) { (self.file, self.node, self.hear) = (file, node, hear) }
}
/// What a file is, as `fstat` has it
private struct Kind: Equatable {
    var place: UInt, number: UInt, links: UInt, size: Int, isFolder: Bool, isFile: Bool
    init?(_ file: Int32) {
        var all = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
        guard withUnsafeMutablePointer(to: &all, { _native_call(5, Int(file), Int(bitPattern: $0)) }) == 0 else { return nil }
        (place, number, links, size) = (UInt(bitPattern: all.0), UInt(bitPattern: all.1), UInt(bitPattern: all.2), all.6)
        let mode = all.3 & 0xF000
        (isFolder, isFile) = (mode == 0x4000, mode == 0x8000)
    }
    func isSame(as o: Kind) -> Bool { return place == o.place && number == o.number }
}
private final class Node {
    let name: Int32
    var kind: Kind, all: [_Watch] = []
    /// A folder that is no more is only told of by the one it was in.
    var above: Int32?
    init(_ name: Int32, _ kind: Kind) { (self.name, self.kind) = (name, kind) }
}
private let changed: UInt32 = 2, attributes: UInt32 = 4, movedFrom: UInt32 = 0x40, movedTo: UInt32 = 0x80, made: UInt32 = 0x100, gone: UInt32 = 0x200, goneItself: UInt32 = 0x400, movedItself: UInt32 = 0x800, overflowed: UInt32 = 0x4000, ofFolder: UInt32 = 0x4000_0000
private let more: Int = 0x2000_0000

public enum _Files {
    /// Of inotify, and who waits for what it says
    private static var file: Int32 = -1, stack = 0
    private static var nodes: [Int32: Node] = [:], above: [Int32: Int] = [:]

    /// Nil: no such file, or none that can be watched.
    public static func watch(_ number: Int32, _ hear: @escaping (UInt32) -> Void) -> _Watch? {
        guard let kind = Kind(number), kind.isFile || kind.isFolder else { return nil }
        if file < 0 {
            let n = _native_call(294, 0o2004000)
            guard n >= 0 else { return nil }
            // The program counts on the lowest numbers.
            let high = _native_call(72, n, 1030, 200)
            file = Int32(high < 0 ? n : high)
            if high >= 0 { _ = _native_call(3, n) }
        }
        let mask = kind.isFolder ? attributes | movedFrom | movedTo | made | gone | movedItself : changed | attributes | movedItself
        let name = add("/proc/self/fd/\(number)", mask)
        guard name >= 0 else { if nodes.isEmpty { close() }; return nil }
        let node = nodes[name] ?? Node(name, kind), one = _Watch(number, node, hear)
        nodes[name] = node
        node.all.append(one)
        if kind.isFolder, node.above == nil { look(node) }
        if stack == 0 { stack = _spawn { listen() } }
        return one
    }
    public static func stop(_ one: _Watch) {
        let node = one.node
        node.all.removeAll { $0 === one }
        if node.all.isEmpty { leave(node) }
    }
    /// A number of the program's is closed: nobody hears of its file by it any more.
    public static func closed(_ number: Int32) {
        if nodes.isEmpty { return }
        for node in Array(nodes.values) where node.all.contains(where: { $0.file == number }) {
            node.all.removeAll { $0.file == number }
            if node.all.isEmpty { leave(node) }
        }
    }
    private static func add(_ path: String, _ mask: UInt32) -> Int32 { return path.withCString { Int32(_native_call(254, Int(file), Int(bitPattern: $0), Int(mask) | more)) } }
    private static func leave(_ node: Node) {
        nodes[node.name] = nil
        if let a = node.above { release(a) }
        if above[node.name] == nil { _ = _native_call(255, Int(file), Int(node.name)) }
        if nodes.isEmpty { _wake(stack) }
    }
    private static func release(_ name: Int32) {
        let n = above[name]! - 1
        above[name] = n == 0 ? nil : n
        if n == 0, nodes[name] == nil { _ = _native_call(255, Int(file), Int(name)) }
    }
    /// Asks the folder that this one is in now.
    private static func look(_ node: Node) {
        if let a = node.above { release(a); node.above = nil }
        let name = add("/proc/self/fd/\(node.all[0].file)/..", gone)
        if name >= 0 { above[name, default: 0] += 1; node.above = name }
    }
    private static func close() {
        _ = _native_call(3, Int(file))
        (file, stack) = (-1, 0)
    }
    private static func listen() {
        let room = 4096, b = UnsafeMutableRawPointer.allocate(byteCount: room, alignment: 8)
        defer { b.deallocate() }
        while !nodes.isEmpty {
            guard _waitFiles([(file, 1)])[0] != 0 else { continue }
            let n = _native_call(0, Int(file), Int(bitPattern: b), room)
            var i = 0
            while i < n {
                let name = b.load(fromByteOffset: i, as: Int32.self), what = b.load(fromByteOffset: i + 4, as: UInt32.self), length = Int(b.load(fromByteOffset: i + 12, as: UInt32.self))
                i += 16 + length
                hear(name, what, ofPart: length > 0)
            }
        }
        close()
    }
    private static func hear(_ name: Int32, _ what: UInt32, ofPart: Bool) {
        // So much was done that some of it was lost: whoever watches looks again.
        if what & overflowed != 0 { for one in Array(nodes.values) { say(one, _Told.write | _Told.attrib) }; return }
        if what & gone != 0, above[name] != nil {
            for one in Array(nodes.values) where one.above == name { if let k = now(one), k.links == 0 { say(one, _Told.delete | _Told.link) } }
        }
        guard let node = nodes[name] else { return }
        if ofPart {
            if what & (made | gone | movedFrom | movedTo) != 0 { say(node, what & ofFolder != 0 && node.kind.isFolder ? _Told.write | _Told.link : _Told.write) }
            return
        }
        guard let k = now(node) else { return }
        let old = node.kind
        node.kind = k
        if what & changed != 0 { say(node, k.size > old.size ? _Told.write | _Told.extend : k.size < old.size ? k.size == 0 ? _Told.attrib : _Told.write | _Told.extend | _Told.attrib : _Told.write) }
        if what & attributes != 0 { say(node, k.links == old.links ? _Told.attrib : k.links == 0 ? _Told.delete | _Told.link : _Told.link) }
        if what & movedItself != 0 { say(node, _Told.rename); if k.isFolder { look(node) } }
    }
    /// What the file is now, by who still has it open
    private static func now(_ node: Node) -> Kind? {
        while let one = node.all.first {
            if let k = Kind(one.file), k.isSame(as: node.kind) { return k }
            node.all.removeFirst()
        }
        leave(node)
        return nil
    }
    private static func say(_ node: Node, _ what: UInt32) { for one in node.all { one.hear(what) } }
}
