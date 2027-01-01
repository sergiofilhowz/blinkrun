import Foundation

// A `.storyboard` or a `.xib` as Interface Builder keeps it. An app has the file itself, not what Apple's tools make of it, so this
// reads its XML while the app runs. Of a file its bytes are kept, and where each scene begins in them: what is in a scene is read when
// somebody asks for it, and given back once it's on the screen.

/// An element of the file.
nonisolated final class BoardNode {
    let tag: String, file: BoardFile
    private(set) var attributes: [(name: String, value: String, isRead: Bool)], kids: [BoardNode] = []
    /// What is written in it, of those that have words and no elements.
    private(set) var text = ""
    /// Where its content is, if it wasn't read along with what it is in: a cell that is a model for others, or the view of a controller.
    private var later: Range<Int>?
    init(_ t: String, _ a: [(name: String, value: String, isRead: Bool)], _ f: BoardFile) { (tag, attributes, file) = (t, a, f) }

    subscript(_ name: String) -> String? { for i in attributes.indices where attributes[i].name == name { attributes[i].isRead = true; return attributes[i].value }; return nil }
    var isSeen = false
    /// What nobody asked for
    var unread: [String] { attributes.filter { !$0.isRead }.map(\.name) + kids.filter { !$0.isSeen }.map { $0.key ?? $0.tag } }
    var id: String { self["id"] ?? "" }
    var key: String? { self["key"] }
    func bool(_ name: String) -> Bool? { self[name].map { $0 == "YES" } }
    func number(_ name: String) -> CGFloat? { self[name].flatMap(BoardNode.number) }
    func whole(_ name: String) -> Int? { self[name].flatMap { Int($0) } }
    static func number(_ s: String) -> CGFloat? { Double(s).map { CGFloat($0) } }
    /// The one that is its property of this name
    func kid(_ key: String) -> BoardNode? { let k = kids.first { $0.key == key }; k?.isSeen = true; return k }
    func each(_ tag: String) -> [BoardNode] { let all = kids.filter { $0.tag == tag }; all.forEach { $0.isSeen = true }; return all }
    func list(_ tag: String) -> BoardNode? { let k = kids.first { $0.tag == tag }; k?.isSeen = true; return k }
    /// What is in the list of this name
    func all(_ tag: String) -> [BoardNode] { list(tag)?.kids ?? [] }

    /// The same with its content, which isn't kept here: every cell reads its model again.
    var opened: BoardNode {
        guard let later else { return self }
        let n = BoardNode(tag, attributes, file)
        file.read { $0.content(of: n, from: later.lowerBound) }
        return n
    }
    /// Every way out of this scene
    var segues: [BoardNode] { later.map { r in file.read { $0.at = r.lowerBound; return $0.segues(to: r.upperBound) } } ?? [] }
    func take(_ k: BoardNode) { kids.append(k) }
    fileprivate func take(_ t: String) { text = t }
    fileprivate func wait(_ r: Range<Int>) { later = r }

    // MARK: What else it is on a screen of another size

    /// What a file says for some sizes only: `heightClass=regular-widthClass=compact`, both of which the screen has to be.
    private static func fits(_ key: String, _ t: UITraitCollection) -> Bool {
        key.split(separator: "-").allSatisfy { part in
            guard let eq = part.firstIndex(of: "=") else { return part == "default" }
            let want = part[part.index(after: eq)...] == "compact" ? UIUserInterfaceSizeClass.compact : .regular
            return (part[..<eq] == "widthClass" ? t.horizontalSizeClass : t.verticalSizeClass) == want
        }
    }
    var varies: Bool { kids.contains { $0.tag == "variation" } }
    /// Whether it is another in some size class
    var turns: Bool { kids.contains { $0.tag == "variation" && $0.key != "default" } }
    /// What this says and `o` doesn't, of one thing in two size classes. What neither says is as in `usual`.
    func other(than o: BoardNode, _ usual: [String: String]) -> BoardNode {
        let n = BoardNode(tag, attributes.filter { a in a.name == "id" || (o.attributes.first { $0.name == a.name }?.value ?? usual[a.name]) != a.value }, file)
        for a in o.attributes { if let u = usual[a.name], a.value != u, !attributes.contains(where: { $0.name == a.name }) { n.attributes.append((a.name, u, false)) } }
        n.kids = kids.filter { k in !o.kids.contains { $0 === k } }
        return n
    }
    /// As it is for a screen like this, and those in it that aren't there then.
    func settled(_ t: UITraitCollection) -> (node: BoardNode, without: Set<String>) {
        guard varies else { return (self, []) }
        let n = BoardNode(tag, attributes, file)
        n.kids = kids.filter { $0.tag != "variation" }
        var without = Set<String>()
        for v in kids where v.tag == "variation" && Self.fits(v.key ?? "", t) {
            for a in v.attributes where a.name != "key" { n.attributes.removeAll { $0.name == a.name }; n.attributes.append(a) }
            for k in v.kids {
                guard k.tag == "mask" else { n.kids.removeAll { $0.key == k.key }; n.kids.append(k); continue }
                for m in k.kids { if let r = m["reference"] { if m.tag == "exclude" { without.insert(r) } else { without.remove(r) } } }
            }
        }
        return (n, without)
    }
}

