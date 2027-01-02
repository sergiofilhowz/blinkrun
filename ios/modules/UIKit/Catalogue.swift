@_spi(Modules) import CoreGraphics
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
            let c = Catalogue(path, b == nil || path == Bundle.main.bundlePath ? "main" : b!.bundleIdentifier ?? path)
            all[path] = c
            return c
        }
    }
    private let folder: String
    /// What a picture of it is described with: `main`, or what the bundle calls itself
    private let title: String
    /// The folder of each thing, by its kind and its name
    private var places: [String: String] = [:], pictures: [String: UIImage?] = [:], colours: [String: UIColor?] = [:]
    private init(_ f: String, _ t: String) {
        (folder, title) = (f, t)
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
            if kind == "spriteatlas" { take(f + "/" + n, before); continue }
            if ["imageset", "colorset", "dataset", "symbolset", "appiconset"].contains(kind), places[key] == nil { places[key] = f + "/" + n }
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

    /// The same one each time, for what holds now or is asked for. SwiftUI finds no files that lie beside the catalogues.
    public func picture(_ name: String, files: Bool = true, for t: UITraitCollection? = nil) -> UIImage? { first(name, files).map { p in p.looks.map { $0[Self.look(t ?? .current)] } ?? p } }
    private func first(_ name: String, _ files: Bool) -> UIImage? {
        Self.lock.withLock {
            let own = places["imageset:" + name], sign = own == nil ? places["symbolset:" + name] : nil
            guard files || own != nil || sign != nil else { return nil }
            if let p = pictures[name] { return p }
            let found = own.map(set) ?? sign.flatMap { f in SymbolTemplate.of(f) == nil ? nil : UIImage(.symbol(f), points: nil, scale: 3) }, p = found ?? file(name)
            for p in p?.looks ?? p.map({ [$0] }) ?? [] { p.call(name, of: found == nil ? "" : title) }
            pictures[name] = .some(p)
            return p
        }
    }
    /// What the app shows itself by on the home screen, in the light
    var icon: UIImage? {
        let all = places.filter { $0.key.hasPrefix("appiconset:") }
        guard let f = all["appiconset:AppIcon"] ?? all.min(by: { $0.key < $1.key })?.value else { return nil }
        func large(_ e: [String: Any]) -> Double { (e["size"] as? String).flatMap { Double($0.prefix { $0 != "x" }) } ?? 0 }
        let some = (Self.read(f)["images"] as? [[String: Any]] ?? []).filter { $0["filename"] != nil && $0["appearances"] == nil && ["universal", "iphone", "ios-marketing"].contains($0["idiom"] as? String ?? "") }
        return some.max { large($0) < large($1) }.flatMap { $0["filename"] as? String }.flatMap { FileManager.default.contents(atPath: f + "/" + $0) }.flatMap { UIImage(data: $0) }
    }
    private func set(_ f: String) -> UIImage? {
        let all = Self.read(f), says = all["properties"] as? [String: Any] ?? [:], way = says["template-rendering-intent"] as? String
        let looks = Self.looks(Self.ours(all["images"] as? [[String: Any]] ?? []).filter { $0["filename"] != nil }) { some -> UIImage? in
            // The one that is as sharp as the screen, or the sharpest below that
            func sharp(_ e: [String: Any]) -> Int { (e["scale"] as? String).flatMap { Int($0.prefix(1)) } ?? 1 }
            guard let best = some.enumerated().max(by: { (sharp($0.element), -$0.offset) < (sharp($1.element), -$1.offset) })?.element, let n = best["filename"] as? String, let data = FileManager.default.contents(atPath: f + "/" + n) else { return nil }
            var i: UIImage?
            if [".svg", ".pdf"].contains(where: n.lowercased().hasSuffix) {
                let v = Vector.read([UInt8](data), name: n)
                if says["preserves-vector-representation"] as? Bool != true { v?.flatten() }
                i = v.map { UIImage(.lines($0), points: $0.size, scale: 3) }
            } else { i = UIImage(data: data, scale: CGFloat(sharp(best))) }
            guard let r = best["resizing"] as? [String: Any], let c = r["cap-insets"] as? [String: Any] else { return i }
            let center = r["center"] as? [String: Any] ?? [:]
            func cap(_ n: String) -> Int { Int(number(c[n]) ?? 0) }
            let caps = (top: cap("top"), left: cap("left"), bottom: cap("bottom"), right: cap("right"))
            i = i.flatMap { Self.cut($0, (caps.left, number(center["width"]), caps.right), (caps.top, number(center["height"]), caps.bottom)) }
            return i.map { i in let k = 1 / i.scale; return i.resizableImage(withCapInsets: UIEdgeInsets(top: CGFloat(caps.top) * k, left: CGFloat(caps.left) * k, bottom: CGFloat(caps.bottom) * k, right: CGFloat(caps.right) * k), resizingMode: center["mode"] as? String == "tile" ? .tile : .stretch) }
        }
        guard let first = looks[0] ?? looks[1] else { return nil }
        func dyed(_ i: UIImage) -> UIImage { i.with(way == "template" ? .alwaysTemplate : way == "original" ? .alwaysOriginal : nil) }
        guard looks.contains(where: { $0 !== looks[0] }) else { return dyed(first) }
        let all = looks.map { dyed($0 ?? first) }
        for (k, i) in all.enumerated() { i.looks = all; i.with(traits: UITraitCollection { $0.userInterfaceStyle = k & 1 == 0 ? .light : .dark; $0[UITraitAccessibilityContrast.self] = k & 2 == 0 ? .normal : .high }) }
        return all[0]
    }
    /// Of what lies between the edges that stay, as much as the catalogue keeps: the rest isn't in the picture that the app gets.
    private static func cut(_ i: UIImage, _ x: (Int, Double?, Int), _ y: (Int, Double?, Int)) -> UIImage? {
        let c: CGImage
        switch i.own { case .pixels(let p): c = p; case .lines(let v): if v.pixels == nil { v.flatten() }; c = v.pixels!; default: return i }
        func parts(_ s: (Int, Double?, Int), _ long: Int) -> [Range<Int>] { let a = s.0 + max(1, Int(s.1 ?? 0)), b = long - s.2; return s.1 != nil && a < b ? [0..<a, b..<long] : [0..<long] }
        let xs = parts(x, c.width), ys = parts(y, c.height), w = xs.reduce(0) { $0 + $1.count }, h = ys.reduce(0) { $0 + $1.count }
        guard w < c.width || h < c.height else { return i }
        return UIImage(cgImage: CGImage(width: w, height: h) {
            let l = DisplayList()
            var t = 0
            for y in ys { var s = 0; for x in xs { l.image(c, from: CGRect(x: x.lowerBound, y: y.lowerBound, width: x.count, height: y.count), to: CGRect(x: s, y: t, width: x.count, height: y.count), by: .nearest); s += x.count }; t += y.count }
            return l
        }, scale: i.scale, orientation: .up)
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
            let c = places["colorset:" + name].flatMap { f in UIColor(Self.looks(Self.ours(Self.read(f)["colors"] as? [[String: Any]] ?? [])) { $0.first.flatMap(Self.colour) }, name, folder) }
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
            // The compiler of catalogues keeps those as numbers of 32 bits.
            return s.contains(".") ? CGFloat(Float(s) ?? 0) : CGFloat(Double(s) ?? 0) / (n == "alpha" && Double(s) ?? 0 <= 1 ? 1 : 255)
        }
        func of(_ space: CFString, _ names: String...) -> UIColor? { CGColorSpace(name: space).flatMap { CGColor(colorSpace: $0, components: (names + ["alpha"]).map(part)) }.map { UIColor(cgColor: $0) } }
        switch c["color-space"] as? String ?? "srgb" {
        case "gray-gamma-22": return of(CGColorSpace.genericGrayGamma2_2, "white")
        case "extended-gray": return of(CGColorSpace.extendedGray, "white")
        case "display-p3": return of(CGColorSpace.displayP3, "red", "green", "blue")
        case "extended-linear-srgb": return of(CGColorSpace.extendedLinearSRGB, "red", "green", "blue")
        case "extended-srgb": return of(CGColorSpace.extendedSRGB, "red", "green", "blue")
        default: return of(CGColorSpace.sRGB, "red", "green", "blue")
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

extension UIColor { public nonisolated convenience init(resource r: ColorResource) { self.init(Catalogue.of(r.bundle).colour(r.name) ?? .clear) } }
/// Who asks for a picture by its name gets the same object each time.
public protocol NamedPicture: AnyObject {}
extension UIImage: NamedPicture {}
extension NamedPicture where Self == UIImage {
    public nonisolated init?(named: String, in bundle: Bundle? = nil, compatibleWith t: UITraitCollection? = nil) { guard let i = Catalogue.of(bundle).picture(named, for: t) else { return nil }; self = i }
    public nonisolated init?(systemName n: String) { guard let i = Symbol.picture(n) else { return nil }; self = i }
    public nonisolated init(resource r: ImageResource) { self = Catalogue.of(r.bundle).picture(r.name) ?? UIImage() }
}
