import CoreGraphics
import Foundation

// The system's screen for a colour: a grid of them, all of them as a plane, or their parts; how much of it, and the ones put by.
// How it is laid out is not measured yet.

@MainActor @preconcurrency public protocol UIColorPickerViewControllerDelegate: NSObjectProtocol {
    func colorPickerViewController(_ v: UIColorPickerViewController, didSelect: UIColor, continuously: Bool)
    func colorPickerViewControllerDidSelectColor(_ v: UIColorPickerViewController)
    func colorPickerViewControllerDidFinish(_ v: UIColorPickerViewController)
}
extension UIColorPickerViewControllerDelegate {
    public func colorPickerViewController(_ v: UIColorPickerViewController, didSelect: UIColor, continuously: Bool) {}
    public func colorPickerViewControllerDidSelectColor(_ v: UIColorPickerViewController) {}
    public func colorPickerViewControllerDidFinish(_ v: UIColorPickerViewController) {}
}

/// A colour by its parts, as the system's screen turns them
struct Mix: Equatable {
    var r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1
    init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) { (self.r, self.g, self.b, self.a) = (r, g, b, a) }
    init(_ n: Int) { self.init(CGFloat(n >> 16) / 255, CGFloat(n >> 8 & 255) / 255, CGFloat(n & 255) / 255) }
    init(_ c: UIColor, _ t: UITraitCollection) {
        var p: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        c.resolvedColor(with: t).getRed(&p.0, green: &p.1, blue: &p.2, alpha: &p.3)
        func part(_ v: CGFloat) -> CGFloat { max(0, min(1, v)) }
        self.init(part(p.0), part(p.1), part(p.2), part(p.3))
    }
    /// The plane: along it the hue goes round, and down it white becomes the colour, and that black.
    init(x: CGFloat, y: CGFloat) {
        let h = x * 6, k = abs(h.truncatingRemainder(dividingBy: 2) - 1), up = 1 - k
        let (r, g, b): (CGFloat, CGFloat, CGFloat) = switch Int(h) { case 0, 6: (1, up, 0); case 1: (up, 1, 0); case 2: (0, 1, up); case 3: (0, up, 1); case 4: (up, 0, 1); default: (1, 0, up) }
        func at(_ v: CGFloat) -> CGFloat { y < 0.5 ? 1 + (v - 1) * y * 2 : v * (2 - 2 * y) }
        self.init(at(r), at(g), at(b))
    }
    /// Where it is on the plane, or the nearest to it.
    var onPlane: CGPoint {
        let most = max(r, g, b), least = min(r, g, b), d = most - least
        guard d > 0 else { return CGPoint(x: 0, y: 1 - most) }
        let h: CGFloat = most == r ? ((g - b) / d + 6).truncatingRemainder(dividingBy: 6) : most == g ? (b - r) / d + 2 : (r - g) / d + 4
        return CGPoint(x: h / 6, y: 1 - (most + least) / 2)
    }
    var color: UIColor { UIColor(red: r, green: g, blue: b, alpha: a) }
    var cg: CGColor { CGColor(red: r, green: g, blue: b, alpha: a) }
    var whole: Mix { Mix(r, g, b) }
    var number: Int { [r, g, b].reduce(0) { $0 << 8 | Int(($1 * 255).rounded()) } }
    var hex: String { String(format: "%06X", number) }
}

@MainActor @preconcurrency open class UIColorPickerViewController: UIViewController {
    open weak var delegate: (any UIColorPickerViewControllerDelegate)?
    private var mix = Mix(1, 1, 1)
    private var own: UIColor?
    open var selectedColor: UIColor { get { own ?? mix.color } set { own = newValue; mix = Mix(newValue, traitCollection); if isViewLoaded { fill() } } }
    open var supportsAlpha = true { didSet { if isViewLoaded { view.setNeedsLayout() } } }
    open var supportsEyedropper = true { didSet { if isViewLoaded { bar() } } }
    open var maximumLinearExposure: CGFloat = 1
    /// Over what is seen in a window.
    @_spi(Modules) public func opens(in w: UIWindow?) {
        var from = w?.rootViewController
        while let next = from?.presentedViewController { from = next }
        from?.present(self, animated: true)
    }
    /// Whoever listens besides the delegate: the well that it came out of
    @_spi(Modules) public var chose: ((UIColor) -> Void)?
    public init() { super.init(nibName: nil, bundle: nil); stands() }
    public required init?(coder: NSCoder) { super.init(coder: coder); stands() }
    /// A sheet as high as what is in it.
    private func stands() { sheetPresentationController?.detents = [.custom { [weak self] c in min(c.maximumDetentValue, self?.high ?? 0) }] }
    private var high: CGFloat { let w = view.window?.bounds.width ?? UIScreen.main.bounds.width; return 126 + ((w - 32) / 12 * 10).rounded() + (supportsAlpha ? 102 : 20) + 120 }

