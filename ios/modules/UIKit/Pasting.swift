import CoreGraphics
@_spi(Modules) import Foundation
import UniformTypeIdentifiers

// What is pasted is more than words: who says which types it takes gets them as providers, text by way of its delegate.

/// One thing on its way into text, until somebody has said what it becomes there
private final class Pasted: NSObject, UITextPasteItem {
    let itemProvider: NSItemProvider, localObject: Any? = nil, defaultAttributes: [NSAttributedString.Key: Any]
    private let plain: Bool, over: (NSAttributedString?) -> Void
    private var isOver = false
    init(_ p: NSItemProvider, _ a: [NSAttributedString.Key: Any], plain: Bool, _ over: @escaping (NSAttributedString?) -> Void) { (itemProvider, defaultAttributes, self.plain, self.over) = (p, a, plain, over) }
    private func end(_ s: NSAttributedString?) { guard !isOver else { return }; isOver = true; over(s) }
    func setResult(string s: String) { end(NSAttributedString(string: s, attributes: defaultAttributes)) }
    func setResult(attributedString s: NSAttributedString) { end(s) }
    func setResult(attachment a: NSTextAttachment) { end(NSAttributedString(attachment: a)) }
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
            guard s.string.contains("\u{FFFC}") else { return insertText(s.string) }
            let at = selectedRange
            let d = delegate as? any UITextViewDelegate
            guard d?.textView(self, shouldChangeTextIn: at, replacementText: s.string) ?? true else { return }
            textStorage.replaceCharacters(in: at, with: s)
            selectedRange = NSRange(location: at.location + s.length, length: 0)
            d?.textViewDidChange(self)
            NotificationCenter.default.post(name: UITextView.textDidChangeNotification, object: self)
        }
    }
}
extension UITextField {
    open override func paste(itemProviders all: [NSItemProvider]) { Pasting.take(all, into: self, defaultTextAttributes, plain: true) { [self] got in if !got.isEmpty { insertText(got.map(\.string).joined().replacingOccurrences(of: "\n", with: " ")) } } }
}

/// A button that pastes without the phone asking first. It is on while there is something that its target takes.
@MainActor @preconcurrency public final class UIPasteControl: UIControl {
    @_foreign public nonisolated enum DisplayMode: UInt, Sendable { case iconAndLabel, iconOnly, labelOnly, arrowAndLabel }
    public final class Configuration: NSObject, NSCopying {
        public var displayMode = DisplayMode.iconAndLabel, cornerStyle = UIButton.Configuration.CornerStyle.dynamic, cornerRadius: CGFloat = -1
        public var baseForegroundColor: UIColor?, baseBackgroundColor: UIColor?
        public override init() { super.init() }
        public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(); (c.displayMode, c.cornerStyle, c.cornerRadius, c.baseForegroundColor, c.baseBackgroundColor) = (displayMode, cornerStyle, cornerRadius, baseForegroundColor, baseBackgroundColor); return c }
    }
    public let configuration: Configuration
    public weak var target: (any UIPasteConfigurationSupporting)? { didSet { looks() } }
    private let button = UIButton()
    private nonisolated(unsafe) var ears: (any NSObjectProtocol)?
    public init(configuration c: Configuration) { configuration = c; super.init(frame: .zero); starts() }
    public override init(frame: CGRect) { configuration = Configuration(); super.init(frame: frame); starts() }
    public required init?(coder: NSCoder) { configuration = Configuration(); super.init(coder: coder); starts() }
    public convenience init() { self.init(configuration: Configuration()) }
    private func starts() {
        var c = UIButton.Configuration.filled()
        if configuration.displayMode != .iconOnly { c.title = String(system: "Paste") }
        if configuration.displayMode != .labelOnly { c.image = UIImage(systemName: "doc.on.clipboard") }
        (c.imagePadding, c.cornerStyle, c.baseForegroundColor, c.baseBackgroundColor) = (5 / 3, configuration.cornerStyle, configuration.baseForegroundColor, configuration.baseBackgroundColor)
        if configuration.cornerRadius >= 0 { c.background.cornerRadius = configuration.cornerRadius }
        // As high in each language, and as wide as SwiftUI's.
        c.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 8, bottom: 7, trailing: 8)
        c.titleTextAttributesTransformer = .init { var a = $0; a.font = UIFont.systemFont(ofSize: 17); return a }
        button.configuration = c
        button.addAction(UIAction { [unowned self] _ in (target as? UIResponder)?.paste(itemProviders: UIPasteboard.general.itemProviders) }, for: .touchUpInside)
        addSubview(button)
        ears = NotificationCenter.default.addObserver(forName: UIPasteboard.changedNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.looks() } }
        looks()
    }
    deinit { if let ears { NotificationCenter.default.removeObserver(ears) } }
    private func looks() { let on = (target as? UIResponder)?.canPaste(UIPasteboard.general.itemProviders) ?? false; super.isEnabled = on; button.isEnabled = on }
    public override func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
    public override var intrinsicContentSize: CGSize { CGSize(width: button.intrinsicContentSize.width, height: 103 / 3) }
    public override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
}

// MARK: What goes by itself

extension UIImage: NSItemProviderWriting, NSItemProviderReading {
    public class var writableTypeIdentifiersForItemProvider: [String] { ["public.png", "public.jpeg"] }
    public func loadData(withTypeIdentifier t: String, forItemProviderCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { done(t == "public.jpeg" ? jpegData(compressionQuality: 1) : pngData(), nil); return nil }
    public class var readableTypeIdentifiersForItemProvider: [String] { ["public.png", "public.jpeg", "com.compuserve.gif", "public.heic", "public.tiff", "com.microsoft.bmp", "public.image"] }
    public class func object(withItemProviderData d: Data, typeIdentifier: String) throws -> Self {
        guard let i = UIImage(data: d) else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unavailableCoercionError.rawValue) }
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
