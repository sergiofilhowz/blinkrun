@_spi(Modules) import QuartzCore
import CoreGraphics
@_spi(Modules) import Foundation

// The days of a month to pick one from, in its place or on a plate of glass over the rest, and the small plates that open it.

/// Whose the days are: a picker's, or a view's that shows a month.
@MainActor protocol Days: AnyObject {
    var own: Calendar { get }
    /// The first day that there is, and the last
    var from: Date? { get }
    var until: Date? { get }
    /// A day of the month that is seen at first
    var lookedAt: Date { get }
    /// By a template; what stands alone may begin with a capital where it has none in a sentence.
    func say(_ d: Date, _ template: String, alone: Bool) -> String
    func has(_ d: Date) -> Bool
    func isPicked(_ d: Date) -> Bool
    func picks(_ d: Date)
    /// What stands under a day, where anything does
    func mark(_ d: Date) -> UICalendarView.Decoration?
    var hasMarks: Bool { get }
    /// Whole weeks are picked, and so those of the month have all of their days.
    var showsWeeks: Bool { get }
    func turned(to month: Date)
    /// The letters that its days are in
    var design: UIFontDescriptor.SystemDesign { get }
}
extension Days {
    func font(_ size: CGFloat, _ w: UIFont.Weight) -> UIFont { let f = UIFont.systemFont(ofSize: size, weight: w); return design == .default ? f : f.fontDescriptor.withDesign(design).map { UIFont(descriptor: $0, size: size) } ?? f }
}
extension UIDatePicker: Days {
    var from: Date? { minimumDate }
    var until: Date? { maximumDate }
    var lookedAt: Date { date }
    func has(_ d: Date) -> Bool { isEnabled }
    func isPicked(_ d: Date) -> Bool { own.isDate(d, inSameDayAs: date) }
    func picks(_ d: Date) {
        let c = own, t = c.dateComponents([.hour, .minute, .second], from: date)
        var all = c.dateComponents([.year, .month, .day], from: d)
        (all.hour, all.minute, all.second) = (t.hour, t.minute, t.second)
        pick(c.date(from: all) ?? d)
    }
    func mark(_ d: Date) -> UICalendarView.Decoration? { nil }
    var hasMarks: Bool { false }
    var showsWeeks: Bool { false }
    func turned(to month: Date) {}
    var design: UIFontDescriptor.SystemDesign { .default }
}

/// Numbers in the digits of a language.
@MainActor enum Digits {
    /// The first digit of each, which the others follow
    private static var zeros: [String: UInt32] = [:]
    static func write(_ n: Int, pads: Bool = false, _ l: Locale?) -> String {
        let l = l ?? .current, zero = zeros[l.identifier] ?? { let f = NumberFormatter(); f.locale = l; return f.string(from: 0)?.unicodeScalars.first?.value ?? 48 }(), s = pads && n < 10 ? "0\(n)" : "\(n)"
        zeros[l.identifier] = zero
        return zero == 48 ? s : String(String.UnicodeScalarView(s.unicodeScalars.map { Unicode.Scalar($0.value - 48 + zero) ?? $0 }))
    }
}

/// A date or a time on its small plate, that opens what it is picked with.
final class DatePlate: UIControl {
    private unowned let picker: UIDatePicker
    let isDay: Bool
    init(_ p: UIDatePicker, day: Bool) { (picker, isDay) = (p, day); super.init(frame: .zero); isOpaque = false }
    required init?(coder: NSCoder) { unready() }
    /// That of the body, with digits as wide as each other in a time.
    private var font: UIFont { let f = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection); return isDay ? f : f.withEvenDigits }
    private var text: (NSAttributedString, TextLines) { let s = NSAttributedString(string: picker.words(day: isDay), attributes: [.font: font]); return (s, s.lines(font: font)) }
    var fit: CGFloat { (text.1.size.width * 3).rounded(.up) / 3 + 24 }
    /// The digits of some languages need more room.
    private var isTall: Bool { text.1.size.height > font.lineHeight + 0.25 }
    /// As high as its letters; beside a time never less than two lines of the usual size are apart.
    var high: CGFloat {
        func up(_ v: CGFloat) -> CGFloat { (v * 3 - 0.01).rounded(.up) / 3 }
        let usual = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
        return max(up(font.lineHeight), isDay ? 0 : up(usual.lineHeight + usual.leading)) + (isTall ? 16 : 14)
    }
    /// While what it opened is there, its words are in the tint.
    var isOpen = false { didSet { setNeedsDisplay() } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (picker.words(day: isDay), nil, picker.isEnabled ? .button : [.button, .notEnabled]) }
    override func tell(_ e: Event, _ event: UIEvent?) { super.tell(e, event); if e == .touchUpInside { picker.open(self) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let (s, l) = text, t = traitCollection
        list.fill(Looks.capsule(bounds), .color(Looks.ink(.tertiarySystemFill, t)))
        s.write(l, at: CGPoint(x: 12, y: bounds.midY - l.size.height / 2), font: font, color: Looks.ink(!picker.isEnabled ? .tertiaryLabel : isOpen ? tintColor : .label, t), into: list)
    }
}

