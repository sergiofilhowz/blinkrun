import CoreGraphics
@_spi(Modules) import Foundation
import UniformTypeIdentifiers

// What is pasted is more than words: who says which types it takes gets them as providers, text by way of its delegate.

/// One thing on its way into text, until somebody has said what it becomes there
private final class Pasted: NSObject, UISearchTextFieldPasteItem {
    let itemProvider: NSItemProvider, localObject: Any? = nil, defaultAttributes: [NSAttributedString.Key: Any]
    private let plain: Bool, over: (NSAttributedString?) -> Void
    private var isOver = false
    init(_ p: NSItemProvider, _ a: [NSAttributedString.Key: Any], plain: Bool, _ over: @escaping (NSAttributedString?) -> Void) { (itemProvider, defaultAttributes, self.plain, self.over) = (p, a, plain, over) }
    private func end(_ s: NSAttributedString?) { guard !isOver else { return }; isOver = true; over(s) }
    func setResult(string s: String) { end(NSAttributedString(string: s, attributes: defaultAttributes)) }
    func setResult(attributedString s: NSAttributedString) { end(s) }
    func setResult(attachment a: NSTextAttachment) { end(NSAttributedString(attachment: a)) }
    func setSearchTokenResult(_ t: UISearchToken) { end(NSAttributedString(attachment: TokenMark(t))) }
    func setNoResult() { end(nil) }
    func setDefaultResult() {
        let picture = !plain && itemProvider.hasItemConformingToTypeIdentifier("public.image"), id = picture ? "public.image" : "public.text"
        guard picture || itemProvider.hasItemConformingToTypeIdentifier(id) else { return end(nil) }
        _ = itemProvider.loadDataRepresentation(forTypeIdentifier: id) { d, _ in
            DispatchQueue.main.async { [self] in
                guard let d else { return end(nil) }
                if !picture { return setResult(string: String(decoding: d, as: UTF8.self)) }
                let a = NSTextAttachment()
                a.image = UIImage(data: d)
                setResult(attachment: a)
            }
        }
    }
}
enum Pasting {
    /// Takes all of them, and hands over what came of those that became something.
    @MainActor static func take(_ all: [NSItemProvider], into t: UIView & UITextPasteConfigurationSupporting, _ a: [NSAttributedString.Key: Any], plain: Bool, _ put: @escaping ([NSAttributedString]) -> Void) {
        var left = all.count, got = [NSAttributedString?](repeating: nil, count: all.count)
        for (i, p) in all.enumerated() {
            let item = Pasted(p, a, plain: plain) { s in got[i] = s; left -= 1; if left == 0 { put(got.compactMap { $0 }) } }
            if let d = t.pasteDelegate { d.textPasteConfigurationSupporting(t, transform: item) } else { item.setDefaultResult() }
        }
    }
}
extension UITextView {
    open override func paste(itemProviders all: [NSItemProvider]) {
        guard isEditable else { return }
        Pasting.take(all, into: self, typingAttributes, plain: !allowsEditingTextAttributes) { [self] got in
            guard !got.isEmpty, let r = selectedTextRange else { return }
            let s = pasteDelegate?.textPasteConfigurationSupporting(self, combineItemAttributedStrings: got, for: r) ?? got.reduce(into: NSMutableAttributedString()) { $0.append($1) }
            if let to = pasteDelegate?.textPasteConfigurationSupporting?(self, performPasteOf: s, to: r) { selectedTextRange = textRange(from: to.end, to: to.end); return }
            guard s.string.contains("\u{FFFC}") else { return pastes(s.string) }
            let at = selectedRange
            let d = told
            guard d?.textView(self, shouldChangeTextInRanges: [NSValue(range: at)], replacementText: s.string) ?? true else { return }
            textStorage.replaceCharacters(in: at, with: s)
            selectedRange = NSRange(location: at.location + s.length, length: 0)
            d?.textViewDidChange(self)
            NotificationCenter.default.post(name: UITextView.textDidChangeNotification, object: self)
        }
    }
}
extension UITextField {
    open override func paste(itemProviders all: [NSItemProvider]) { Pasting.take(all, into: self, defaultTextAttributes, plain: true) { [self] got in
        let tokens = got.compactMap { $0.length == 1 ? ($0.attribute(.attachment, at: 0, effectiveRange: nil) as? TokenMark)?.token : nil }, words = got.map(\.string).joined().replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\u{FFFC}", with: "")
        (self as? UISearchTextField)?.takes(tokens)
        if !words.isEmpty { insertText(words) }
    } }
}