    private static let kinds = ["Grid", "Spectrum", "Sliders"]
    /// The one that was last looked at, and what was put by, are there again the next time.
    private static var last = 0, kept: [Mix] = [0x000000, 0x007AFF, 0x34C759, 0xFFCC00, 0xFF3B30].map { Mix($0) }
    private let head = UINavigationBar(), kind = UISegmentedControl(items: kinds), grid = ColorGrid(), plane = ColorPlane(), opacity = ColorTrack(part: 3), opacityField = UITextField(), opacityName = UILabel(), line = UIView(), sample = ColorSample(), add = UIButton(type: .system)
    private let parts = (0..<3).map { ColorTrack(part: $0) }, names = ["RED", "GREEN", "BLUE"].map { s in let l = UILabel(); l.text = s; return l }, fields = (0..<3).map { _ in UITextField() }, hexName = UILabel(), hexField = UITextField()
    private var spots: [ColorSpot] = []

    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground
        bar()
        kind.selectedSegmentIndex = Self.last
        kind.addAction(UIAction { [unowned self] _ in Self.last = kind.selectedSegmentIndex; view.endEditing(true); view.setNeedsLayout() }, for: .valueChanged)
        for l in names + [opacityName, hexName] { l.font = .systemFont(ofSize: 13, weight: .semibold); l.textColor = .secondaryLabel }
        opacityName.text = "OPACITY"
        hexName.text = "sRGB Hex Color #"
        line.backgroundColor = .separator
        add.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        add.accessibilityLabel = "Add current color"
        add.addAction(UIAction { [unowned self] _ in Self.kept.append(mix); stock(); view.setNeedsLayout() }, for: .touchUpInside)
        func takes(_ m: Mix, _ on: Bool) { var m = m; m.a = mix.a; take(m, on) }
        (grid.chose, plane.chose) = ({ takes($0, $1) }, { takes($0, $1) })
        opacity.chose = { [unowned self] v, on in var m = mix; m.a = v; take(m, on) }
        for (i, t) in parts.enumerated() { t.chose = { [unowned self] v, on in var m = mix; switch i { case 0: m.r = v; case 1: m.g = v; default: m.b = v }; take(m, on) } }
        for (i, f) in (fields + [opacityField, hexField]).enumerated() {
            (f.borderStyle, f.textAlignment, f.keyboardType, f.font) = (.none, .center, i == 4 ? .asciiCapable : .numberPad, .systemFont(ofSize: 17))
            f.backgroundColor = .tertiarySystemFill
            f.layer.cornerRadius = 8
            f.addAction(UIAction { [unowned self] _ in wrote(i, f.text ?? "") }, for: .editingDidEnd)
            f.addAction(UIAction { _ in f.resignFirstResponder() }, for: .editingDidEndOnExit)
        }
        for all: [UIView] in [[head, kind, grid, plane, opacityName, opacity, opacityField, line, sample, add, hexName, hexField], parts, names, fields] { all.forEach(view.addSubview) }
        stock()
        fill()
    }
    private func bar() {
        let i = UINavigationItem(title: title ?? "Colors")
        if supportsEyedropper { i.leftBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "eyedropper"), primaryAction: UIAction { _ in unready("the eyedropper of the screen for a colour") as Void }); i.leftBarButtonItem?.accessibilityLabel = "Eyedropper" }
        i.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in guard let self else { return }; dismiss(animated: true); leftByHand() })
        head.setItems([i], animated: false)
    }
    override func leftByHand() { delegate?.colorPickerViewControllerDidFinish(self) }
    private func stock() {
        spots.forEach { $0.removeFromSuperview() }
        spots = Self.kept.map { m in let s = ColorSpot(m); s.addAction(UIAction { [unowned self] _ in take(m, false) }, for: .touchUpInside); view.addSubview(s); return s }
    }
    private func wrote(_ i: Int, _ s: String) {
        var m = mix
        if i == 4 { guard s.count == 6, let n = Int(s, radix: 16) else { return fill() }; m = Mix(n); m.a = mix.a } else {
            guard let n = Double(s.filter(\.isNumber)) else { return fill() }
            let v = min(1, CGFloat(n) / (i == 3 ? 100 : 255))
            switch i { case 0: m.r = v; case 1: m.g = v; case 2: m.b = v; default: m.a = v }
        }
        take(m, false)
    }
    private func take(_ m: Mix, _ on: Bool) {
        (mix, own) = (m, nil)
        fill()
        let c = m.color
        delegate?.colorPickerViewController(self, didSelect: c, continuously: on)
        if !on { delegate?.colorPickerViewControllerDidSelectColor(self) }
        chose?(c)
    }
    private func fill() {
        (grid.mix, plane.mix, opacity.mix, sample.mix) = (mix, mix, mix, mix)
        for (i, v) in [mix.r, mix.g, mix.b].enumerated() { parts[i].mix = mix; fields[i].text = "\(Int((v * 255).rounded()))" }
        opacityField.text = "\(Int((mix.a * 100).rounded()))%"
        hexField.text = mix.hex
        spots.forEach { $0.isSelected = $0.mix == mix }
    }
    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width, in_: CGFloat = 16, wide = w - 2 * in_, high = (wide / 12 * 10).rounded()
        head.frame = CGRect(x: 0, y: 10, width: w, height: 54)
        kind.frame = CGRect(x: in_, y: 74, width: wide, height: 36)
        let top: CGFloat = 126, now = kind.selectedSegmentIndex
        grid.frame = CGRect(x: in_, y: top, width: wide, height: high)
        plane.frame = grid.frame
        (grid.isHidden, plane.isHidden) = (now != 0, now != 1)
        for i in 0..<3 {
            let y = top + CGFloat(i) * 82
            names[i].frame = CGRect(x: in_, y: y, width: wide, height: 18)
            parts[i].frame = CGRect(x: in_, y: y + 26, width: wide - 93, height: 36)
            fields[i].frame = CGRect(x: w - in_ - 77, y: y + 26, width: 77, height: 36)
        }
        hexName.frame = CGRect(x: w - in_ - 88 - 160, y: top + 254, width: 150, height: 36)
        hexName.textAlignment = .right
        hexField.frame = CGRect(x: w - in_ - 88, y: top + 254, width: 88, height: 36)
        let shown = now == 2
        for all: [UIView] in [[hexName, hexField], parts, names, fields] { for v in all { v.isHidden = !shown } }
        var y = top + high + 20
        [opacityName, opacity, opacityField].forEach { $0.isHidden = !supportsAlpha }
        if supportsAlpha {
            opacityName.frame = CGRect(x: in_, y: y, width: wide, height: 18)
            opacity.frame = CGRect(x: in_, y: y + 26, width: wide - 93, height: 36)
            opacityField.frame = CGRect(x: w - in_ - 77, y: y + 26, width: 77, height: 36)
            y += 82
        }
        line.frame = CGRect(x: in_, y: y, width: wide, height: 1)
        sample.frame = CGRect(x: in_, y: y + 21, width: 78, height: 78)
        let left = in_ + 78 + 20, many = 5, pitch = (w - in_ - left - 30) / CGFloat(many - 1)
        for (i, s) in (spots as [UIView] + [add]).enumerated() { s.frame = CGRect(x: left + CGFloat(i % many) * pitch, y: y + 21 + CGFloat(i / many) * 48, width: 30, height: 30); s.isHidden = i >= 2 * many }
    }
}

