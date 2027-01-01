import CoreGraphics

// What fewer ask of colours, fonts, paths and the clipboard

// MARK: Colours

extension UIColor {
    @_foreign("UIColorProminence") public nonisolated enum Prominence: Int, Sendable { case primary, secondary, tertiary, quaternary }
    /// Paler by as much as the system's own labels are
    public nonisolated func withProminence(_ p: Prominence) -> UIColor {
        guard p != .primary else { return self }
        return UIColor { t in let c = self.resolvedColor(with: t), dark = t.userInterfaceStyle == .dark; return c.withAlphaComponent(c.cgColor.alpha * (p == .secondary ? 0.6 : p == .tertiary ? 0.3 : dark ? 0.16 : 0.18)) }
    }
    /// A picture that repeats from the top left corner on
    public nonisolated convenience init(patternImage i: UIImage) {
        let c = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
        if let p = i.cgImage { c.tile = (p, CGAffineTransform(scaleX: 1 / i.scale, y: 1 / i.scale)) }
        self.init(cgColor: c)
    }
    public nonisolated convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat, linearExposure: CGFloat) { self.init(red: red, green: green, blue: blue, alpha: alpha) }
    public nonisolated var linearExposure: CGFloat { 1 }
    public nonisolated var standardDynamicRange: UIColor { self }
    public nonisolated func applyingContentHeadroom(_ h: CGFloat) -> UIColor { self }
    public nonisolated static var groupTableViewBackground: UIColor { .systemGroupedBackground }
}

// MARK: Fonts

extension CTFont {
    @_foreign("UIFontWidth") public nonisolated struct Width: Hashable, Sendable, RawRepresentable {
        public let rawValue: CGFloat
        public init(rawValue: CGFloat) { self.rawValue = rawValue }
        public static let condensed = Self(rawValue: -0.2), compressed = Self(rawValue: -0.4), standard = Self(rawValue: 0), expanded = Self(rawValue: 0.2)
    }
    public nonisolated class func systemFont(ofSize s: CGFloat, weight w: Weight, width: Width) -> CTFont { if width != .standard { unready("letters wider or narrower than usual, UIFont.Width") as Void }; return .systemFont(ofSize: s, weight: w) }
    public nonisolated class var smallSystemFontSize: CGFloat { 12 }
    public nonisolated class var buttonFontSize: CGFloat { 18 }
}
extension CTFontDescriptor {
    public nonisolated class func preferredFontDescriptor(withTextStyle s: UIFont.TextStyle, compatibleWith t: UITraitCollection? = nil) -> CTFontDescriptor {
        let f = UIFont.preferredFont(forTextStyle: s, compatibleWith: t)
        return f.fontDescriptor.adding([kCTFontSizeAttribute: f.pointSize])
    }
    public nonisolated class func preferredFontDescriptor(withTextStyle s: UIFont.TextStyle) -> CTFontDescriptor { preferredFontDescriptor(withTextStyle: s, compatibleWith: nil) }
    public nonisolated var pointSize: CGFloat { size ?? 0 }
    public nonisolated var postscriptName: String { CTFont(self, size: size ?? 12).fontName }
    public nonisolated var fontAttributes: [AttributeName: Any] { Dictionary(uniqueKeysWithValues: attributes.map { (AttributeName(rawValue: $0 as String), $1) }) }
    public nonisolated func object(forKey k: AttributeName) -> Any? {
        if let v = attributes[k.rawValue as NSString] { return v }
        let f = CTFont(self, size: size ?? 12)
        return switch k { case .name: f.fontName; case .family: f.familyName; case .size: pointSize; default: nil }
    }
    public nonisolated func withSize(_ s: CGFloat) -> CTFontDescriptor { adding([kCTFontSizeAttribute: s]) }
    public nonisolated func withFamily(_ f: String) -> CTFontDescriptor { CTFontDescriptor(attributes.filter { $0.key != kCTFontNameAttribute }.merging([kCTFontFamilyNameAttribute: f]) { $1 }) }
    public nonisolated func withFace(_ f: String) -> CTFontDescriptor { CTFontDescriptor(attributes.filter { $0.key != kCTFontNameAttribute }.merging([AttributeName.face.rawValue as NSString: f]) { $1 }) }
    public nonisolated func matchingFontDescriptors(withMandatoryKeys k: Set<AttributeName>?) -> [CTFontDescriptor] { family.map { UIFont.fontNames(forFamilyName: $0).map { CTFontDescriptor([kCTFontNameAttribute: $0]) } } ?? [self] }
}

// MARK: Paths

