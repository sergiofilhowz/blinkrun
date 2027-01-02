import CoreGraphics
@_spi(Modules) import Foundation

// The system's screen for a colour: a grid of them, all of them as a plane, or their parts; how much of it, and the ones put by.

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
    /// How the parts go along the plane, as Apple's shows them: soft at both ends. From one hue to the next, and from white to the colour and on to black
    private static let hues: [CGFloat] = [0, 0.004, 0.016, 0.035, 0.063, 0.102, 0.149, 0.196, 0.263, 0.333, 0.412, 0.486, 0.573, 0.659, 0.733, 0.808, 0.875, 0.929, 0.965, 0.992, 1]
    private static let lights: [CGFloat] = [1, 0.984, 0.961, 0.933, 0.902, 0.863, 0.816, 0.769, 0.714, 0.659, 0.6, 0.537, 0.471, 0.408, 0.337, 0.271, 0.204, 0.141, 0.078, 0.031, 0]
    private static func at(_ t: CGFloat, _ all: [CGFloat]) -> CGFloat { let p = max(0, min(1, t)) * 20, i = min(19, Int(p)); return all[i] + (all[i + 1] - all[i]) * (p - CGFloat(i)) }
    private static func find(_ v: CGFloat, _ all: [CGFloat]) -> CGFloat {
        let up = all[20] > all[0], i = (0..<20).first { up ? v <= all[$0 + 1] : v >= all[$0 + 1] } ?? 19
        return max(0, min(1, (CGFloat(i) + (v - all[i]) / (all[i + 1] - all[i])) / 20))
    }
    static func light(_ t: CGFloat) -> CGFloat { at(t, lights) }
    /// The plane: down it the hue goes round, and along it white becomes the colour, and that black.
    init(x: CGFloat, y: CGFloat) {
        let h = max(0, min(5.9999, y * 6)), t = h - h.rounded(.down), up = Self.at(t, Self.hues), down = Self.at(1 - t, Self.hues)
        let (r, g, b): (CGFloat, CGFloat, CGFloat) = switch Int(h) { case 0: (1, up, 0); case 1: (down, 1, 0); case 2: (0, 1, up); case 3: (0, down, 1); case 4: (up, 0, 1); default: (1, 0, down) }
        let k = Self.light(x < 0.5 ? x * 2 : x * 2 - 1)
        func at(_ v: CGFloat) -> CGFloat { x < 0.5 ? v + (1 - v) * k : v * k }
        self.init(at(r), at(g), at(b))
    }
    /// Where it is on the plane, or the nearest to it.
    var onPlane: CGPoint {
        let most = max(r, g, b), least = min(r, g, b), d = most - least, dark = 1 - most > least
        let x = dark ? 0.5 + Self.find(most, Self.lights) / 2 : Self.find(least, Self.lights) / 2
        guard d > 0 else { return CGPoint(x: x, y: 0) }
        func up(_ v: CGFloat) -> CGFloat { Self.find((v - least) / d, Self.hues) }
        let h: CGFloat = most == r ? g >= b ? up(g) : 6 - up(b) : most == g ? r >= b ? 2 - up(r) : 2 + up(b) : g >= r ? 4 - up(g) : 4 + up(r)
        return CGPoint(x: x, y: h / 6)
    }
    /// What it's called, and how light it is
    var said: String { "\(color.accessibilityName) \(Int(((0.2126 * r + 0.7152 * g + 0.0722 * b) * 100).rounded()))" }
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
    /// Whoever listens besides the delegate: the well that it came out of
    @_spi(Modules) public var chose: ((UIColor) -> Void)?
    public init() { super.init(nibName: nil, bundle: nil); modalPresentationStyle = .formSheet }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    private static let kinds = ["Grid", "Spectrum", "Sliders"].map { String(system: $0) }
    /// The one that was last looked at, and what was put by, are there again the next time.
    private static var last = 0, kept: [Mix] = [0x000000, 0x0161FD, 0x32C759, 0xFFCC02, 0xFF3A30].map { Mix($0) }
    private let head = UINavigationBar(), kind = UISegmentedControl(items: kinds), grid = ColorGrid(), plane = ColorPlane(), opacity = ColorTrack(part: 3), opacityField = UITextField(), opacityName = UILabel(), line = UIView(), sample = ColorSample(), add = ColorSpot(nil)
    private let parts = (0..<3).map { ColorTrack(part: $0) }, names = ["RED", "GREEN", "BLUE"].map { s in let l = UILabel(); l.text = s; return l }, fields = (0..<3).map { _ in UITextField() }, hexName = UILabel(), hexField = UITextField()
    private static let ground = UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 21 / 255, green: 25 / 255, blue: 19 / 255, alpha: 1) : UIColor(red: 243 / 255, green: 245 / 255, blue: 242 / 255, alpha: 1) }
    private var spots: [ColorSpot] = []
    private let scroll = UIScrollView()

    /// In glass it has no ground of its own.
    @_spi(Modules) open override func stands(onGlass: Bool, over ground: Bool) { view.backgroundColor = onGlass ? nil : Self.ground }
    open override func loadView() { let v = ColorBoard(); v.pieces = { [unowned self] in pieces(v) }; view = v }
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Self.ground
        bar()
        kind.selectedSegmentIndex = Self.last
        kind.addAction(UIAction { [unowned self] _ in Self.last = kind.selectedSegmentIndex; view.endEditing(true); view.setNeedsLayout() }, for: .valueChanged)
        for l in names + [opacityName] { l.font = .systemFont(ofSize: UIFont.preferredFont(forTextStyle: .footnote).pointSize, weight: .semibold); l.textColor = .secondaryLabel }
        (hexName.font, hexName.textColor, hexName.adjustsFontForContentSizeCategory, hexName.textAlignment) = (.preferredFont(forTextStyle: .body), .tintColor, true, .right)
        opacityName.text = "OPACITY"
        hexName.text = "sRGB Hex Color #"
        line.backgroundColor = .separator
        add.addAction(UIAction { [unowned self] _ in Self.kept.append(mix); stock(); view.setNeedsLayout() }, for: .touchUpInside)
        func takes(_ m: Mix, _ on: Bool) { var m = m; m.a = mix.a; take(m, on) }
        (grid.chose, plane.chose) = ({ takes($0, $1) }, { takes($0, $1) })
        opacity.chose = { [unowned self] v, on in var m = mix; m.a = v; take(m, on) }
        for (i, t) in parts.enumerated() { t.chose = { [unowned self] v, on in var m = mix; switch i { case 0: m.r = v; case 1: m.g = v; default: m.b = v }; take(m, on) } }
        for (i, f) in (fields + [opacityField, hexField]).enumerated() {
            (f.borderStyle, f.textAlignment, f.keyboardType, f.font) = (.none, .center, i == 4 ? .asciiCapable : .numberPad, .systemFont(ofSize: 17, weight: .medium))
            f.backgroundColor = ColorPlane.field
            (f.layer.cornerRadius, f.layer.cornerCurve) = (18, .continuous)
            f.addAction(UIAction { [unowned self] _ in wrote(i, f.text ?? "") }, for: .editingDidEnd)
            f.addAction(UIAction { _ in f.resignFirstResponder() }, for: .editingDidEndOnExit)
        }
        scroll.contentInsetAdjustmentBehavior = .never
        view.addSubview(scroll)
        view.addSubview(head)
        for all: [UIView] in [[kind, grid, plane, opacityName, opacity, opacityField, line, sample, add, hexName, hexField], parts, names, fields] { all.forEach(scroll.addSubview) }
        stock()
        fill()
    }
    private func bar() {
        let i = UINavigationItem(title: title ?? String(system: "Colors"))
        i.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in guard let self else { return }; dismiss(animated: true); leftByHand() })
        if supportsEyedropper { i.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "eyedropper.halffull"), primaryAction: UIAction { _ in unready("the eyedropper of the screen for a colour") as Void }); i.rightBarButtonItem?.accessibilityLabel = String(system: "Floating color picker") }
        head.setItems([i], animated: false)
    }
    override func leftByHand() { delegate?.colorPickerViewControllerDidFinish(self) }
    private func stock() {
        spots.forEach { $0.removeFromSuperview() }
        spots = Self.kept.map { m in let s = ColorSpot(m); s.addAction(UIAction { [unowned self] _ in take(m, false) }, for: .touchUpInside); scroll.addSubview(s); return s }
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
        scroll.frame = view.bounds
        head.frame = CGRect(x: 0, y: 16, width: view.bounds.width, height: 54)
        let high = lays(view.bounds.width, for: kind.selectedSegmentIndex, moves: true)
        scroll.contentSize = CGSize(width: view.bounds.width, height: high)
        scroll.contentInset.bottom = view.safeAreaInsets.bottom
    }
    /// What comes out of a well stands no higher than all of it is.
    @_spi(Modules) public func ofAWell() { sheetPresentationController?.detents = [.custom { [weak self] _ in self.map { c in c.loadViewIfNeeded(); return c.lays(c.stage?.bounds.width ?? UIScreen.main.bounds.width, for: 0, moves: false) } }] }
    private func lays(_ w: CGFloat, for now: Int, moves: Bool) -> CGFloat {
        let in_: CGFloat = 16, wide = w - 2 * in_, high = wide / 12 * 10, top: CGFloat = 117, large = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        func put(_ v: UIView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { if moves { v.frame = CGRect(x: x, y: y, width: w, height: h) } }
        put(kind, in_, 70, wide, 32)
        put(grid, in_, top, wide, high)
        put(plane, in_, top, wide, high)
        // Large letters have a line for themselves, and so has the number.
        func row(_ y: CGFloat, _ l: UILabel, _ t: ColorTrack, _ f: UITextField) -> CGFloat {
            let s = l.intrinsicContentSize, h = large ? s.height : 47 / 3
            put(l, in_, y, s.width, h)
            put(t, in_, y + (large ? h + 5 : 65 / 3), large ? wide : wide - 92, 34)
            put(f, large ? (w - 76) / 2 : w - in_ - 76, y + (large ? h + 47 : 62 / 3), 76, 36)
            return large ? h + 101 : 224 / 3
        }
        var y = top
        for i in 0..<3 { y += row(y, names[i], parts[i], fields[i]) }
        let n = hexName.intrinsicContentSize
        if large { y += 113 / 3; put(hexName, (w - n.width) / 2, y, n.width, n.height); y += n.height + 115 / 3; put(hexField, (w - 100) / 2, y, 100, 36); y += 36 + 56 / 3 }
        else { put(hexField, w - in_ - 100, top + 238, 100, 36); put(hexName, w - in_ - 116 - n.width, top + 246, n.width, n.height); y = 0 }
        if moves {
            (grid.isHidden, plane.isHidden) = (now != 0, now != 1)
            for all: [UIView] in [[hexName, hexField], parts, names, fields] { for v in all { v.isHidden = now != 2 } }
            [opacityName, opacity, opacityField].forEach { $0.isHidden = !supportsAlpha }
        }
        y = now == 2 ? max(y, top + high + 18) : top + high + 18
        if supportsAlpha { y += row(y, opacityName, opacity, opacityField) + (large ? 18 : 4) }
        put(line, in_, y, wide, 1 / 3)
        put(sample, in_, y + 67 / 3, 78, 78)
        for (i, s) in (spots + [add]).enumerated() { put(s, 113 + CGFloat(i % 6) * 48, y + 67 / 3 + CGFloat(i / 6) * 48, 30, 30); if moves { s.isHidden = i >= 12 } }
        return y + 67 / 3 + 78
    }
    /// What is in it, as a test finds it: what the other two would show is there too, and can't be used.
    private func pieces(_ v: UIView) -> [NSObject] {
        let now = kind.selectedSegmentIndex, shades = ["sliderRed", "sliderGreen", "sliderBlue"], words = ["Red", "Green", "Blue"]
        var all: [NSObject] = [kind]
        func row(_ l: UILabel, _ t: ColorTrack, _ f: UITextField, _ word: String, _ name: String, _ on: Bool) {
            all += [AskedPiece(l, .staticText, l.text, enabled: on), AskedPiece(t, .slider, word, value: "\(Int((t.value * 100).rounded()))%", name: name, enabled: on), on ? f : AskedPiece(f, .textField, word, value: f.text, name: name, enabled: false)]
            (f.accessibilityLabel, f.accessibilityIdentifier) = (word, name)
        }
        all += ColorGrid.all.enumerated().map { i, n in AskedPiece(grid, .other, Mix(n).said, grid.cell(i), enabled: now == 0) as NSObject }
        all.append(AskedPiece(plane, .other, "Color Spectrum", value: mix.said, enabled: now == 1))
        for i in 0..<3 { row(names[i], parts[i], fields[i], words[i], shades[i], now == 2) }
        all += [AskedPiece(hexName, .button, hexName.text, in: [AskedPiece(hexName, .staticText, hexName.text, enabled: now == 2)], enabled: now == 2), now == 2 ? hexField : AskedPiece(hexField, .textField, nil, value: hexField.text, enabled: false)]
        if supportsAlpha { row(opacityName, opacity, opacityField, "Opacity", "sliderAlpha", true) }
        all.append(AskedPiece(sample, .other, "Selected Color", value: mix.said))
        all.append(AskedPiece(v, .collectionView, "Favorites", CGRect(x: 110, y: sample.frame.minY, width: v.bounds.width - 126, height: 78), in: (spots + [add]).filter { !$0.isHidden }.map { AskedPiece($0, .cell, $0.mix?.said ?? "Add selected color to favorites", selected: $0.isSelected) }))
        return [head, AskedPiece(v, .other, nil, in: all, byPlace: true)]
    }
}
/// What the whole of it lies on.
final class ColorBoard: UIView {
    var pieces: (() -> [NSObject])?
    override var part: AskedPart? { layoutIfNeeded(); return AskedPart(.other, pieces?() ?? []) }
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
    func cell(_ i: Int) -> CGRect { let z = CGSize(width: bounds.width / 12, height: bounds.height / 10); return CGRect(x: CGFloat(i % 12) * z.width, y: CGFloat(i / 12) * z.height, width: z.width, height: z.height) }
    private func take(_ t: UITouch, _ on: Bool) {
        let p = t.location(in: self), x = max(0, min(11, Int(p.x / bounds.width * 12))), y = max(0, min(9, Int(p.y / bounds.height * 10))), m = Mix(Self.all[y * 12 + x])
        if m.number != mix.number || !on { chose?(m, on) }
    }
    override func beginTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func continueTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func endTracking(_ t: UITouch?, with e: UIEvent?) { if let t { take(t, false) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 18, smooth: true))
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
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Color spectrum"), mix.color.accessibilityName, .adjustable) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 18, smooth: true))
        list.fill(.rect(bounds), .linear((0...60).map { (Mix(x: 0.5, y: CGFloat($0) / 60).cg, CGFloat($0) / 60) }, CGPoint(x: 0, y: bounds.minY), CGPoint(x: 0, y: bounds.maxY)))
        let steps = (0...20).map { CGFloat($0) / 20 }, mid = CGPoint(x: bounds.midX, y: 0)
        list.fill(.rect(bounds), .linear(steps.map { (CGColor(gray: 1, alpha: Mix.light($0)), $0) }, CGPoint(x: bounds.minX, y: 0), mid, after: false))
        list.fill(.rect(bounds), .linear(steps.map { (CGColor(gray: 0, alpha: 1 - Mix.light($0)), $0) }, mid, CGPoint(x: bounds.maxX, y: 0), before: false))
        list.restore()
        let p = mix.onPlane
        // Of what isn't all there the ring's own ground shows, and not the plane.
        let ground = Self.field.resolvedColor(with: traitCollection).cgColor
        Self.knob(list, CGPoint(x: p.x * bounds.width, y: p.y * bounds.height), 14.5, ring: ground) { list.fill(.rect(bounds), .color(ground)); list.fill(.rect(bounds), .color(mix.cg)) }
    }
    /// A ring that what is under it is seen through
    static let field = UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 28 / 255, green: 28 / 255, blue: 30 / 255, alpha: 1) : .white }
    static func knob(_ list: DisplayList, _ c: CGPoint, _ r: CGFloat, ring: CGColor = CGColor(gray: 1, alpha: 1), _ under: () -> Void) {
        let round = CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
        list.shadow(.ellipse(round), CGSize(width: 0, height: 1), sigma: 4, CGColor(gray: 0, alpha: 0.15))
        list.save()
        list.clip(.ellipse(round.insetBy(dx: 1, dy: 1)))
        under()
        list.restore()
        list.stroke(.ellipse(round.insetBy(dx: 1.5, dy: 1.5)), .color(ring), ListLine(3))
    }
}

