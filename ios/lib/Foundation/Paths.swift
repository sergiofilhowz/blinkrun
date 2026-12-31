/// The names in a path. All of it is on bytes: `/` and `.` are never part of another character.
enum Paths {
    /// Without the slashes at the end; `/` alone stays.
    static func trimmed(_ path: String) -> String {
        guard path.utf8.last == 47, path.utf8.count > 1 else { return path }
        var bytes = path.utf8[...]
        while bytes.last == 47, bytes.count > 1 { bytes = bytes.dropLast() }
        return String(Substring(bytes))
    }
    static func last(_ path: String) -> String {
        let path = trimmed(path)
        guard path != "/", let slash = path.utf8.lastIndex(of: 47) else { return path }
        return String(path[path.utf8.index(after: slash)...])
    }
    /// What a path is in: `/a/b` in `/a`, `/a` in `/`, `a` in nothing.
    static func parent(_ path: String) -> String {
        let path = trimmed(path)
        guard let slash = path.utf8.lastIndex(of: 47) else { return "" }
        return slash == path.startIndex ? "/" : trimmed(String(path[..<slash]))
    }
    static func ext(_ path: String) -> String {
        let name = last(path)
        guard let dot = name.utf8.lastIndex(of: 46), dot != name.startIndex, name.utf8.index(after: dot) != name.endIndex else { return "" }
        let ext = name[name.utf8.index(after: dot)...]
        // A name with a space after its dot has none, for Apple.
        return ext.utf8.contains(32) || name.utf8.prefix(while: { $0 == 46 }).count == name.utf8.distance(from: name.startIndex, to: dot) + 1 ? "" : String(ext)
    }
    static func withoutExt(_ path: String) -> String {
        let ext = ext(path)
        let path = trimmed(path)
        return ext.isEmpty ? squeezed(path) : String(decoding: path.utf8.dropLast(ext.utf8.count + 1), as: UTF8.self)
    }
    static func join(_ path: String, _ more: String) -> String {
        if path.isEmpty { return trimmed(squeezed(more)) }
        if more.isEmpty { return trimmed(squeezed(path)) }
        return trimmed(squeezed("\(path)/\(more)"))
    }
    /// One slash where there are several.
    static func squeezed(_ path: String) -> String {
        var before: UInt8 = 0, twice = false
        for c in path.utf8 { if c == 47, before == 47 { twice = true; break }; before = c }
        guard twice else { return path }
        var out: [UInt8] = []
        for c in path.utf8 where !(c == 47 && out.last == 47) { out.append(c) }
        return String(decoding: out, as: UTF8.self)
    }
    static func parts(_ path: String) -> [String] {
        var all = path.utf8.split(separator: 47).map { String(Substring($0)) }
        if path.utf8.first == 47 { all.insert("/", at: 0) }
        if path.utf8.last == 47, path.utf8.count > 1, !all.isEmpty, all != ["/"] { all.append("/") }
        return all
    }
    /// `.` and `..` worked out, by the words alone.
    static func resolved(_ path: String) -> String {
        let whole = path.utf8.first == 47
        var kept: [Substring] = []
        for part in path.utf8.split(separator: 47).map({ Substring($0) }) where part != "." {
            if part == "..", let last = kept.last, last != ".." { kept.removeLast() } else if part != ".." || !whole { kept.append(part) }
        }
        let all = kept.joined(separator: "/")
        return whole ? "/" + all : all
    }
    static func expanded(_ path: String) -> String {
        guard path.utf8.first == 126 else { return path }
        let slash = path.utf8.firstIndex(of: 47) ?? path.endIndex
        guard slash == path.utf8.index(after: path.startIndex) else { return path }
        return trimmed(NSHomeDirectory() + path[slash...])
    }
    /// As `standardizingPath`: `~` opened up, `.` and `..` taken away, and links followed where a `..` would go through one.
    static func standard(_ path: String) -> String {
        let p = trimmed(squeezed(expanded(path)))
        guard p.utf8.first == 47 else { return dotless(p) }
        return short(p.utf8.split(separator: 47).contains { $0.elementsEqual("..".utf8) } ? real(p) : resolved(p))
    }
    /// Where the links of a path lead; one that ends nowhere stays as it is.
    static func followed(_ path: String) -> String {
        let p = trimmed(squeezed(expanded(path)))
        guard p.utf8.first == 47 else { return dotless(p) }
        let to = real(p)
        return Files.stat(to, follow: false) != nil ? short(to) : resolved(p)
    }
    private static func short(_ path: String) -> String {
        guard path.hasPrefix("/private/") else { return path }
        let less = String(path.dropFirst(8))
        return Files.stat(less, follow: false) != nil ? less : path
    }
    private static func dotless(_ path: String) -> String { path.utf8.split(separator: 47).map { Substring($0) }.filter { $0 != "." }.joined(separator: "/") }
    /// What the folder of links leads to, one after the other; a path that isn't there stays as it is from there on.
    static func real(_ path: String) -> String {
        var left = Array(path.utf8.split(separator: 47).map { String(Substring($0)) }.reversed()), at = "", turns = 0
        while let part = left.popLast() {
            if part == "." { continue }
            if part == ".." { at = parent(at); if at == "/" { at = "" }; continue }
            let next = "\(at)/\(part)"
            if turns < 64, let link = _native_readlink(next) {
                turns += 1
                if link.utf8.first == 47 { at = "" }
                left += link.utf8.split(separator: 47).map { String(Substring($0)) }.reversed()
            } else { at = next }
        }
        return at.isEmpty ? "/" : at
    }
}
