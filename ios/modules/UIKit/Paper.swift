import CoreGraphics

// Drawing away from the screen: into a picture, or onto the pages of a file.

open nonisolated class UIGraphicsRendererFormat: NSObject, NSCopying, @unchecked Sendable {
    public internal(set) var bounds = CGRect.zero
    public override init() { super.init() }
    open class func `default`() -> Self { self.init() }
    open class func preferred() -> Self { self.init() }
    open func copy(with: NSZone? = nil) -> Any { let f = type(of: self).init(); f.bounds = bounds; return f }
}
open nonisolated class UIGraphicsRendererContext: NSObject, @unchecked Sendable {
    public let cgContext: CGContext, format: UIGraphicsRendererFormat
    init(_ c: CGContext, _ f: UIGraphicsRendererFormat) { (cgContext, format) = (c, f) }
    private func with(_ m: CGBlendMode, _ body: () -> Void) { cgContext.saveGState(); cgContext.setBlendMode(m); body(); cgContext.restoreGState() }
    public func fill(_ r: CGRect) { cgContext.fill(r) }
    public func fill(_ r: CGRect, blendMode: CGBlendMode) { with(blendMode) { cgContext.fill(r) } }
    /// A line of one unit inside of the edge.
    public func stroke(_ r: CGRect) { cgContext.stroke(r.insetBy(dx: 0.5, dy: 0.5), width: 1) }
    public func stroke(_ r: CGRect, blendMode: CGBlendMode) { with(blendMode) { stroke(r) } }
    public func clip(to r: CGRect) { cgContext.clip(to: r) }
}
open nonisolated class UIGraphicsRenderer: NSObject, @unchecked Sendable {
    public let format: UIGraphicsRendererFormat
    let bounds: CGRect
    init(_ b: CGRect, _ f: UIGraphicsRendererFormat) { (bounds, format) = (b, f.copy() as! UIGraphicsRendererFormat); format.bounds = b }
    public var allowsImageOutput: Bool { self is UIGraphicsImageRenderer }
    public typealias DrawingActions = (UIGraphicsRendererContext) -> Void
    public convenience init(bounds: CGRect) { self.init(bounds, .default()) }
    public convenience init(bounds: CGRect, format: UIGraphicsRendererFormat) { self.init(bounds, format) }
    // For a class of an app's own, which says what it draws on
    open class func rendererContextClass() -> AnyClass { UIGraphicsRendererContext.self }
    open class func context(with format: UIGraphicsRendererFormat) -> CGContext? { nil }
    open class func prepare(_ context: CGContext, with rendererContext: UIGraphicsRendererContext) {}
    open func runDrawingActions(_ drawingActions: (UIGraphicsRendererContext) -> Void, completionActions: ((UIGraphicsRendererContext) -> Void)? = nil) throws {
        guard let c = type(of: self).context(with: format) else { throw CocoaError(.featureUnsupported) }
        let r = UIGraphicsRendererContext(c, format)
        type(of: self).prepare(c, with: r)
        UIGraphicsPushContext(c)
        drawingActions(r)
        completionActions?(r)
        UIGraphicsPopContext()
    }
}