/// Twelve columns of ten: greys above, then each colour from its darkest to its palest.
final class ColorGrid: UIControl {
    static let all: [Int] = [
        0xFEFFFE, 0xEBEBEB, 0xD6D6D6, 0xC2C2C2, 0xADADAD, 0x999999, 0x858585, 0x707070, 0x5C5C5C, 0x474747, 0x333333, 0x000000,
        0x00374A, 0x011D57, 0x11053B, 0x2E063D, 0x3C071B, 0x5C0701, 0x5A1C00, 0x583300, 0x563D00, 0x666100, 0x4F5504, 0x263E0F,
        0x004D65, 0x012F7B, 0x1A0A52, 0x450D59, 0x551029, 0x831100, 0x7B2900, 0x7A4A00, 0x785800, 0x8D8602, 0x6F760A, 0x38571A,
        0x016E8F, 0x0042A9, 0x2C0977, 0x61187C, 0x791A3D, 0xB51A00, 0xAD3E00, 0xA96800, 0xA67B01, 0xC4BC00, 0x9BA50E, 0x4E7A27,
        0x008CB4, 0x0056D6, 0x371A94, 0x7A219E, 0x99244F, 0xE22400, 0xDA5100, 0xD38301, 0xD19D01, 0xF5EC00, 0xC3D117, 0x669D34,
        0x00A1D8, 0x0061FD, 0x4D22B2, 0x982ABC, 0xB92D5D, 0xFF4015, 0xFF6A00, 0xFFAB01, 0xFCC700, 0xFEFB41, 0xD9EC37, 0x76BB40,
        0x01C7FC, 0x3A87FD, 0x5E30EB, 0xBE38F3, 0xE63B7A, 0xFE6250, 0xFE8648, 0xFEB43F, 0xFECB3E, 0xFFF76B, 0xE4EF65, 0x96D35F,
        0x52D6FC, 0x74A7FF, 0x864FFD, 0xD357FE, 0xEE719E, 0xFF8C82, 0xFFA57D, 0xFFC777, 0xFFD977, 0xFFF994, 0xEAF28F, 0xB1DD8B,
        0x93E3FC, 0xA7C6FF, 0xB18CFE, 0xE292FE, 0xF4A4C0, 0xFFB5AF, 0xFFC5AB, 0xFFD9A8, 0xFDE4A8, 0xFFFBB9, 0xF1F7B7, 0xCDE8B5,
        0xCBF0FF, 0xD2E2FE, 0xD8C9FE, 0xEFCAFE, 0xF9D3E0, 0xFFDAD8, 0xFFE2D6, 0xFEECD4, 0xFEF1D5, 0xFDFBDD, 0xF6FADB, 0xDEEED4,
    ]
    var chose: ((Mix, Bool) -> Void)?
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    private func cell(_ i: Int) -> CGRect { let z = CGSize(width: bounds.width / 12, height: bounds.height / 10); return CGRect(x: CGFloat(i % 12) * z.width, y: CGFloat(i / 12) * z.height, width: z.width, height: z.height) }
    private func take(_ t: UITouch, _ on: Bool) {
        let p = t.location(in: self), x = max(0, min(11, Int(p.x / bounds.width * 12))), y = max(0, min(9, Int(p.y / bounds.height * 10))), m = Mix(Self.all[y * 12 + x])
        if m.number != mix.number || !on { chose?(m, on) }
    }
    override func beginTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func continueTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func endTracking(_ t: UITouch?, with e: UIEvent?) { if let t { take(t, false) } }
    override var part: AskedPart? { AskedPart(.other, Self.all.enumerated().map { i, n in AskedPiece(self, .other, Mix(n).color.accessibilityName, cell(i), selected: n == mix.number) }) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 8))
        for (i, n) in Self.all.enumerated() { let r = cell(i); list.fill(.rect(CGRect(x: (r.minX * scale).rounded() / scale, y: (r.minY * scale).rounded() / scale, width: r.width + 0.5, height: r.height + 0.5)), .color(Mix(n).cg)) }
        list.restore()
        if let i = Self.all.firstIndex(of: mix.number) { list.stroke(.rounded(cell(i).insetBy(dx: -0.5, dy: -0.5), 2), .color(CGColor(gray: i == 0 ? 0.6 : 1, alpha: 1)), ListLine(3)) }
    }
}