/// Goes through the bytes.
nonisolated struct BoardReader {
    let file: BoardFile, p: UnsafeBufferPointer<UInt8>
    var at = 0

    private static func decoded(_ b: UnsafeBufferPointer<UInt8>) -> String {
        guard b.contains(38) else { return String(decoding: b, as: UTF8.self) }
        var out: [UInt8] = [], i = 0
        while i < b.count {
            guard b[i] == 38, let end = b[i...].firstIndex(of: 59) else { out.append(b[i]); i += 1; continue }
            let name = String(decoding: b[(i + 1)..<end], as: UTF8.self)
            switch name {
            case "amp": out.append(38)
            case "lt": out.append(60)
            case "gt": out.append(62)
            case "quot": out.append(34)
            case "apos": out.append(39)
            default:
                let n = name.hasPrefix("#x") ? UInt32(name.dropFirst(2), radix: 16) : name.hasPrefix("#") ? UInt32(name.dropFirst()) : nil
                if let n, let u = Unicode.Scalar(n) { out += Array(String(Character(u)).utf8) } else { out += b[i...end] }
            }
            i = end + 1
        }
        return String(decoding: out, as: UTF8.self)
    }
    private func text(_ r: Range<Int>) -> String { Self.decoded(UnsafeBufferPointer(rebasing: p[r])) }
    /// On to the next `<` that begins or ends an element. Whether there is one.
    private mutating func tag() -> Bool {
        while at < p.count {
            if p[at] != 60 { at += 1; continue }
            guard at + 1 < p.count, p[at + 1] == 33 || p[at + 1] == 63 else { return true }
            // `<!-- … -->`, `<?xml … ?>`
            let long = at + 3 < p.count && p[at + 2] == 45 && p[at + 3] == 45
            at += long ? 4 : 2
            while at < p.count, !(p[at] == 62 && (!long || p[at - 1] == 45 && p[at - 2] == 45)) { at += 1 }
        }
        return false
    }
    private static func isSpace(_ b: UInt8) -> Bool { b == 32 || b == 10 || b == 13 || b == 9 }
    /// The beginning of an element, `at` being at its `<` and then behind its `>`; and whether that is all of it.
    private mutating func begin() -> (BoardNode, whole: Bool) {
        at += 1
        var from = at
        while at < p.count, !Self.isSpace(p[at]), p[at] != 62, p[at] != 47 { at += 1 }
        let name = text(from..<at)
        var all: [(name: String, value: String, isRead: Bool)] = []
        while at < p.count {
            if Self.isSpace(p[at]) { at += 1; continue }
            if p[at] == 62 { at += 1; return (BoardNode(name, all, file), false) }
            if p[at] == 47 { at += 2; return (BoardNode(name, all, file), true) }
            from = at
            while at < p.count, p[at] != 61 { at += 1 }
            let a = text(from..<at)
            while at < p.count, p[at] != 34, p[at] != 39 { at += 1 }
            let mark = at < p.count ? p[at] : 34
            at += 1
            from = at
            while at < p.count, p[at] != mark { at += 1 }
            all.append((a, text(from..<min(at, p.count)), false))
            at += 1
        }
        return (BoardNode(name, all, file), true)
    }
    /// Past all that is in an element, and its end.
    private mutating func skip() {
        var depth = 1
        while depth > 0, tag() {
            let ends = p[at + 1] == 47
            var quote: UInt8 = 0
            while at < p.count, quote != 0 || p[at] != 62 { if quote == 0 { if p[at] == 34 || p[at] == 39 { quote = p[at] } } else if p[at] == quote { quote = 0 }; at += 1 }
            if ends { depth -= 1 } else if p[at - 1] != 47 { depth += 1 }
            at += 1
        }
    }
    private static let worded: Set<String> = ["string", "mutableString", "data", "mutableData"]
    /// What is in an element, from here to its end.
    private mutating func content(_ n: BoardNode, _ under: BoardNode?) {
        if Self.worded.contains(n.tag) {
            let from = at
            while at < p.count, p[at] != 60 { at += 1 }
            n.take(text(from..<at))
        }
        while tag() {
            if p[at + 1] == 47 { while at < p.count, p[at] != 62 { at += 1 }; at += 1; return }
            let (k, whole) = begin()
            n.take(k)
            if whole { continue }
            if n.tag == "prototypes" || n.tag == "cells" && under?.tag == "collectionView" || k.key == "view" && n.tag.hasSuffix("ontroller") || n.tag == "scenes" || n.tag == "document" && k.tag == "objects" {
                let from = at
                skip()
                k.wait(from..<at)
            } else { content(k, n) }
        }
    }
    mutating func content(of n: BoardNode, from: Int) { at = from; content(n, nil) }
    /// All segues between here and there, wherever they are in it
    mutating func segues(to end: Int) -> [BoardNode] {
        var all: [BoardNode] = []
        while tag(), at < end {
            if p[at + 1] == 47 { at += 1; continue }
            // `<segue `
            guard at + 7 < end, p[at + 1] == 115, p[at + 2] == 101, p[at + 3] == 103, p[at + 4] == 117, p[at + 5] == 101, p[at + 6] == 32 else { at += 1; continue }
            let (k, whole) = begin()
            if !whole { content(k, nil) }
            all.append(k)
        }
        return all
    }
    mutating func document() -> BoardNode? {
        guard tag() else { return nil }
        let (n, whole) = begin()
        if !whole { content(n, nil) }
        return n
    }
}

