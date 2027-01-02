import CoreGraphics
@_spi(Modules) import Foundation

// How an app dresses a bar: what lies under it, the line where it ends, its words and its buttons, in appearances and in the ways there were before them.

@MainActor @preconcurrency open class UIBarAppearance: NSObject, NSCopying {
    public required init(coder: NSCoder) { unready("how a bar looks out of an archive") }
    enum Ground { case usual, clear, solid }
    var ground = Ground.usual
    open var backgroundColor: UIColor?, backgroundEffect: UIBlurEffect?, backgroundImage: UIImage?, backgroundImageContentMode = UIView.ContentMode.scaleToFill
    /// The line where it ends. No colour is no line; a picture takes its place and may be higher.
    open var shadowColor: UIColor?, shadowImage: UIImage?
    /// What a bar that says nothing has: one at the bottom is a material with a line, one at the top neither.
    private static let material = UIBlurEffect(style: .systemChromeMaterial)
    private func usual() { if !(self is UINavigationBarAppearance) { (backgroundEffect, shadowColor) = (Self.material, Self.line) } }
    static let line = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.15) : UIColor(white: 0, alpha: 0.3) }
    public override init() { super.init(); usual() }
    public init(idiom i: UIUserInterfaceIdiom) { idiom = i; super.init(); usual() }
    public private(set) var idiom = UIDevice.current.userInterfaceIdiom
    open var overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified { didSet { if overrideUserInterfaceStyle != .unspecified { unready("a bar that is light or dark by its appearance") } } }
    public init(barAppearance o: UIBarAppearance) { super.init(); take(o) }
    public required init(like o: UIBarAppearance) { super.init(); take(o) }
    func take(_ o: UIBarAppearance) { idiom = o.idiom; (ground, backgroundColor, backgroundEffect, backgroundImage, backgroundImageContentMode, shadowColor, shadowImage) = (o.ground, o.backgroundColor, o.backgroundEffect, o.backgroundImage, o.backgroundImageContentMode, o.shadowColor, o.shadowImage) }
    public nonisolated func copy(with zone: NSZone? = nil) -> Any { MainActor.assumeIsolated { type(of: self).init(like: self) } }
    open func copy() -> Self { type(of: self).init(like: self) }
    /// Two that say the same are the same.
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UIBarAppearance, type(of: o) == type(of: self) else { return false }
        return o === self || ground == o.ground && backgroundColor == o.backgroundColor && shadowColor == o.shadowColor && backgroundEffect === o.backgroundEffect && backgroundImage === o.backgroundImage && shadowImage === o.shadowImage
    }
    private func fresh(_ g: Ground, _ c: UIColor?, _ l: UIColor?) { (ground, backgroundColor, shadowColor, backgroundEffect, backgroundImage, shadowImage) = (g, c, l, nil, nil, nil) }
    open func configureWithDefaultBackground() { fresh(.usual, nil, nil); usual() }
    open func configureWithTransparentBackground() { fresh(.clear, nil, nil) }
    open func configureWithOpaqueBackground() { fresh(.solid, .systemBackground, Self.line) }

    /// It has a ground of its own, and not the system's or none.
    var isDressed: Bool { ground == .solid || backgroundColor != nil || backgroundImage != nil }
    /// What lies under a bar at the top, over all of `r`, and the line beneath it. Those at the bottom have nothing of it: measured.
    func paint(into list: DisplayList, _ r: CGRect, _ t: UITraitCollection) {
        if ground == .solid || backgroundColor != nil { list.fill(.rect(r), .color(Looks.ink(backgroundColor ?? .systemBackground, t))) }
        if let i = backgroundImage, i.size.width > 0 {
            list.save()
            list.clip(.rect(r))
            let s = i.size, mid = CGRect(x: r.midX - s.width / 2, y: r.midY - s.height / 2, width: s.width, height: s.height)
            switch backgroundImageContentMode {
            case .scaleToFill, .redraw: i.write(into: list, in: r, tint: nil)
            case .scaleAspectFit, .scaleAspectFill:
                let k = backgroundImageContentMode == .scaleAspectFit ? min(r.width / s.width, r.height / s.height) : max(r.width / s.width, r.height / s.height)
                i.write(into: list, in: CGRect(x: r.midX - s.width * k / 2, y: r.midY - s.height * k / 2, width: s.width * k, height: s.height * k), tint: nil)
            default:
                let m = backgroundImageContentMode, left = [.left, .topLeft, .bottomLeft].contains(m), right = [.right, .topRight, .bottomRight].contains(m), top = [.top, .topLeft, .topRight].contains(m), bottom = [.bottom, .bottomLeft, .bottomRight].contains(m)
                i.write(into: list, in: CGRect(x: left ? r.minX : right ? r.maxX - s.width : mid.minX, y: top ? r.minY : bottom ? r.maxY - s.height : mid.minY, width: s.width, height: s.height), tint: nil)
            }
            list.restore()
        }
        if let i = shadowImage { if i.size.height > 0 { i.write(into: list, in: CGRect(x: r.minX, y: r.maxY, width: r.width, height: i.size.height), tint: shadowColor.flatMap { $0 === Self.line ? nil : Looks.ink($0, t) }) } }
        else if let c = shadowColor, ground != .clear { list.fill(.rect(CGRect(x: r.minX, y: r.maxY, width: r.width, height: 1 / 3)), .color(Looks.ink(c, t))) }
    }
}
@MainActor @preconcurrency open class UINavigationBarAppearance: UIBarAppearance {
    open var titleTextAttributes: [NSAttributedString.Key: Any] = [:], largeTitleTextAttributes: [NSAttributedString.Key: Any] = [:], subtitleTextAttributes: [NSAttributedString.Key: Any] = [:], largeSubtitleTextAttributes: [NSAttributedString.Key: Any] = [:]
    /// Of no effect on a title: measured.
    open var titlePositionAdjustment = UIOffset.zero
    open var buttonAppearance = UIBarButtonItemAppearance(), prominentButtonAppearance = UIBarButtonItemAppearance(style: .prominent), backButtonAppearance = UIBarButtonItemAppearance()
    open var doneButtonAppearance: UIBarButtonItemAppearance { get { prominentButtonAppearance } set { prominentButtonAppearance = newValue } }
    /// Nil is the system's own.
    private(set) var back: UIImage?, backMask: UIImage?
    open var backIndicatorImage: UIImage { back ?? UIImage(systemName: "chevron.backward")! }
    open var backIndicatorTransitionMaskImage: UIImage { backMask ?? UIImage(systemName: "chevron.backward")! }
    open func setBackIndicatorImage(_ i: UIImage?, transitionMaskImage m: UIImage?) { (back, backMask) = i == nil || m == nil ? (nil, nil) : (i, m) }
    override func take(_ o: UIBarAppearance) {
        super.take(o)
        guard let o = o as? UINavigationBarAppearance else { return }
        (titleTextAttributes, largeTitleTextAttributes, subtitleTextAttributes, largeSubtitleTextAttributes, titlePositionAdjustment, back, backMask) = (o.titleTextAttributes, o.largeTitleTextAttributes, o.subtitleTextAttributes, o.largeSubtitleTextAttributes, o.titlePositionAdjustment, o.back, o.backMask)
        (buttonAppearance, prominentButtonAppearance, backButtonAppearance) = (o.buttonAppearance.copied, o.prominentButtonAppearance.copied, o.backButtonAppearance.copied)
    }
    open override func isEqual(_ o: Any?) -> Bool {
        guard super.isEqual(o), let o = o as? UINavigationBarAppearance else { return false }
        return Stamps.same(o.titleTextAttributes, titleTextAttributes) && Stamps.same(o.largeTitleTextAttributes, largeTitleTextAttributes) && Stamps.same(o.subtitleTextAttributes, subtitleTextAttributes) && o.titlePositionAdjustment == titlePositionAdjustment && o.back === back
            && o.buttonAppearance == buttonAppearance && o.prominentButtonAppearance == prominentButtonAppearance && o.backButtonAppearance == backButtonAppearance
    }
}
@MainActor @preconcurrency open class UIToolbarAppearance: UIBarAppearance {
    open var buttonAppearance = UIBarButtonItemAppearance(), prominentButtonAppearance = UIBarButtonItemAppearance(style: .prominent)
    open var doneButtonAppearance: UIBarButtonItemAppearance { get { prominentButtonAppearance } set { prominentButtonAppearance = newValue } }
    override func take(_ o: UIBarAppearance) { super.take(o); if let o = o as? UIToolbarAppearance { (buttonAppearance, prominentButtonAppearance) = (o.buttonAppearance.copied, o.prominentButtonAppearance.copied) } }
    open override func isEqual(_ o: Any?) -> Bool { super.isEqual(o) && (o as? UIToolbarAppearance).map { $0.buttonAppearance == buttonAppearance && $0.prominentButtonAppearance == prominentButtonAppearance } == true }
}
// Their copies are of their own kind without a word.
extension UIBarButtonItemAppearance { @_nonoverride public func copy() -> Self { copy(with: nil) as! Self } }
extension UITabBarItemAppearance { @_nonoverride public func copy() -> Self { copy(with: nil) as! Self } }
extension UIBarButtonItemAppearance { var copied: UIBarButtonItemAppearance { copy(with: nil) as! UIBarButtonItemAppearance } }