/// A button that pastes without the phone asking first. It is on while there is something that its target takes.
@MainActor @preconcurrency public final class UIPasteControl: UIControl {
    @_foreign public nonisolated enum DisplayMode: UInt, Sendable { case iconAndLabel, iconOnly, labelOnly, arrowAndLabel }
    public final class Configuration: NSObject, NSCopying, NSCoding {
        public init?(coder: NSCoder) { unready("a button that pastes out of an archive") }
        public func encode(with c: NSCoder) { unready("a button that pastes in an archive") }
        public var displayMode = DisplayMode.iconAndLabel, cornerStyle = UIButton.Configuration.CornerStyle.dynamic, cornerRadius: CGFloat = -1
        public var baseForegroundColor: UIColor?, baseBackgroundColor: UIColor?, imagePlacement = NSDirectionalRectEdge.leading
        public override init() { super.init() }
        public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(); (c.displayMode, c.cornerStyle, c.cornerRadius, c.baseForegroundColor, c.baseBackgroundColor, c.imagePlacement) = (displayMode, cornerStyle, cornerRadius, baseForegroundColor, baseBackgroundColor, imagePlacement); return c }
    }
    public let configuration: Configuration
    public weak var target: (any UIPasteConfigurationSupporting)? { didSet { looks() } }
    /// The system draws it, outside of the app: to a test it is one button, whatever is on it and whether it may be pressed.
    private let plate = UIView(), face = UIButton(configuration: .plain())
    private nonisolated(unsafe) var ears: (any NSObjectProtocol)?
    public init(configuration c: Configuration) { configuration = c; super.init(frame: .zero); starts() }
    public override init(frame: CGRect) { configuration = Configuration(); super.init(frame: frame); starts() }
    public required init?(coder: NSCoder) { configuration = Configuration(); super.init(coder: coder); starts() }
    public convenience init() { self.init(configuration: Configuration()) }
    private func starts() {
        addAction(UIAction { [unowned self] _ in if takes { (target as? UIResponder)?.paste(itemProviders: UIPasteboard.general.itemProviders) } }, for: .touchUpInside)
        plate.isUserInteractionEnabled = false
        plate.addSubview(face)
        addSubview(plate)
        ears = NotificationCenter.default.addObserver(forName: UIPasteboard.changedNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.looks() } }
        shapes()
    }
    deinit { if let ears { NotificationCenter.default.removeObserver(ears) } }
    private var takes: Bool { (target as? UIResponder)?.canPaste(UIPasteboard.general.itemProviders) ?? false }
    public override var isEnabled: Bool { didSet { looks() } }
    /// Pale all over while there is nothing for it
    private func looks() { let on = isEnabled && takes; plate.alpha = on ? 1 : 0.25; plate.backgroundColor = configuration.baseBackgroundColor ?? tintColor }
    public override func point(inside p: CGPoint, with e: UIEvent?) -> Bool { super.point(inside: p, with: e) && takes }
    private func shapes() {
        let t = traitCollection, size = t.preferredContentSizeCategory, side: CGFloat = size.isAccessibilityCategory ? 16 : 12
        var c = UIButton.Configuration.plain()
        if configuration.displayMode != .iconOnly { c.title = String(system: "Paste") }
        if configuration.displayMode != .labelOnly { c.image = UIImage(systemName: "doc.on.clipboard") }
        let f = UIFont.preferredFont(forTextStyle: .body, compatibleWith: t)
        (c.imagePadding, c.imagePlacement, c.baseForegroundColor) = (4, configuration.imagePlacement, configuration.baseForegroundColor ?? .white)
        c.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: f.pointSize, weight: .regular, scale: .small)
        c.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: side, bottom: 7, trailing: side)
        c.titleTextAttributesTransformer = .init { var a = $0; a.font = f; return a }
        face.configuration = c
        invalidateIntrinsicContentSize()
        looks()
    }
    public override func traitCollectionDidChange(_ was: UITraitCollection?) { super.traitCollectionDidChange(was); if was?.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory { shapes() } }
    public override func tintColorDidChange() { super.tintColorDidChange(); looks() }
    public override func layoutSubviews() {
        super.layoutSubviews()
        (plate.frame, face.frame) = (bounds, bounds)
        let h = bounds.height
        plate.layer.cornerRadius = switch configuration.cornerStyle {
        case .fixed: configuration.cornerRadius >= 0 ? configuration.cornerRadius : 0.175 * h
        case .small: h / 8
        case .large: h / 4
        case .capsule: min(h, bounds.width) / 2
        default: 0.175 * h
        }
    }
    /// The line of the words as high as in every language, in whole pixels
    public override var intrinsicContentSize: CGSize { let s = face.intrinsicContentSize, line = (UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection).pointSize).lineHeight * 3 - 0.01).rounded(.up) / 3 + 14; return CGSize(width: s.width, height: [.top, .bottom].contains(configuration.imagePlacement) ? s.height : line) }
    public override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
    @_spi(Modules) public override var part: AskedPart? { AskedPart(.button, []) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Paste"), nil, .button) }
}

// MARK: What goes by itself