extension UIBezierPath {
    /// The same path from its end to its beginning
    public func reversing() -> UIBezierPath {
        let out = UIBezierPath()
        var one: [(CGPoint, (CGPoint, CGPoint)?)] = [], closed = false
        // Each part by itself, and the parts in the order they have
        func put() {
            guard let last = one.last else { return }
            out.move(to: last.0)
            for i in stride(from: one.count - 1, to: 0, by: -1) { if let c = one[i].1 { out.addCurve(to: one[i - 1].0, controlPoint1: c.1, controlPoint2: c.0) } else { out.addLine(to: one[i - 1].0) } }
            if closed { out.close() }
            (one, closed) = ([], false)
        }
        cgPath.applyWithBlock { e in
            let e = e.pointee, p = e.points
            switch e.type {
            case .moveToPoint: put(); one = [(p[0], nil)]
            case .addLineToPoint: one.append((p[0], nil))
            case .addQuadCurveToPoint: let a = one.last?.0 ?? .zero, c = p[0], b = p[1]; one.append((b, (CGPoint(x: a.x + (c.x - a.x) * 2 / 3, y: a.y + (c.y - a.y) * 2 / 3), CGPoint(x: b.x + (c.x - b.x) * 2 / 3, y: b.y + (c.y - b.y) * 2 / 3))))
            case .addCurveToPoint: one.append((p[2], (p[0], p[1])))
            case .closeSubpath: closed = true
            }
        }
        put()
        (out.lineWidth, out.lineCapStyle, out.lineJoinStyle, out.miterLimit, out.usesEvenOddFillRule, out.flatness) = (lineWidth, lineCapStyle, lineJoinStyle, miterLimit, usesEvenOddFillRule, flatness)
        return out
    }
    private func mixed(_ m: CGBlendMode, _ a: CGFloat, _ body: () -> Void) { guard let ctx = UIGraphicsGetCurrentContext() else { return }; ctx.saveGState(); ctx.setBlendMode(m); ctx.setAlpha(a); body(); ctx.restoreGState() }
    public func fill(with m: CGBlendMode, alpha a: CGFloat) { mixed(m, a) { MainActor.assumeIsolated { fill() } } }
    public func stroke(with m: CGBlendMode, alpha a: CGFloat) { mixed(m, a) { MainActor.assumeIsolated { stroke() } } }
}
public nonisolated func UIRectFillUsingBlendMode(_ r: CGRect, _ m: CGBlendMode) { guard let c = UIGraphicsGetCurrentContext() else { return }; c.saveGState(); c.setBlendMode(m); c.fill(r); c.restoreGState() }
/// A frame of one point, all of it within the room
public nonisolated func UIRectFrame(_ r: CGRect) { UIRectFrameUsingBlendMode(r, .copy) }
public nonisolated func UIRectFrameUsingBlendMode(_ r: CGRect, _ m: CGBlendMode) {
    for e in [CGRect(x: r.minX, y: r.minY, width: r.width, height: 1), CGRect(x: r.minX, y: r.maxY - 1, width: r.width, height: 1), CGRect(x: r.minX, y: r.minY + 1, width: 1, height: r.height - 2), CGRect(x: r.maxX - 1, y: r.minY + 1, width: 1, height: r.height - 2)] { UIRectFillUsingBlendMode(e, m) }
}
public nonisolated func UIRectClip(_ r: CGRect) { UIGraphicsGetCurrentContext()?.clip(to: r) }

// MARK: Traits

extension UITraitCollection {
    public nonisolated var imageConfiguration: UIImage.Configuration { UIImage.Configuration(traitCollection: self) }
    public nonisolated var resolvesNaturalAlignmentWithBaseWritingDirection: Bool { false }
}

// MARK: The clipboard

extension UIPasteboard {
    public var colors: [UIColor]? { get { let c = items.compactMap { $0["com.apple.uikit.color"] as? UIColor }; return c.isEmpty ? nil : c } set { items = (newValue ?? []).map { ["com.apple.uikit.color": $0] } } }
    public var color: UIColor? { get { colors?.first } set { colors = newValue.map { [$0] } } }
    public var hasColors: Bool { colors != nil }
    public func setItemProviders(_ all: [NSItemProvider], localOnly: Bool, expirationDate: Date?) { itemProviders = all }
    public func setObjects(_ all: [Any]) { setObjects(all, localOnly: false, expirationDate: nil) }
    public func setObjects(_ all: [Any], localOnly: Bool, expirationDate: Date?) { itemProviders = all.map { NSItemProvider(object: $0) } }
    public func itemSet(withPasteboardTypes t: [String]) -> IndexSet? { let s = IndexSet(items.indices.filter { i in t.contains { items[i][$0] != nil } }); return s.isEmpty ? nil : s }
    public func contains(pasteboardTypes t: [String], inItemSet s: IndexSet?) -> Bool { (s ?? IndexSet(items.indices)).contains { i in items.indices.contains(i) && t.contains { items[i][$0] != nil } } }
    public static let typeListString: [String] = ["public.utf8-plain-text", "public.text"], typeListURL: [String] = ["public.url"], typeListImage: [String] = ["public.png", "public.jpeg", "com.compuserve.gif", "com.apple.uikit.image"], typeListColor: [String] = ["com.apple.uikit.color"]

    @_foreign("UIPasteboardDetectionPattern") public struct DetectionPattern: Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let probableWebURL = Self(rawValue: "com.apple.uikit.pasteboard-detection-pattern.probable-web-url"), probableWebSearch = Self(rawValue: "com.apple.uikit.pasteboard-detection-pattern.probable-web-search"), number = Self(rawValue: "com.apple.uikit.pasteboard-detection-pattern.number")
    }
    private func found(_ all: Set<DetectionPattern>) -> [DetectionPattern: Any] {
        guard let s = string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? url?.absoluteString, !s.isEmpty else { return [:] }
        var out: [DetectionPattern: Any] = [:]
        let web = !s.contains(" ") && (s.hasPrefix("http://") || s.hasPrefix("https://") || s.split(separator: ".").count > 1 && s.split(separator: ".").last!.allSatisfy(\.isLetter))
        if all.contains(.number), let n = Double(s) { out[.number] = NSNumber(value: n) }
        if all.contains(.probableWebURL), web { out[.probableWebURL] = s }
        if all.contains(.probableWebSearch), !web, Double(s) == nil { out[.probableWebSearch] = s }
        return out
    }
    public func detectPatterns(for p: Set<DetectionPattern>, completionHandler done: @escaping @Sendable (Result<Set<DetectionPattern>, any Error>) -> Void) { let f = Set(found(p).keys); DispatchQueue.global().async { done(.success(f)) } }
    public func detectValues(for p: Set<DetectionPattern>, completionHandler done: @escaping @Sendable (Result<[DetectionPattern: Any], any Error>) -> Void) { nonisolated(unsafe) let f = found(p); DispatchQueue.global().async { done(.success(f)) } }
}
