import CoreGraphics

// Shapes that are laid out where they are needed: what a pointer makes of a button, and what an app makes of one.

@_foreign public nonisolated enum UICornerCurve: Int, Sendable { case automatic, circular, continuous }

public protocol UIShapeProvider: Equatable {
    typealias Context = UIShape.ResolutionContext
    typealias Resolved = UIShape.Resolved
    func resolve(in context: Context) -> Resolved
}
public nonisolated struct UIShape: UIShapeProvider, @unchecked Sendable {
    private indirect enum Kind {
        case round(CGRect?, CGFloat, UICornerCurve, UIRectCorner), capsule, circle, path(UIBezierPath), less(UIShape, UIEdgeInsets), own(any UIShapeProvider)
    }
    private let kind: Kind
    /// As it is written in print
    var words: String {
        switch kind {
        case .round(let r, let c, let curve, let which): "\(r.map { "fixedRect(\($0), " } ?? "rect(")cornerRadius: \(c), cornerCurve: \(curve), maskedCorners: \(which))"
        case .capsule: "capsule"
        case .circle: "circle"
        case .path(let p): "path(\(p))"
        case .less(let s, let i): "inset(\(s.words), insets: \(i))"
        case .own(let p): "custom(\(p))"
        }
    }
    private init(_ k: Kind) { kind = k }
    public init(_ provider: some UIShapeProvider) { kind = .own(provider) }
    public static var rect: UIShape { rect() }
    public static var capsule: UIShape { Self(.capsule) }
    public static var circle: UIShape { Self(.circle) }
    public static func rect(cornerRadius: CGFloat = 0, cornerCurve: UICornerCurve = .automatic, maskedCorners: UIRectCorner = .allCorners) -> UIShape { Self(.round(nil, cornerRadius, cornerCurve, maskedCorners)) }
    public static func fixedRect(_ rect: CGRect, cornerRadius: CGFloat = 0, cornerCurve: UICornerCurve = .automatic, maskedCorners: UIRectCorner = .allCorners) -> UIShape { Self(.round(rect, cornerRadius, cornerCurve, maskedCorners)) }
    public static func path(_ path: UIBezierPath) -> UIShape { Self(.path(path)) }
    public func inset(by insets: UIEdgeInsets) -> UIShape { Self(.less(self, insets)) }
    public func inset(by amount: CGFloat) -> UIShape { inset(by: UIEdgeInsets(top: amount, left: amount, bottom: amount, right: amount)) }

    public struct ResolutionContext {
        /// The room, and what shape it has
        public let contentShape: Resolved
        @_spi(Modules) public init(room r: CGRect) { contentShape = Resolved(shape: .rect, path: UIBezierPath(rect: r), boundingRect: r) }
    }
    public struct Resolved: Equatable {
        public let shape: UIShape, path: UIBezierPath, boundingRect: CGRect
        init(shape: UIShape, path: UIBezierPath, boundingRect: CGRect) { (self.shape, self.path, self.boundingRect) = (shape, path, boundingRect) }
        public func inset(by insets: UIEdgeInsets) -> Resolved {
            let r = boundingRect.inset(by: insets)
            guard r.width > 0, r.height > 0, boundingRect.width > 0, boundingRect.height > 0 else { return Resolved(shape: shape.inset(by: insets), path: UIBezierPath(), boundingRect: .zero) }
            // What is round all over is so again in the smaller room; a corner has its middle where it had it; and any other way is made smaller.
            switch shape.kind {
            case .capsule, .circle: return Resolved(shape: shape.inset(by: insets), path: shape.path(in: r), boundingRect: r)
            case .round(_, let c, let curve, let which): return Resolved(shape: shape.inset(by: insets), path: UIShape.round(r, max(0, c - min(insets.top, insets.left, insets.bottom, insets.right)), curve, which), boundingRect: r)
            default:
                let p = path.copy() as! UIBezierPath
                p.apply(CGAffineTransform(translationX: -boundingRect.minX, y: -boundingRect.minY).concatenating(CGAffineTransform(scaleX: r.width / boundingRect.width, y: r.height / boundingRect.height)).concatenating(CGAffineTransform(translationX: r.minX, y: r.minY)))
                return Resolved(shape: shape.inset(by: insets), path: p, boundingRect: r)
            }
        }
        public func inset(by amount: CGFloat) -> Resolved { inset(by: UIEdgeInsets(top: amount, left: amount, bottom: amount, right: amount)) }
    }
    private static func round(_ r: CGRect, _ c: CGFloat, _ curve: UICornerCurve, _ which: UIRectCorner) -> UIBezierPath {
        if c <= 0 { return UIBezierPath(rect: r) }
        if which != .allCorners { return UIBezierPath(roundedRect: r, byRoundingCorners: which, cornerRadii: CGSize(width: c, height: c)) }
        guard curve == .circular else { return UIBezierPath(roundedRect: r, cornerRadius: c) }
        let k = min(c, r.width / 2, r.height / 2), p = CGMutablePath()
        p.addRoundedRect(in: r, cornerWidth: k, cornerHeight: k)
        return UIBezierPath(cgPath: p)
    }
    fileprivate func path(in r: CGRect) -> UIBezierPath {
        switch kind {
        case .circle: let n = min(r.width, r.height); return UIBezierPath(ovalIn: CGRect(x: r.midX - n / 2, y: r.midY - n / 2, width: n, height: n))
        default: return UIBezierPath(roundedRect: r, cornerRadius: min(r.width, r.height) / 2)
        }
    }
    public func resolve(in context: ResolutionContext) -> Resolved {
        let r = context.contentShape.boundingRect
        switch kind {
        case .round(let own, let c, let curve, let which): return Resolved(shape: self, path: Self.round(own ?? r, c, curve, which), boundingRect: own ?? r)
        case .capsule: return Resolved(shape: self, path: path(in: r), boundingRect: r)
        case .circle: let p = path(in: r); return Resolved(shape: self, path: p, boundingRect: p.bounds)
        case .path(let p): return Resolved(shape: self, path: p, boundingRect: p.bounds)
        case .less(let s, let i): return s.resolve(in: context).inset(by: i)
        case .own(let o): return o.resolve(in: context)
        }
    }
    public static func == (a: UIShape, b: UIShape) -> Bool {
        func same<T: Equatable>(_ a: T, _ b: Any) -> Bool { (b as? T) == a }
        return switch (a.kind, b.kind) {
        case (.round(let r, let c, let k, let w), .round(let s, let d, let l, let v)): r == s && c == d && k == l && w == v
        case (.capsule, .capsule), (.circle, .circle): true
        case (.path(let p), .path(let q)): p.isEqual(q)
        case (.less(let s, let i), .less(let t, let j)): s == t && i == j
        case (.own(let p), .own(let q)): same(p, q)
        default: false
        }
    }
}