/// Something to pick from on a plate of glass, over all else. A tap next to it sends it away.
final class PickerPlate: UIView {
    private let own: UIView, size: CGSize, inset: CGSize, from: CGRect, plate = UIView(), gone: () -> Void
    private var swing: Swing?, goes = false
    /// `inset`: how much smaller what is on it is than the plate, or larger.
    static func open(_ v: UIView, _ size: CGSize, inset: CGSize = .zero, from r: CGRect, in w: UIWindow, gone: @escaping () -> Void) {
        let p = PickerPlate(v, size, inset, r, w.bounds, gone)
        w.addSubview(p)
        p.layoutIfNeeded()
        guard UIView.areAnimationsEnabled else { return }
        let s = Swing.balloon
        p.swing = s
        s.move(p.plate.layer, "transform", p.small, CATransform3DIdentity)
        s.move(p.plate.layer, "opacity", 0, 1)
    }
    private init(_ v: UIView, _ size: CGSize, _ inset: CGSize, _ r: CGRect, _ all: CGRect, _ gone: @escaping () -> Void) {
        (own, self.size, self.inset, from, self.gone) = (v, size, inset, r, gone)
        super.init(frame: all)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(plate)
        plate.addSubview(v)
    }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() {
        super.layoutSubviews()
        let safe = window?.safeAreaInsets ?? .zero, x = max(22, min(bounds.width - 22 - size.width, from.midX - size.width / 2)), gap: CGFloat = 26 / 3, over = from.minY - gap - size.height
        // Over what opened it, if there is room.
        let y = over >= safe.top ? over : min(from.maxY + gap, bounds.height - safe.bottom - size.height)
        plate.frame = CGRect(x: ((x * 3).rounded()) / 3, y: (y * 3).rounded() / 3, width: size.width, height: size.height)
        own.frame = plate.bounds.insetBy(dx: inset.width, dy: inset.height)
    }
    /// It comes out of the middle of the edge that is next to what opened it.
    private var root: CGPoint { CGPoint(x: max(plate.frame.minX + 34, min(plate.frame.maxX - 34, from.midX)), y: plate.frame.midY > from.midY ? plate.frame.minY : plate.frame.maxY) }
    private var small: CATransform3D { let k = 0.001, x = root.x - plate.center.x, y = root.y - plate.center.y; return CATransform3DScale(CATransform3DMakeTranslation(x * (1 - k), y * (1 - k), 0), k, k, 1) }
    func close() {
        guard !goes else { return }
        goes = true
        isUserInteractionEnabled = false
        gone()
        guard window != nil, UIView.areAnimationsEnabled else { return removeFromSuperview() }
        let s = Swing.burst
        swing = s
        s.move(plate.layer, "transform", CATransform3DIdentity, small)
        s.move(plate.layer, "opacity", 1, 0)
        setNeedsDisplay()
        s.after { [self] in removeFromSuperview() }
    }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if let p = t.first?.location(in: self), !plate.frame.contains(p) { close() } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let p = swing?.part ?? 1, share = goes ? 1 - p : p, at = root
        guard share > 0 else { return }
        list.save()
        list.transform(CGAffineTransform(translationX: at.x * (1 - share), y: at.y * (1 - share)).scaledBy(x: share, y: share))
        if share < 1 { list.layer(opacity: share) }
        Looks.glass(into: list, .rounded(plate.frame, 34, smooth: true), dark: traitCollection.userInterfaceStyle == .dark)
        if share < 1 { list.restore() }
        list.restore()
    }
}

extension UICalendarView.Decoration {
    /// The picture of a mark, in the middle of the room that it has
    func sign(in v: UIView, under y: CGFloat, _ high: CGFloat, _ points: CGFloat) -> [NSObject]? {
        let name: String?, s: CGSize
        switch kind {
        case .dot: name = "circlebadge.fill"
        case .image(let i): name = i.symbolName
        default: return nil
        }
        if case .image(let i) = kind, isOfItsSize { s = i.size } else { s = name.flatMap { UIImage(systemName: $0, withConfiguration: UIImage.SymbolConfiguration(pointSize: points, weight: .regular, scale: size == .small ? .small : size == .large ? .large : .medium))?.size } ?? .zero }
        return [AskedPiece(v, .image, name.map(SymbolWords.low), name: name, CGRect(x: (v.bounds.width - s.width) / 2, y: ((y + (high - s.height) / 2) * 3 - 0.01).rounded(.up) / 3, width: s.width, height: s.height))]
    }
}