/// All the colours there are, to drag over.
final class ColorPlane: UIControl {
    var chose: ((Mix, Bool) -> Void)?
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    private func take(_ t: UITouch, _ on: Bool) { let p = t.location(in: self); chose?(Mix(x: max(0, min(1, p.x / bounds.width)), y: max(0, min(1, p.y / bounds.height))), on) }
    override func beginTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func continueTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func endTracking(_ t: UITouch?, with e: UIEvent?) { if let t { take(t, false) } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { ("Color spectrum", mix.color.accessibilityName, .adjustable) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 8))
        let top = CGPoint(x: 0, y: bounds.minY), mid = CGPoint(x: 0, y: bounds.midY), end = CGPoint(x: 0, y: bounds.maxY)
        list.fill(.rect(bounds), .linear((0...6).map { (Mix(x: CGFloat($0) / 6, y: 0.5).cg, CGFloat($0) / 6) }, CGPoint(x: bounds.minX, y: 0), CGPoint(x: bounds.maxX, y: 0)))
        list.fill(.rect(bounds), .linear([(CGColor(gray: 1, alpha: 1), 0), (CGColor(gray: 1, alpha: 0), 1)], top, mid, after: false))
        list.fill(.rect(bounds), .linear([(CGColor(gray: 0, alpha: 0), 0), (CGColor(gray: 0, alpha: 1), 1)], mid, end, before: false))
        list.restore()
        let p = mix.onPlane
        Self.knob(list, CGPoint(x: p.x * bounds.width, y: p.y * bounds.height), 17, mix.whole.cg)
    }
    static func knob(_ list: DisplayList, _ c: CGPoint, _ r: CGFloat, _ color: CGColor) {
        let round = CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
        list.shadow(.ellipse(round), CGSize(width: 0, height: 1), sigma: 3, CGColor(gray: 0, alpha: 0.25))
        list.fill(.ellipse(round), .color(CGColor(gray: 1, alpha: 1)))
        list.fill(.ellipse(round.insetBy(dx: 3, dy: 3)), .color(color))
    }
}