/// One part of a colour, or how much of it there is, along its own shades.
final class ColorTrack: UIControl {
    private let which: Int
    init(part: Int) { which = part; super.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    var chose: ((CGFloat, Bool) -> Void)?
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    var value: CGFloat { switch which { case 0: mix.r; case 1: mix.g; case 2: mix.b; default: mix.a } }
    private func at(_ v: CGFloat) -> CGColor { var m = mix.whole; switch which { case 0: m.r = v; case 1: m.g = v; case 2: m.b = v; default: m.a = v }; return m.cg }
    private func take(_ t: UITouch, _ on: Bool) { let r = bounds.height / 2; chose?(max(0, min(1, (t.location(in: self).x - r) / max(1, bounds.width - 2 * r))), on) }
    override func beginTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func continueTracking(_ t: UITouch, with e: UIEvent?) -> Bool { take(t, true); return true }
    override func endTracking(_ t: UITouch?, with e: UIEvent?) { if let t { take(t, false) } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: ["Red", "Green", "Blue", "Opacity"][which]), "\(Int((value * (which == 3 ? 100 : 255)).rounded()))" + (which == 3 ? "%" : ""), .adjustable) }
    override func accessibilityIncrement() { chose?(min(1, value + 0.1), false) }
    override func accessibilityDecrement() { chose?(max(0, value - 0.1), false) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let r = bounds.height / 2
        func track() {
            if which == 3 { Checks.fill(list, bounds, 12) }
            list.fill(.rect(bounds), .linear([(at(0), 0), (at(1), 1)], CGPoint(x: bounds.minX, y: 0), CGPoint(x: bounds.maxX, y: 0)))
        }
        list.save()
        list.clip(.rounded(bounds, r, smooth: true))
        track()
        list.restore()
        ColorPlane.knob(list, CGPoint(x: r + value * (bounds.width - 2 * r), y: bounds.midY), r, track)
    }
}
/// What is seen through a colour that isn't all there
enum Checks {
    @MainActor static func fill(_ list: DisplayList, _ r: CGRect, _ side: CGFloat) {
        let grey = CGColor(srgbRed: 215 / 255, green: 216 / 255, blue: 218 / 255, alpha: 1)
        for y in 0..<Int((r.height / side).rounded(.up)) { for x in 0..<Int((r.width / side).rounded(.up)) where (x + y) % 2 == 0 { list.fill(.rect(CGRect(x: r.minX + CGFloat(x) * side, y: r.minY + CGFloat(y) * side, width: side, height: side)), .color(grey)) } }
    }
}
/// The colour as it is now, and where there isn't all of it, what it is on black and on white.
final class ColorSample: UIView {
    var mix = Mix(1, 1, 1) { didSet { if mix != oldValue { setNeedsDisplay() } } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Selected Color"), mix.said, []) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        list.save()
        list.clip(.rounded(bounds, 18, smooth: true))
        if mix.a < 1 {
            let p = CGMutablePath()
            p.addLines(between: [CGPoint(x: 0, y: 0), CGPoint(x: bounds.maxX, y: 0), CGPoint(x: 0, y: bounds.maxY)])
            p.closeSubpath()
            list.fill(.rect(bounds), .color(CGColor(gray: 1, alpha: 1)))
            list.fill(.path(p), .color(CGColor(gray: 0, alpha: 1)))
        }
        list.fill(.rect(bounds), .color(mix.cg))
        list.restore()
    }
}
/// A colour that was put by, or what puts one there.
final class ColorSpot: UIControl {
    let mix: Mix?
    init(_ m: Mix?) { mix = m; super.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    override var isSelected: Bool { didSet { if isSelected != oldValue { setNeedsDisplay() } } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (mix?.said ?? "Add selected color to favorites", nil, isSelected ? [.button, .selected] : .button) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let mix else {
            list.fill(.ellipse(bounds), .color(CGColor(gray: 217 / 255, alpha: 1)))
            return Looks.symbol("plus", 17, .medium, at: CGPoint(x: bounds.midX, y: bounds.midY), CGColor(gray: 70 / 255, alpha: 1), into: list, scale: scale)
        }
        let r = isSelected ? bounds.insetBy(dx: 5, dy: 5) : bounds
        list.fill(.ellipse(r), .color(mix.cg))
        if isSelected { list.stroke(.ellipse(bounds.insetBy(dx: 1.5, dy: 1.5)), .color(mix.cg), ListLine(3)) }
    }
}
