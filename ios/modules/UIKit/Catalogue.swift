import CoreGraphics
import Foundation

/// What an app has by name: the pictures, colours and data of its catalogues (`.xcassets`), which lie in its folder as they do in the project,
/// and pictures beside them.
@_spi(Modules) public nonisolated final class Catalogue: @unchecked Sendable {
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var all: [String: Catalogue] = [:]
    public static func of(_ b: Bundle?) -> Catalogue {
        let path = (b ?? .main).bundlePath
        return lock.withLock {
            if let c = all[path] { return c }
            let c = Catalogue(path)
            all[path] = c
            return c
        }
    }
    private let folder: String
    /// The folder of each thing, by its kind and its name
    private var places: [String: String] = [:], pictures: [String: UIImage?] = [:], colours: [String: UIColor?] = [:]
    private init(_ f: String) {
        folder = f
        for n in ((try? FileManager.default.contentsOfDirectory(atPath: f)) ?? []).sorted() where n.hasSuffix(".xcassets") { take(f + "/" + n, "") }
    }
    private func take(_ f: String, _ before: String) {
        for n in ((try? FileManager.default.contentsOfDirectory(atPath: f)) ?? []).sorted() {
            guard let dot = n.lastIndex(of: ".") else {
                guard n != "Contents.json" else { continue }
                let lends = (Self.read(f + "/" + n)["properties"] as? [String: Any])?["provides-namespace"] as? Bool == true
                take(f + "/" + n, lends ? before + n + "/" : before)
                continue
            }
            let kind = String(n[n.index(after: dot)...]), key = kind + ":" + before + n[..<dot]
            if ["imageset", "colorset", "dataset", "symbolset"].contains(kind), places[key] == nil { places[key] = f + "/" + n }
        }
    }
    private static func read(_ f: String) -> [String: Any] { FileManager.default.contents(atPath: f + "/Contents.json").flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] } ?? [:] }
    /// For light and for dark, each again for who asked for more contrast: what was said for that, or for less than that.
    private static func looks<T>(_ all: [[String: Any]], _ make: ([[String: Any]]) -> T?) -> [T?] {
        func has(_ e: [String: Any], _ v: String) -> Bool { (e["appearances"] as? [[String: Any]])?.contains { $0["value"] as? String == v } == true }
        func only(_ dark: Bool, _ high: Bool) -> T? { make(all.filter { has($0, "dark") == dark && has($0, "high") == high && !has($0, "tinted") }) }
        let light = only(false, false), dark = only(true, false) ?? light, lightHigh = only(false, true) ?? light
        return [light, dark, lightHigh, only(true, true) ?? only(true, false) ?? lightHigh]
    }
    static func look(_ t: UITraitCollection) -> Int { (t.userInterfaceStyle == .dark ? 1 : 0) + (t.accessibilityContrast == .high ? 2 : 0) }
    /// Those for an iPhone come before those for any device; what is for others isn't for us.
    private static func ours(_ all: [[String: Any]]) -> [[String: Any]] {
        func idiom(_ n: String) -> [[String: Any]] { all.filter { ($0["idiom"] as? String ?? "universal") == n } }
        return idiom("iphone") + idiom("universal")
    }

    // MARK: Pictures

    public func picture(_ name: String) -> UIImage? {
        Self.lock.withLock {
            if let p = pictures[name] { return p }
            let p = places["imageset:" + name].map(set) ?? places["symbolset:" + name].flatMap { f in SymbolTemplate.of(f) == nil ? nil : UIImage(.symbol(f), points: nil, scale: 3) } ?? file(name)
            pictures[name] = .some(p)
            return p
        }
    }
    private func set(_ f: String) -> UIImage? {
        let all = Self.read(f), says = all["properties"] as? [String: Any] ?? [:], way = says["template-rendering-intent"] as? String
        let looks = Self.looks(Self.ours(all["images"] as? [[String: Any]] ?? []).filter { $0["filename"] != nil }) { some -> UIImage? in
            // The one that is as sharp as the screen, or the sharpest below that
            func sharp(_ e: [String: Any]) -> Int { (e["scale"] as? String).flatMap { Int($0.prefix(1)) } ?? 1 }
            guard let best = some.enumerated().max(by: { (sharp($0.element), -$0.offset) < (sharp($1.element), -$1.offset) })?.element, let n = best["filename"] as? String, let data = FileManager.default.contents(atPath: f + "/" + n) else { return nil }
            let i: UIImage?
            if [".svg", ".pdf"].contains(where: n.lowercased().hasSuffix) { i = Vector.read([UInt8](data), name: n).map { UIImage(.lines($0), points: $0.size, scale: 3) } } else { i = UIImage(data: data, scale: CGFloat(sharp(best))) }
            guard let i, let r = best["resizing"] as? [String: Any], let c = r["cap-insets"] as? [String: Any] else { return i }
            func cap(_ n: String) -> CGFloat { CGFloat(number(c[n]) ?? 0) / i.scale }
            return i.resizableImage(withCapInsets: UIEdgeInsets(top: cap("top"), left: cap("left"), bottom: cap("bottom"), right: cap("right")), resizingMode: (r["center"] as? [String: Any])?["mode"] as? String == "tile" ? .tile : .stretch)
        }
        guard let first = looks[0] ?? looks[1] else { return nil }
        let i = way == "template" ? first.withRenderingMode(.alwaysTemplate) : way == "original" ? first.withRenderingMode(.alwaysOriginal) : first.with()
        if looks.contains(where: { $0 !== looks[0] }) { i.looks = looks.map { $0 ?? first } }
        return i
    }
    /// A file of the app's, whose name may say how sharp it is
    private func file(_ name: String) -> UIImage? {
        guard !name.isEmpty else { return nil }
        let dot = name.lastIndex(of: ".").flatMap { ["png", "jpg", "jpeg", "gif", "heic", "webp", "tiff", "bmp"].contains(name[name.index(after: $0)...].lowercased()) ? $0 : nil }, bare = dot.map { String(name[..<$0]) } ?? name, kind = dot.map { String(name[$0...]) } ?? ".png"
        for (mark, k) in [("@3x", 3), ("@2x", 2), ("", 1)] as [(String, CGFloat)] {
            for more in ["~iphone", ""] { if let d = FileManager.default.contents(atPath: "\(folder)/\(bare)\(mark)\(more)\(kind)") { return UIImage(data: d, scale: bare.hasSuffix("@3x") ? 3 : bare.hasSuffix("@2x") ? 2 : k) } }
        }
        return nil
    }

    // MARK: Colours

    public func colour(_ name: String) -> UIColor? {
        Self.lock.withLock {
            if let c = colours[name] { return c }
            let c = places["colorset:" + name].flatMap { f in UIColor(Self.looks(Self.ours(Self.read(f)["colors"] as? [[String: Any]] ?? [])) { $0.first.flatMap(Self.colour) }, name) }
            colours[name] = .some(c)
            return c
        }
    }
    private static func colour(_ e: [String: Any]) -> UIColor? {
        guard let c = e["color"] as? [String: Any] else { return nil }
        if let n = c["reference"] as? String { return UIColor.ofSystem(n) }
        let has = c["components"] as? [String: Any] ?? [:]
        // 0x0A and 10 are of 255 parts, 0.5 is of one.
        func part(_ n: String) -> CGFloat {
            let s = has[n] as? String ?? (has[n] as? NSNumber)?.stringValue ?? (n == "alpha" ? "1.0" : "0.0")
            if s.lowercased().hasPrefix("0x") { return CGFloat(Int(s.dropFirst(2), radix: 16) ?? 0) / 255 }
            return s.contains(".") ? CGFloat(Double(s) ?? 0) : CGFloat(Double(s) ?? 0) / (n == "alpha" && Double(s) ?? 0 <= 1 ? 1 : 255)
        }
        let a = part("alpha")
        switch c["color-space"] as? String ?? "srgb" {
        case "gray-gamma-22", "extended-gray": return UIColor(white: part("white"), alpha: a)
        case "display-p3": return UIColor(displayP3Red: part("red"), green: part("green"), blue: part("blue"), alpha: a)
        case "extended-linear-srgb":
            func bent(_ x: CGFloat) -> CGFloat { let m = abs(x), y = m <= 0.0031308 ? 12.92 * m : 1.055 * pow(m, 1 / 2.4) - 0.055; return x < 0 ? -y : y }
            return UIColor(red: bent(part("red")), green: bent(part("green")), blue: bent(part("blue")), alpha: a)
        default: return UIColor(red: part("red"), green: part("green"), blue: part("blue"), alpha: a)
        }
    }
    /// The colour of what can be tapped, when the app has one
    public static let accent: UIColor? = (Bundle.main.infoDictionary?["NSAccentColorName"] as? String).flatMap { Catalogue.of(nil).colour($0) }

    // MARK: Data

    func data(_ name: String) -> (Data, String)? {
        guard let f = places["dataset:" + name], let e = Self.ours(Self.read(f)["data"] as? [[String: Any]] ?? []).first(where: { $0["filename"] != nil }), let n = e["filename"] as? String, let d = FileManager.default.contents(atPath: f + "/" + n) else { return nil }
        return (d, e["universal-type-identifier"] as? String ?? (n.split(separator: ".").last.flatMap { UTType(filenameExtension: String($0))?.identifier }) ?? "public.data")
    }
}
public nonisolated final class NSDataAsset: NSObject, @unchecked Sendable {
    public let name: String, data: Data, typeIdentifier: String
    public convenience init?(name: String) { self.init(name: name, bundle: .main) }
    public init?(name: String, bundle: Bundle) { guard let d = Catalogue.of(bundle).data(name) else { return nil }; (self.name, data, typeIdentifier) = (name, d.0, d.1) }
}

/// A colour and a picture of a catalogue by a name that the compiler knows
public nonisolated struct ColorResource: Hashable, Sendable {
    @_spi(Modules) public let name: String, bundle: Bundle
    public init(name: String, bundle: Bundle) { (self.name, self.bundle) = (name, bundle) }
}
public nonisolated struct ImageResource: Hashable, Sendable {
    @_spi(Modules) public let name: String, bundle: Bundle
    public init(name: String, bundle: Bundle) { (self.name, self.bundle) = (name, bundle) }
}
extension UIColor { public nonisolated convenience init(resource r: ColorResource) { self.init(Catalogue.of(r.bundle).colour(r.name) ?? .clear) } }
extension UIImage { public nonisolated convenience init(resource r: ImageResource) { if let i = Catalogue.of(r.bundle).picture(r.name) { self.init(as: i) } else { self.init() } } }