// MARK: The ways there were before

/// What an app said of a bar without an appearance
struct OldLook {
    var grounds: [Int: UIImage] = [:], line: UIImage?, back: UIImage?, mask: UIImage?, lifts: [Int: CGFloat] = [:], style = UIBarStyle.default
    /// Whether nothing is seen through the picture under it
    var covers = false
    var isEmpty: Bool { grounds.isEmpty && line == nil && back == nil }
    /// The appearance that says the same. A picture is laid side by side from the corner, and so is the line; an empty one leaves a bar without a ground, or without a line.
    @MainActor func dress(_ a: UINavigationBarAppearance, tint: UIColor?, solid: Bool, compact: Bool) -> UINavigationBarAppearance {
        let a = a.copy()
        func side(_ i: UIImage) -> UIImage { i.size.width > 0 && i.edges == nil ? i.resizableImage(withCapInsets: .zero) : i }
        if solid { a.ground = .solid }
        if let tint { a.backgroundColor = tint }
        if let g = (compact ? grounds[UIBarMetrics.compact.rawValue] : nil) ?? grounds[UIBarMetrics.default.rawValue] { if g.size.width > 0 { a.backgroundImage = side(g) } else { (a.ground, a.backgroundColor) = (.clear, nil) } }
        if let line { a.shadowImage = side(line) }
        return sign(a)
    }
    /// With the picture that leads back alone
    @MainActor func sign(_ a: UINavigationBarAppearance) -> UINavigationBarAppearance {
        if back != nil { a.setBackIndicatorImage(back, transitionMaskImage: mask ?? back) }
        return a
    }
}
extension UINavigationBar {
    open var barStyle: UIBarStyle { get { old.style } set { old.style = newValue; overrideUserInterfaceStyle = newValue == .black ? .dark : .unspecified; changed() } }
    open var shadowImage: UIImage? { get { old.line } set { old.line = newValue; changed() } }
    open var backIndicatorImage: UIImage? { get { old.back } set { old.back = newValue; changed() } }
    open var backIndicatorTransitionMaskImage: UIImage? { get { old.mask } set { old.mask = newValue; changed() } }
    open func setBackgroundImage(_ i: UIImage?, for m: UIBarMetrics) { old.grounds[m.rawValue] = i; if m == .default { old.covers = i?.coversAll == true; superview?.setNeedsLayout() }; changed() }
    open func setBackgroundImage(_ i: UIImage?, for p: UIBarPosition, barMetrics m: UIBarMetrics) { setBackgroundImage(i, for: m) }
    open func backgroundImage(for m: UIBarMetrics) -> UIImage? { old.grounds[m.rawValue] }
    open func backgroundImage(for p: UIBarPosition, barMetrics m: UIBarMetrics) -> UIImage? { old.grounds[m.rawValue] }
    open func setTitleVerticalPositionAdjustment(_ y: CGFloat, for m: UIBarMetrics) { old.lifts[m.rawValue] = y; changed() }
    open func titleVerticalPositionAdjustment(for m: UIBarMetrics) -> CGFloat { old.lifts[m.rawValue] ?? 0 }
}
extension UINavigationBar: UIBarPositioning { public var barPosition: UIBarPosition { stack != nil ? .topAttached : (delegate as? any UIBarPositioningDelegate)?.position(for: self) ?? .any } }