public nonisolated final class UIGraphicsImageRendererFormat: UIGraphicsRendererFormat, @unchecked Sendable {
    @_foreign public enum Range: Int, Sendable { case unspecified = -1, automatic, extended, standard }
    public var scale = Phone.current.scale, opaque = false, preferredRange = Range.automatic
    public var prefersExtendedRange: Bool { get { preferredRange == .extended } set { preferredRange = newValue ? .extended : .standard } }
    public internal(set) var supportsHighDynamicRange = false
    public convenience init(for traits: UITraitCollection) { self.init(); if traits.displayScale > 0 { scale = traits.displayScale } }
    public override func copy(with z: NSZone? = nil) -> Any { let f = super.copy(with: z) as! UIGraphicsImageRendererFormat; (f.scale, f.opaque, f.preferredRange) = (scale, opaque, preferredRange); return f }
}
public nonisolated final class UIGraphicsImageRendererContext: UIGraphicsRendererContext, @unchecked Sendable {
    public var currentImage: UIImage { cgContext.makeImage().map { UIImage(cgImage: $0, scale: (format as! UIGraphicsImageRendererFormat).scale, orientation: .up) } ?? UIImage() }
}
public nonisolated final class UIGraphicsImageRenderer: UIGraphicsRenderer, @unchecked Sendable {
    public typealias DrawingActions = (UIGraphicsImageRendererContext) -> Void
    public convenience init(bounds: CGRect) { self.init(bounds: bounds, format: .default()) }
    public init(bounds: CGRect, format: UIGraphicsImageRendererFormat) { super.init(bounds, format) }
    public convenience init(size: CGSize) { self.init(size: size, format: .default()) }
    public convenience init(size: CGSize, format: UIGraphicsImageRendererFormat) { self.init(bounds: CGRect(origin: .zero, size: size), format: format) }
    private var own: UIGraphicsImageRendererFormat { format as! UIGraphicsImageRendererFormat }
    private func marks(_ body: (UIGraphicsImageRendererContext) -> Void) -> CGContext {
        let k = own.scale == 0 ? 3 : own.scale, ctx = CGContext(marksIn: CGSize(width: bounds.width * k, height: bounds.height * k), opaque: own.opaque, wide: own.preferredRange == .automatic || own.preferredRange == .unspecified ? nil : own.preferredRange == .extended)
        ctx.scaleBy(x: k, y: k)
        ctx.base = ctx.pen.transform
        ctx.translateBy(x: -bounds.minX, y: -bounds.minY)
        UIGraphicsPushContext(ctx)
        defer { UIGraphicsPopContext() }
        body(UIGraphicsImageRendererContext(ctx, own))
        return ctx
    }
    /// The picture keeps the marks, until somebody looks at it.
    public func image(actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage { UIImage(marks: marks(actions), scale: own.scale == 0 ? 3 : own.scale) }
    public func pngData(actions: (UIGraphicsImageRendererContext) -> Void) -> Data { image(actions: actions).pngData() ?? Data() }
    public func jpegData(withCompressionQuality q: CGFloat, actions: (UIGraphicsImageRendererContext) -> Void) -> Data { image(actions: actions).jpegData(compressionQuality: q) ?? Data() }
}

public nonisolated final class UIGraphicsPDFRendererFormat: UIGraphicsRendererFormat, @unchecked Sendable {
    public var documentInfo: [String: Any] = [:]
    public override func copy(with z: NSZone? = nil) -> Any { let f = super.copy(with: z) as! UIGraphicsPDFRendererFormat; f.documentInfo = documentInfo; return f }
}
/// The pages of a context of Core Graphics, each with its y going down.
private nonisolated final class Pages {
    let ctx: CGContext, usual: CGRect
    private(set) var now: CGRect
    init?(_ to: CGDataConsumer, _ b: CGRect, _ about: [String: Any]) {
        usual = b.isEmpty ? CGRect(x: 0, y: 0, width: 612, height: 792) : b
        now = usual
        var box = CGRect(origin: .zero, size: usual.size)
        guard let c = CGContext(consumer: to, mediaBox: &box, about as CFDictionary) else { return nil }
        ctx = c
    }
    func begin(_ b: CGRect?, _ about: [String: Any]) {
        now = b.flatMap { $0.isEmpty ? nil : $0 } ?? usual
        ctx.beginPDFPage(about.merging([kCGPDFContextMediaBox as String: CGRect(origin: .zero, size: now.size)]) { a, _ in a } as CFDictionary)
        ctx.translateBy(x: 0, y: now.height)
        ctx.scaleBy(x: 1, y: -1)
        // Shadows go down as everything does.
        ctx.base = ctx.pen.transform
        ctx.translateBy(x: -now.minX, y: -now.minY)
    }
}
public nonisolated final class UIGraphicsPDFRendererContext: UIGraphicsRendererContext, @unchecked Sendable {
    fileprivate let pages: Pages
    fileprivate init(_ p: Pages, _ f: UIGraphicsRendererFormat) { pages = p; super.init(p.ctx, f) }
    public var pdfContextBounds: CGRect { pages.now }
    public func beginPage() { pages.begin(nil, [:]) }
    public func beginPage(withBounds b: CGRect, pageInfo: [String: Any]) { pages.begin(b, pageInfo) }
    public func setURL(_ u: URL, for r: CGRect) { cgContext.setURL(u as CFURL, for: r) }
    public func addDestination(withName n: String, at p: CGPoint) { cgContext.addDestination(n as CFString, at: p) }
    public func setDestinationWithName(_ n: String, for r: CGRect) { cgContext.setDestination(n as CFString, for: r) }
}
public nonisolated final class UIGraphicsPDFRenderer: UIGraphicsRenderer, @unchecked Sendable {
    public typealias DrawingActions = (UIGraphicsPDFRendererContext) -> Void
    public convenience init(bounds: CGRect) { self.init(bounds: bounds, format: .default()) }
    public init(bounds: CGRect, format: UIGraphicsPDFRendererFormat) { super.init(bounds, format) }
    private func write(_ to: CGDataConsumer, _ actions: (UIGraphicsPDFRendererContext) -> Void) {
        guard let p = Pages(to, bounds, (format as! UIGraphicsPDFRendererFormat).documentInfo) else { return }
        UIGraphicsPushContext(p.ctx)
        actions(UIGraphicsPDFRendererContext(p, format))
        UIGraphicsPopContext()
        p.ctx.closePDF()
    }
    public func pdfData(actions: (UIGraphicsPDFRendererContext) -> Void) -> Data { let d = NSMutableData(); write(CGDataConsumer(data: d)!, actions); return d as Data }
    public func writePDF(to u: URL, withActions actions: (UIGraphicsPDFRendererContext) -> Void) throws { try pdfData(actions: actions).write(to: u) }
}

// MARK: The same by functions

nonisolated(unsafe) private var papers: [Pages] = []
private nonisolated func begin(_ c: CGDataConsumer?, _ b: CGRect, _ about: [AnyHashable: Any]?) -> Bool {
    guard let c, let p = Pages(c, b, Dictionary(uniqueKeysWithValues: (about ?? [:]).map { ("\($0.key)", $0.value) })) else { return false }
    papers.append(p)
    UIGraphicsPushContext(p.ctx)
    return true
}
public nonisolated func UIGraphicsBeginPDFContextToData(_ d: NSMutableData, _ bounds: CGRect, _ about: [AnyHashable: Any]?) { _ = begin(CGDataConsumer(data: d), bounds, about) }
@discardableResult public nonisolated func UIGraphicsBeginPDFContextToFile(_ path: String, _ bounds: CGRect, _ about: [AnyHashable: Any]?) -> Bool { begin(CGDataConsumer(url: URL(fileURLWithPath: path) as CFURL), bounds, about) }
public nonisolated func UIGraphicsBeginPDFPage() { papers.last?.begin(nil, [:]) }
public nonisolated func UIGraphicsBeginPDFPageWithInfo(_ bounds: CGRect, _ about: [AnyHashable: Any]?) { papers.last?.begin(bounds, Dictionary(uniqueKeysWithValues: (about ?? [:]).map { ("\($0.key)", $0.value) })) }
public nonisolated func UIGraphicsEndPDFContext() { if let p = papers.popLast() { UIGraphicsPopContext(); p.ctx.closePDF() } }
public nonisolated func UIGraphicsGetPDFContextBounds() -> CGRect { papers.last?.now ?? .zero }
public nonisolated func UIGraphicsSetPDFContextURLForRect(_ u: URL, _ r: CGRect) { if let c = papers.last?.ctx { c.setURL(u as CFURL, for: r) } }
public nonisolated func UIGraphicsAddPDFContextDestinationAtPoint(_ n: String, _ p: CGPoint) { if let c = papers.last?.ctx { c.addDestination(n as CFString, at: p) } }
public nonisolated func UIGraphicsSetPDFContextDestinationForRect(_ n: String, _ r: CGRect) { if let c = papers.last?.ctx { c.setDestination(n as CFString, for: r) } }