extension UIImage: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["com.apple.uikit.image", "public.heic", "public.png", "public.jpeg"] }
    public func loadData(withTypeIdentifier t: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? {
        switch t {
        case "public.jpeg": done(jpegData(compressionQuality: 1), nil)
        case "public.heic": unready("a picture written as HEIC") as Void
        // As the phone writes it for itself: how many of its pixels make a point is known there.
        case "com.apple.uikit.image": done(pngData().map { Data("\(Double(scale))\n".utf8) + $0 }, nil)
        default: done(pngData(), nil)
        }
        return nil
    }
    public class var readableTypeIdentifiersForItemProvider: [String] {
        let raw = ["canon.tif", "adobe", "dxo", "canon.cr2", "canon.cr3", "leafamerica", "hasselblad.fff", "hasselblad.3fr", "nikon", "nikon.nrw", "nikon.nefx", "pentax", "samsung", "sony", "sony.sr2", "sony.arw", "sony.axr", "epson", "kodak", "phaseone"]
        let old = ["canon.crw", "fuji", "panasonic", "panasonic.rw2", "leica", "leica.rwl", "konicaminolta", "olympus.sr", "olympus.or"]
        func named(_ n: [String]) -> [String] { n.map { "com." + $0 + ($0.contains(".") ? "-raw-image" : ".raw-image") } }
        return ["com.apple.uikit.image", "public.heic", "public.png", "public.tiff", "public.jpeg", "com.compuserve.gif"] + named(raw) + ["public.jpeg-2000", "com.apple.atx", "org.khronos.astc", "org.khronos.ktx", "org.khronos.ktx2", "public.jpeg-xl", "org.nema.dicom", "public.avif", "public.avis", "public.heics", "public.heif"] + named(old)
            + ["com.microsoft.ico", "com.microsoft.bmp", "com.apple.icns", "com.adobe.photoshop-image", "com.microsoft.cur", "com.truevision.tga-image", "com.ilm.openexr-image", "org.webmproject.webp", "public.radiance", "public.pbm", "public.mpo-image", "public.pvr", "com.microsoft.dds"]
    }
    public class func object(withItemProviderData d: Data, typeIdentifier t: String) throws -> Self {
        if t == "com.apple.uikit.image", let end = d.firstIndex(of: 10), let scale = Double(String(decoding: d[..<end], as: UTF8.self)), let i = UIImage(data: Data(d[(end + 1)...]), scale: CGFloat(scale)) { return i as! Self }
        guard let i = UIImage(data: d) else { throw NSItemProvider._Nothing() }
        return i as! Self
    }
}
/// The four parts of a colour, as this phone writes them for itself
extension UIColor: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["com.apple.uikit.color"] }
    public class var readableTypeIdentifiersForItemProvider: [String] { writableTypeIdentifiersForItemProvider }
    public func loadData(withTypeIdentifier: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? {
        var c = [CGFloat](repeating: 0, count: 4)
        getRed(&c[0], green: &c[1], blue: &c[2], alpha: &c[3])
        done(Data(c.map { "\($0)" }.joined(separator: " ").utf8), nil)
        return nil
    }
    public class func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self {
        let c = String(decoding: d, as: UTF8.self).split(separator: " ").compactMap { Double($0).map { CGFloat($0) } }
        guard c.count == 4 else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unavailableCoercionError.rawValue) }
        return UIColor(red: c[0], green: c[1], blue: c[2], alpha: c[3]) as! Self
    }
}
/// Words with their looks, as this phone writes them for itself, and plain ones for the others
extension NSAttributedString: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["com.apple.uikit.attributedstring", "com.apple.rtfd", "com.apple.flat-rtfd", "public.utf8-plain-text"] }
    public class var readableTypeIdentifiersForItemProvider: [String] { ["com.apple.uikit.attributedstring", "com.apple.rtfd", "com.apple.flat-rtfd", "public.rtf", "com.apple.webarchive", "public.html", "public.utf8-plain-text", "public.plain-text"] }
    public func loadData(withTypeIdentifier t: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? {
        do {
            switch t {
            case "com.apple.uikit.attributedstring": done(try NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: false), nil)
            case "com.apple.rtfd", "com.apple.flat-rtfd": done(try data(from: NSRange(location: 0, length: length), documentAttributes: [.documentType: DocumentType.rtfd]), nil)
            default: done(Data(string.utf8), nil)
            }
        } catch { done(nil, error) }
        return nil
    }
    public class func object(withItemProviderData d: Data, typeIdentifier t: String) throws -> Self {
        let way: DocumentType? = switch t { case "com.apple.rtfd", "com.apple.flat-rtfd": .rtfd; case "public.rtf": .rtf; case "public.html": .html; default: nil }
        if t == "com.apple.uikit.attributedstring", let s = try NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self, from: d) { return self.init(attributedString: s) }
        if t == "com.apple.webarchive" { unready("a page kept as a web archive") as Void }
        return try way.map { self.init(attributedString: try NSAttributedString(data: d, options: [.documentType: $0], documentAttributes: nil)) } ?? self.init(string: String(decoding: d, as: UTF8.self))
    }
}