/// One part of a colour, or how much of it there is, along its own shades.
final class ColorTrack: UIControl {
    private let which: Int
    init(part: Int) { which = part; super.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    var chose: ((CGFloat, Bool) -> Void)?
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    private var value: CGFloat { switch which { case 0: mix.r; case 1: mix.g; case 2: mix.b; default: mix.a } }
    private func at(_ v: CGFloat) -> CGColor { var m = mix.whole; switch which { case 0: m.r = v; case 1: m.g = v; case 2: m.b = v; default: m.a = v }; return m.cg }
    private func take(_ t: UITouch, _ on: Bool) { let r = bounds.height / 2; chose?(max(0, min(1, (t.location(in: self).x - r) / max(1, bounds.width - 2 * r))), on) }
    override func beginTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func continueTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func endTracking(_ t: UITouch?, with e: UIEvent?) { if let t { take(t, false) } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (["Red", "Green", "Blue", "Opacity"][which], "\(Int((value * (which == 3 ? 100 : 255)).rounded()))" + (which == 3 ? "%" : ""), .adjustable) }
    override func accessibilityIncrement() { chose?(min(1, value + 0.1), false) }
    override func accessibilityDecrement() { chose?(max(0, value - 0.1), false) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let r = bounds.height / 2
        list.save()
        list.clip(Looks.capsule(bounds))
        if which == 3 { Checks.fill(list, bounds, bounds.height / 3) }
        list.fill(.rect(bounds), .linear([(at(0), 0), (at(1), 1)], CGPoint(x: r, y: 0), CGPoint(x: bounds.maxX - r, y: 0)))
        list.restore()
        ColorPlane.knob(list, CGPoint(x: r + value * (bounds.width - 2 * r), y: bounds.midY), r - 1, mix.whole.cg)
    }
}
/// What is seen through a colour that isn't all there
enum Checks {
    @MainActor static func fill(_ list: DisplayList, _ r: CGRect, _ side: CGFloat) {
        list.fill(.rect(r), .color(CGColor(gray: 1, alpha: 1)))
        for y in 0..<Int((r.height / side).rounded(.up)) { for x in 0..<Int((r.width / side).rounded(.up)) where (x + y) % 2 == 1 { list.fill(.rect(CGRect(x: r.minX + CGFloat(x) * side, y: r.minY + CGFloat(y) * side, width: side, height: side)), .color(CGColor(gray: 0.8, alpha: 1))) } }
    }
}
/// The colour as it is now: whole in one half, and as much of it as there is in the other.
final class ColorSample: UIView {
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { ("Selected color", mix.color.accessibilityName, []) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 10))
        if mix.a < 1 { Checks.fill(list, bounds, 13) }
        list.fill(.rect(bounds), .color(mix.cg))
        if mix.a < 1 { let p = CGMutablePath(); p.addLines(between: [CGPoint(x: 0, y: 0), CGPoint(x: bounds.maxX, y: 0), CGPoint(x: 0, y: bounds.maxY)]); p.closeSubpath(); list.fill(.path(p), .color(mix.whole.cg)) }
        list.restore()
    }
}
/// A colour that was put by.
final class ColorSpot: UIControl {
    let mix: Mix
    init(_ m: Mix) { mix = m; super.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    override var isSelected: Bool { didSet { if isSelected != oldValue { setNeedsDisplay() } } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (mix.color.accessibilityName, nil, isSelected ? [.button, .selected] : .button) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let r = isSelected ? bounds.insetBy(dx: 5, dy: 5) : bounds
        list.fill(.ellipse(r), .color(mix.cg))
        if isSelected { list.stroke(.ellipse(bounds.insetBy(dx: 1.5, dy: 1.5)), .color(mix.cg), ListLine(3)) }
    }
}