nonisolated final class BoardFile {
    private let bytes: [UInt8]
    let name: String, bundle: Bundle
    private(set) var root: BoardNode!
    /// Whether the words are those of another language, whose file has only them.
    private var table: String?
    /// The scenes by the id of their controller, and that by the name that the app asks for.
    private(set) var scenes: [String: BoardNode] = [:], named: [String: String] = [:]

    private struct Kept { weak var file: BoardFile? }
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var open: [String: Kept] = [:]
    static func find(_ name: String, _ ext: String, _ b: Bundle) -> BoardFile? {
        guard let path = b.path(forResource: name, ofType: ext) else { return nil }
        return lock.withLock {
            if let f = open[path]?.file { return f }
            guard let f = BoardFile(path, name, b) else { return nil }
            open[path] = Kept(file: f)
            return f
        }
    }
    private init?(_ path: String, _ n: String, _ b: Bundle) {
        guard let d = FileManager.default.contents(atPath: path) else { return nil }
        (bytes, name, bundle) = ([UInt8](d), n, b)
        // What Apple's tools made of one begins so.
        if bytes.starts(with: Array("NIBArchive".utf8)) || bytes.starts(with: Array("bplist".utf8)) { unready("the compiled nib \(n)") as Void }
        guard let r = read({ $0.document() }), r.tag == "document" else { return nil }
        root = r
        let lies = (path as NSString).deletingLastPathComponent
        if !lies.hasSuffix(".lproj") || lies.hasSuffix("/Base.lproj") { table = n }
        for s in r.all("scenes") {
            // What has to be known of a scene before it's shown is at its beginning.
            for o in s.opened.all("objects") where o["sceneMemberID"] == "viewController" {
                scenes[o.id] = s
                if let i = o["storyboardIdentifier"] { named[i] = o.id }
            }
        }
    }
    func read<T>(_ f: (inout BoardReader) -> T) -> T { bytes.withUnsafeBufferPointer { var r = BoardReader(file: self, p: $0); return f(&r) } }
    /// Words in the language of who uses the app, `key` being what Interface Builder calls them: `text`, `normalTitle`…
    func words(_ s: String?, _ id: String, _ key: String) -> String? {
        guard let table, !id.isEmpty else { return s }
        let none = "\u{0}", found = bundle.localizedString(forKey: id + "." + key, value: none, table: table)
        return found == none ? s : found
    }
    /// A colour or a picture's size that the file knows of by itself
    func resource(_ tag: String, _ name: String) -> BoardNode? { root.all("resources").first { $0.tag == tag && $0["name"] == name } }
}