/// Hears of what a bar that is by itself goes over to, and may say no to it. Of a stack's it is the stack.
@MainActor @preconcurrency public protocol UINavigationBarDelegate: UIBarPositioningDelegate {
    /// Where the bar's things stand in the window of a Mac
    func navigationBarNSToolbarSection(_ b: UINavigationBar) -> UINavigationBar.NSToolbarSection
    func navigationBar(_ b: UINavigationBar, shouldPush i: UINavigationItem) -> Bool
    func navigationBar(_ b: UINavigationBar, didPush i: UINavigationItem)
    func navigationBar(_ b: UINavigationBar, shouldPop i: UINavigationItem) -> Bool
    func navigationBar(_ b: UINavigationBar, didPop i: UINavigationItem)
}
extension UINavigationBarDelegate {
    public func navigationBarNSToolbarSection(_ b: UINavigationBar) -> UINavigationBar.NSToolbarSection { .none }
    public func navigationBar(_ b: UINavigationBar, shouldPush i: UINavigationItem) -> Bool { true }
    public func navigationBar(_ b: UINavigationBar, didPush i: UINavigationItem) {}
    public func navigationBar(_ b: UINavigationBar, shouldPop i: UINavigationItem) -> Bool { true }
    public func navigationBar(_ b: UINavigationBar, didPop i: UINavigationItem) {}
}

// MARK: The title's menu

/// The chevron beside a title that has a menu, over all of the title
final class TitleTap: UIControl {
    weak var bar: UINavigationBar?
    override init(frame: CGRect) { super.init(frame: frame); addAction(UIAction { [weak self] _ in self?.opens() }, for: .touchUpInside) }
    required init?(coder: NSCoder) { nil }
    /// Between both, and the chevron's round ground
    static let room: CGFloat = 26 / 3 + 52 / 3
    override var opensMenu: Bool { true }
    var words = ""
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (words + ", Actions Menu", nil, .button) }
    /// The words of it alone are found, by whole pixels.
    override var part: AskedPart? { AskedPart(.button, [], frame: { let r = convert(CGRect(x: 0, y: bounds.midY - 61 / 6, width: bounds.width - Self.room, height: 61 / 3), to: nil); func down(_ v: CGFloat) -> CGFloat { (v * 3 + 0.01).rounded(.down) / 3 }; func up(_ v: CGFloat) -> CGFloat { (v * 3 - 0.01).rounded(.up) / 3 }; return CGRect(x: down(r.minX), y: down(r.minY), width: up(r.maxX) - down(r.minX), height: up(r.maxY) - down(r.minY)) }()) }
    override func accessibilityActivate() -> Bool { opens(); return true }
    override var isHighlighted: Bool { didSet { if isHighlighted != oldValue { bar?.setNeedsDisplay(); setNeedsDisplay() } } }
    /// The system offers to give the screen another name, if an app hears of that.
    private func opens() {
        guard let bar, let i = bar.topItem else { return }
        let names: [UIMenuElement] = i.renameDelegate == nil ? [] : [UIAction(title: String(system: "Rename"), image: UIImage(systemName: "pencil")) { [weak bar] _ in bar?.renames() }]
        guard let own = i.titleMenuProvider.map({ $0(names) }) ?? UIMenu(children: names) else { return }
        let m = own.replacingChildren(own.children)
        m.head = i.documentProperties
        Menus.open(m, at: CGRect(x: 0, y: bounds.midY - 31 / 3, width: bounds.width, height: 62 / 3), of: self, by: i)
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection, r = CGRect(x: bounds.width - 17.333, y: bounds.midY - 17.333 / 2, width: 17.333, height: 17.333)
        list.fill(.ellipse(r), .color(Looks.ink(.secondarySystemFill, t)))
        Looks.symbol("chevron.down", 10, .bold, at: CGPoint(x: r.midX, y: r.midY), Looks.ink(.secondaryLabel, t), into: list, scale: scale)
    }
}
/// Where the new name of a screen is written, in the place of its title
final class TitleField: UITextField, UITextFieldDelegate {
    var wrote: ((String) -> Void)?
    init(_ s: String, _ f: UIFont) { super.init(frame: .zero); (text, font, textAlignment, returnKeyType, delegate, backgroundColor) = (s, f, .center, .done, self, .tertiarySystemFill); layer.cornerRadius = 17 }
    required init?(coder: NSCoder) { nil }
    func textFieldShouldReturn(_ t: UITextField) -> Bool { resignFirstResponder(); return true }
    func textFieldDidEndEditing(_ t: UITextField) { let f = wrote; wrote = nil; f?(t.text ?? "") }
}
extension UIImage {
    /// Whether nothing is seen through it anywhere
    var coversAll: Bool {
        guard let i = cgImage, i.width > 0, i.height > 0 else { return false }
        if [.none, .noneSkipFirst, .noneSkipLast].contains(i.alphaInfo) { return true }
        guard let c = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        guard let p = c.data?.assumingMemoryBound(to: UInt8.self) else { return false }
        return stride(from: 3, to: i.width * i.height * 4, by: 4).allSatisfy { p[$0] == 255 }
    }
}
