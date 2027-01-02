// Angles, places, edges and colours.

public struct Angle: Hashable, Comparable, Sendable, Animatable, Codable {
    public var radians: Double
    public init() { radians = 0 }
    public init(radians: Double) { self.radians = radians }
    public init(degrees: Double) { radians = degrees * .pi / 180 }
    public var degrees: Double { get { radians * 180 / .pi } set { radians = newValue * .pi / 180 } }
    public static func radians(_ r: Double) -> Angle { Angle(radians: r) }
    public static func degrees(_ d: Double) -> Angle { Angle(degrees: d) }
    public static let zero = Angle()
    public static func < (a: Angle, b: Angle) -> Bool { a.radians < b.radians }
    public static func + (a: Angle, b: Angle) -> Angle { Angle(radians: a.radians + b.radians) }
    public static func - (a: Angle, b: Angle) -> Angle { Angle(radians: a.radians - b.radians) }
    public static prefix func - (a: Angle) -> Angle { Angle(radians: -a.radians) }
    public static func += (a: inout Angle, b: Angle) { a = a + b }
    public static func -= (a: inout Angle, b: Angle) { a = a - b }
    public static func * (a: Angle, k: Double) -> Angle { Angle(radians: a.radians * k) }
    public static func / (a: Angle, k: Double) -> Angle { Angle(radians: a.radians / k) }
    public var animatableData: Double { get { radians * 128 } set { radians = newValue / 128 } }
    public init(from d: any Decoder) throws { radians = try d.singleValueContainer().decode(Double.self) }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(radians) }
}
public struct UnitPoint: Hashable, Sendable, Animatable, Codable {
    public var x: CGFloat, y: CGFloat
    public init() { (x, y) = (0, 0) }
    public init(x: CGFloat, y: CGFloat) { (self.x, self.y) = (x, y) }
    public static let zero = Self(), center = Self(x: 0.5, y: 0.5), leading = Self(x: 0, y: 0.5), trailing = Self(x: 1, y: 0.5), top = Self(x: 0.5, y: 0), bottom = Self(x: 0.5, y: 1), topLeading = Self(x: 0, y: 0), topTrailing = Self(x: 1, y: 0), bottomLeading = Self(x: 0, y: 1), bottomTrailing = Self(x: 1, y: 1)
    public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(x * 128, y * 128) } set { (x, y) = (newValue.first / 128, newValue.second / 128) } }
    public init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); x = try c.decode(CGFloat.self); y = try c.decode(CGFloat.self) }
    public func encode(to e: any Encoder) throws { var c = e.unkeyedContainer(); try c.encode(x); try c.encode(y) }
}
public enum Axis: Int8, CaseIterable, Sendable, CustomStringConvertible { case horizontal, vertical; public var description: String { self == .horizontal ? "horizontal" : "vertical" }; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let horizontal = Self(rawValue: 1), vertical = Self(rawValue: 2) } }
public enum Edge: Int8, CaseIterable, Sendable {
    case top, leading, bottom, trailing
    public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public init(_ e: Edge) { rawValue = 1 << e.rawValue }; public static let top = Self(.top), leading = Self(.leading), bottom = Self(.bottom), trailing = Self(.trailing), all: Self = [.top, .leading, .bottom, .trailing], horizontal: Self = [.leading, .trailing], vertical: Self = [.top, .bottom] }
}
public enum HorizontalEdge: Int8, CaseIterable, Sendable, Codable { case leading, trailing; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let leading = Self(rawValue: 1), trailing = Self(rawValue: 2), all: Self = [.leading, .trailing] } }
public enum VerticalEdge: Int8, CaseIterable, Sendable, Codable { case top, bottom; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let top = Self(rawValue: 1), bottom = Self(rawValue: 2), all: Self = [.top, .bottom] } }
extension EdgeInsets: Animatable {
    public var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>>> {
        get { AnimatablePair(top, AnimatablePair(leading, AnimatablePair(bottom, trailing))) }
        set { (top, leading, bottom, trailing) = (newValue.first, newValue.second.first, newValue.second.second.first, newValue.second.second.second) }
    }
}
public struct EdgeInsets: Hashable, Sendable {
    /// As much at each edge as keeps clear of the corners at both of its ends too.
    public func inset(by c: RectangleCornerInsets) -> EdgeInsets { EdgeInsets(top: top + max(c.topLeading.height, c.topTrailing.height), leading: leading + max(c.topLeading.width, c.bottomLeading.width), bottom: bottom + max(c.bottomLeading.height, c.bottomTrailing.height), trailing: trailing + max(c.topTrailing.width, c.bottomTrailing.width)) }
    /// Only at some of them
    public func inset(by corners: RectangleCornerInsets, edges: Edge.Set) -> EdgeInsets {
        let all = inset(by: corners)
        return EdgeInsets(top: edges.contains(.top) ? all.top : top, leading: edges.contains(.leading) ? all.leading : leading, bottom: edges.contains(.bottom) ? all.bottom : bottom, trailing: edges.contains(.trailing) ? all.trailing : trailing)
    }
    public var top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat
    public init() { (top, leading, bottom, trailing) = (0, 0, 0, 0) }
    public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) { (self.top, self.leading, self.bottom, self.trailing) = (top, leading, bottom, trailing) }
    public init(_ i: NSDirectionalEdgeInsets) { self.init(top: i.top, leading: i.leading, bottom: i.bottom, trailing: i.trailing) }
}

// MARK: Lines that views meet on

public protocol AlignmentID { static func defaultValue(in context: ViewDimensions) -> CGFloat }
extension ViewDimensions: Equatable { public static func == (a: Self, b: Self) -> Bool { a.width == b.width && a.height == b.height } }
public struct ViewDimensions { public let width: CGFloat, height: CGFloat; let own: (any AlignmentID.Type) -> CGFloat?; public subscript(g: HorizontalAlignment) -> CGFloat { self[g.id] }; public subscript(g: VerticalAlignment) -> CGFloat { self[g.id] }; public subscript(explicit g: HorizontalAlignment) -> CGFloat? { own(g.id) }; public subscript(explicit g: VerticalAlignment) -> CGFloat? { own(g.id) } }
private enum Start: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { 0 } }
private enum MiddleX: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.width / 2 } }
private enum EndX: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.width } }
private enum MiddleY: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.height / 2 } }
private enum EndY: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.height } }
private enum FirstLine: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.height } }
/// The middle of the capital letters of the first line of words; of what has none its own.
enum FirstMiddle: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.height / 2 } }
private enum LastLine: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.height } }
/// Where the line between two rows begins and ends, for what is in a row to say.
enum LineStart: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { 0 } }
enum LineEnd: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d.width } }
public struct HorizontalAlignment: Equatable, @unchecked Sendable { let id: any AlignmentID.Type; public init(_ id: any AlignmentID.Type) { self.id = id }; public static func == (a: Self, b: Self) -> Bool { a.id == b.id }; public static let leading = Self(Start.self), center = Self(MiddleX.self), trailing = Self(EndX.self), listRowSeparatorLeading = Self(LineStart.self), listRowSeparatorTrailing = Self(LineEnd.self) }
public struct VerticalAlignment: Equatable, @unchecked Sendable { let id: any AlignmentID.Type; public init(_ id: any AlignmentID.Type) { self.id = id }; public static func == (a: Self, b: Self) -> Bool { a.id == b.id }; public static let top = Self(Start.self), center = Self(MiddleY.self), bottom = Self(EndY.self), firstTextBaseline = Self(FirstLine.self), lastTextBaseline = Self(LastLine.self) }
/// One line out of those that several views have: in the middle of them, but the first line of words is the highest and the last one the lowest.
extension HorizontalAlignment {
    /// The middle of several views isn't any of theirs.
    public func combineExplicit<S: Sequence>(_ all: S) -> CGFloat? where S.Element == CGFloat? { self == .center ? nil : combined(all) }
    func combined<S: Sequence>(_ all: S) -> CGFloat? where S.Element == CGFloat? { let all = all.compactMap { $0 }; return all.isEmpty ? nil : all.reduce(0, +) / CGFloat(all.count) }
}
extension VerticalAlignment {
    public func combineExplicit<S: Sequence>(_ all: S) -> CGFloat? where S.Element == CGFloat? { self == .center ? nil : combined(all) }
    func combined<S: Sequence>(_ all: S) -> CGFloat? where S.Element == CGFloat? {
        let all = all.compactMap { $0 }
        return self == .firstTextBaseline ? all.min() : self == .lastTextBaseline ? all.max() : all.isEmpty ? nil : all.reduce(0, +) / CGFloat(all.count)
    }
}
public struct Alignment: Equatable, Sendable {
    public var horizontal: HorizontalAlignment, vertical: VerticalAlignment
    public init(horizontal: HorizontalAlignment, vertical: VerticalAlignment) { (self.horizontal, self.vertical) = (horizontal, vertical) }
    public static let center = Self(horizontal: .center, vertical: .center), leading = Self(horizontal: .leading, vertical: .center), trailing = Self(horizontal: .trailing, vertical: .center), top = Self(horizontal: .center, vertical: .top), bottom = Self(horizontal: .center, vertical: .bottom), topLeading = Self(horizontal: .leading, vertical: .top), topTrailing = Self(horizontal: .trailing, vertical: .top), bottomLeading = Self(horizontal: .leading, vertical: .bottom), bottomTrailing = Self(horizontal: .trailing, vertical: .bottom)
    public static let centerFirstTextBaseline = Self(horizontal: .center, vertical: .firstTextBaseline), leadingFirstTextBaseline = Self(horizontal: .leading, vertical: .firstTextBaseline), trailingFirstTextBaseline = Self(horizontal: .trailing, vertical: .firstTextBaseline), centerLastTextBaseline = Self(horizontal: .center, vertical: .lastTextBaseline), leadingLastTextBaseline = Self(horizontal: .leading, vertical: .lastTextBaseline), trailingLastTextBaseline = Self(horizontal: .trailing, vertical: .lastTextBaseline)
}
public enum TextAlignment: Int, CaseIterable, Hashable, Sendable { case leading, center, trailing }

// MARK: What fills a shape

public protocol ShapeStyle: Sendable { associatedtype Resolved: ShapeStyle = Never; func resolve(in environment: EnvironmentValues) -> Resolved }
extension ShapeStyle where Resolved == Never { public func resolve(in environment: EnvironmentValues) -> Never { unready("the ink of \(Self.self)") } }
extension Never: ShapeStyle {}
public struct AnyShapeStyle: ShapeStyle { let own: any ShapeStyle; public init<S: ShapeStyle>(_ s: S) { own = s } }
/// An ink that is some change of another one.
public struct ChangedStyle<S: ShapeStyle>: ShapeStyle { let own: S, name: String, values: [any Sendable] }
extension ShapeStyle {
    public func opacity(_ o: Double) -> some ShapeStyle { ChangedStyle(own: self, name: "opacity", values: [o]) }
    public func blendMode(_ m: BlendMode) -> some ShapeStyle { ChangedStyle(own: self, name: "blendMode", values: [m]) }
    public func shadow(_ s: ShadowStyle) -> some ShapeStyle { ChangedStyle(own: self, name: "shadow", values: [s]) }
    public func `in`(_ rect: CGRect) -> some ShapeStyle { ChangedStyle(own: self, name: "in", values: [rect]) }
}
/// The ink that is there, changed.
extension ShapeStyle where Self == AnyShapeStyle {
    public static func opacity(_ o: Double) -> some ShapeStyle { ForegroundStyle().opacity(o) }
    public static func blendMode(_ m: BlendMode) -> some ShapeStyle { ForegroundStyle().blendMode(m) }
    public static func shadow(_ s: ShadowStyle) -> some ShapeStyle { ForegroundStyle().shadow(s) }
}
public struct ShadowStyle: Equatable, Sendable { let color: Color, radius: CGFloat, x: CGFloat, y: CGFloat, inner: Bool; public static func drop(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> Self { Self(color: color, radius: radius, x: x, y: y, inner: false) }; public static func inner(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.55), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> Self { Self(color: color, radius: radius, x: x, y: y, inner: true) } }
public struct HierarchicalShapeStyle: ShapeStyle { let level: Int; public static let primary = Self(level: 0), secondary = Self(level: 1), tertiary = Self(level: 2), quaternary = Self(level: 3), quinary = Self(level: 4) }
extension ShapeStyle where Self == HierarchicalShapeStyle { public static var primary: Self { .primary }; public static var secondary: Self { .secondary }; public static var tertiary: Self { .tertiary }; public static var quaternary: Self { .quaternary }; public static var quinary: Self { .quinary } }
public struct ForegroundStyle: ShapeStyle { public init() {} }
public struct BackgroundStyle: ShapeStyle { public init() {} }
public struct TintShapeStyle: ShapeStyle { public init() {} }
public struct SeparatorShapeStyle: ShapeStyle { public init() {} }
extension ShapeStyle {
    /// Some levels below this one: `.background.secondary`, `.tint.tertiary`. What lies on a background, a fill that shows less, a colour that is weaker.
    public var secondary: some ShapeStyle { Deeper.said(1, of: self) }
    public var tertiary: some ShapeStyle { Deeper.said(2, of: self) }
    public var quaternary: some ShapeStyle { Deeper.said(3, of: self) }
    public var quinary: some ShapeStyle { Deeper.said(4, of: self) }
}
extension ShapeStyle where Self == ForegroundStyle { public static var foreground: Self { Self() } }
extension ShapeStyle where Self == BackgroundStyle { public static var background: Self { Self() } }
extension ShapeStyle where Self == TintShapeStyle { public static var tint: Self { Self() } }
extension ShapeStyle where Self == SeparatorShapeStyle { public static var separator: Self { Self() } }
public struct FillShapeStyle: ShapeStyle { public init() {} }
public struct SelectionShapeStyle: ShapeStyle { public init() {} }
public struct PlaceholderTextShapeStyle: ShapeStyle { public init() {} }
public struct LinkShapeStyle: ShapeStyle { public init() {} }
public struct WindowBackgroundShapeStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == FillShapeStyle { public static var fill: Self { Self() } }
extension ShapeStyle where Self == SelectionShapeStyle { public static var selection: Self { Self() } }
extension ShapeStyle where Self == PlaceholderTextShapeStyle { public static var placeholder: Self { Self() } }
extension ShapeStyle where Self == LinkShapeStyle { public static var link: Self { Self() } }
extension ShapeStyle where Self == WindowBackgroundShapeStyle { public static var windowBackground: Self { Self() } }
public struct MaterialActiveAppearance: Equatable, Sendable { let kind: Int; public static let automatic = Self(kind: 0), active = Self(kind: 1), matchWindow = Self(kind: 3); @available(iOS, unavailable) public static let inactive = Self(kind: 2) }
public struct Material: ShapeStyle { let level: Int; /// An iPhone's are always in use
    public func materialActiveAppearance(_ a: MaterialActiveAppearance) -> Material { self }
    public static let ultraThin = Self(level: 0), thin = Self(level: 1), regular = Self(level: 2), thick = Self(level: 3), ultraThick = Self(level: 4), bar = Self(level: 5) }
extension ShapeStyle { public func materialActiveAppearance(_ a: MaterialActiveAppearance) -> some ShapeStyle { self } }
extension ShapeStyle where Self == Material { public static var ultraThinMaterial: Self { .ultraThin }; public static var thinMaterial: Self { .thin }; public static var regularMaterial: Self { .regular }; public static var thickMaterial: Self { .thick }; public static var ultraThickMaterial: Self { .ultraThick }; public static var bar: Self { .bar } }

// (Said apart, as Apple does: in an app of the main actor, what a type's own list has decides whether `extension Color` is on it.)
nonisolated extension Color: ShapeStyle {}
public nonisolated struct Color: Hashable, Basic, CustomStringConvertible, Sendable {
    public enum RGBColorSpace: Hashable, Sendable { case sRGB, sRGBLinear, displayP3 }
    /// The four numbers, each in the straight scale of light that SwiftUI gives and in sRGB.
    public struct Resolved: Hashable, ShapeStyle, Sendable, Codable, Animatable, CustomStringConvertible {
        public var linearRed: Float, linearGreen: Float, linearBlue: Float, opacity: Float
        private static func up(_ v: Float) -> Float { v == 1 ? 1 : abs(v) <= 0.0031308 ? v * 12.92 : (v < 0 ? -1 : 1) * (1.055 * pow(abs(v), 1 / 2.4) - 0.055) }
        private static func down(_ v: Float) -> Float { abs(v) <= 0.04045 ? v / 12.92 : (v < 0 ? -1 : 1) * pow((abs(v) + 0.055) / 1.055, 2.4) }
        public init(colorSpace: RGBColorSpace = .sRGB, red: Float, green: Float, blue: Float, opacity: Float = 1) {
            if colorSpace == .sRGBLinear { (linearRed, linearGreen, linearBlue) = (red, green, blue) } else { (linearRed, linearGreen, linearBlue) = (Self.down(red), Self.down(green), Self.down(blue)) }
            if colorSpace == .displayP3 {
                // From one triangle of colours to the other: what sRGB doesn't have lies under 0 or over 1.
                let (r, g, b) = (linearRed, linearGreen, linearBlue)
                (linearRed, linearGreen, linearBlue) = (1.2249401 * r - 0.2249404 * g, 1.0420571 * g - 0.0420569 * r, 1.0982735 * b - 0.0196376 * r - 0.0786361 * g)
            }
            self.opacity = opacity
        }
        public init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); let r = try c.decode(Float.self), g = try c.decode(Float.self), b = try c.decode(Float.self); self.init(red: r, green: g, blue: b, opacity: try c.decode(Float.self)) }
        public func encode(to e: any Encoder) throws { var c = e.unkeyedContainer(); for v in [red, green, blue, opacity] { try c.encode(v) } }
        public var red: Float { get { Self.up(linearRed) } set { linearRed = Self.down(newValue) } }
        public var green: Float { get { Self.up(linearGreen) } set { linearGreen = Self.down(newValue) } }
        public var blue: Float { get { Self.up(linearBlue) } set { linearBlue = Self.down(newValue) } }
        public var cgColor: CGColor { CGColor(srgbRed: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(opacity)) }
        public var description: String { "#" + [red, green, blue, opacity].map { String(format: "%02X", Int((max(0, $0) * 255).rounded())) }.joined() }
        public typealias Resolved = Never
        /// By how the eye takes it: the roots of what its three kinds of cells get, which is Oklab before its hues are told apart. As much
        /// of it as can be seen, and in 128ths, as Apple's has it.
        public var animatableData: AnimatablePair<Float, AnimatablePair<Float, AnimatablePair<Float, Float>>> {
            get { let c = lms, k = 128 * opacity; return AnimatablePair(c.0 * k, AnimatablePair(c.1 * k, AnimatablePair(c.2 * k, k))) }
            set { self = Self(way: newValue) }
        }
        init(way v: AnimatableData) { let o = v.second.second.second, k = o > 0 ? 1 / o : 0; self.init(lms: (v.first * k, v.second.first * k, v.second.second.first * k), max(0, min(1, o / 128))) }
        private static func power(_ x: Float, _ n: Float) -> Float { x < 0 ? -pow(-x, n) : pow(x, n) }
        var lms: (Float, Float, Float) { cells(3) }
        /// What the three kinds of cells get, and the root of it.
        private func cells(_ n: Float) -> (Float, Float, Float) {
            func root(_ x: Float) -> Float { Self.power(x, 1 / n) }
            return (root(0.4122214708 * linearRed + 0.5363325363 * linearGreen + 0.0514459929 * linearBlue), root(0.2119034982 * linearRed + 0.6806995451 * linearGreen + 0.1073969566 * linearBlue), root(0.0883024619 * linearRed + 0.2817188376 * linearGreen + 0.6299787005 * linearBlue))
        }
        init(lms v: (Float, Float, Float), _ o: Float) { self.init(cells: v, 3, o) }
        private init(cells v: (Float, Float, Float), _ n: Float, _ o: Float) {
            let l = Self.power(v.0, n), m = Self.power(v.1, n), s = Self.power(v.2, n)
            self.init(colorSpace: .sRGBLinear, red: 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, green: -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, blue: -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s, opacity: o)
        }
        /// Between two by how the eye takes them.
        static func between(_ a: Self, _ b: Self, _ t: Float) -> Self {
            mixed(a, b, t, 3)
        }
        /// Between two by their numbers
        static func plain(_ a: Self, _ b: Self, _ t: Float) -> Self {
            let (o, k) = part(a, b, t)
            return Self(red: a.red + (b.red - a.red) * k, green: a.green + (b.green - a.green) * k, blue: a.blue + (b.blue - a.blue) * k, opacity: o)
        }
        /// On the way between two stops of a gradient: half of it is where the eye has it, and the way there and on goes by roots of 2.2 of three
        /// cells that are a little other ones, measured on Apple's pictures: to half a level between the pure colours.
        static func shaded(_ a: Self, _ b: Self, _ t: Float) -> Self {
            let c = between(a, b, 0.5)
            return t < 0.5 ? straight(a, c, 2 * t) : straight(c, b, 2 * t - 1)
        }
        static func straight(_ from: Self, _ to: Self, _ t: Float) -> Self {
            func cells(_ c: Self) -> (Float, Float, Float) {
                func root(_ x: Float) -> Float { power(x, 1 / 2.2) }
                return (root(0.42312 * c.linearRed + 0.55902 * c.linearGreen + 0.01786 * c.linearBlue), root(0.21856 * c.linearRed + 0.71937 * c.linearGreen + 0.06207 * c.linearBlue), root(0.09103 * c.linearRed + 0.29335 * c.linearGreen + 0.61562 * c.linearBlue))
            }
            let x = cells(from), y = cells(to), (o, k) = part(from, to, t)
            let l = power(x.0 + (y.0 - x.0) * k, 2.2), m = power(x.1 + (y.1 - x.1) * k, 2.2), s = power(x.2 + (y.2 - x.2) * k, 2.2)
            return Self(colorSpace: .sRGBLinear, red: 3.94662 * l - 3.14979 * m + 0.20316 * s, green: -1.19795 * l + 2.40581 * m - 0.20786 * s, blue: -0.01276 * l - 0.68065 * m + 1.69341 * s, opacity: o)
        }
        /// How opaque it is between two, and how much the second one has to say in the colour: one that can't be seen has none.
        private static func part(_ a: Self, _ b: Self, _ t: Float) -> (Float, Float) { let o = a.opacity + (b.opacity - a.opacity) * t; return (o, o > 0 ? b.opacity * t / o : t) }
        private static func mixed(_ a: Self, _ b: Self, _ t: Float, _ n: Float) -> Self {
            let x = a.cells(n), y = b.cells(n), (o, k) = part(a, b, t)
            return Self(cells: (x.0 + (y.0 - x.0) * k, x.1 + (y.1 - x.1) * k, x.2 + (y.2 - x.2) * k), n, o)
        }
    }
    /// The words' own colours aren't UIKit's: a level below one is UIKit's next, where one below any other colour is that colour paler.
    indirect enum Own: Hashable, Sendable { case primary, secondary, ui(UIColor), fixed(Resolved), faded(Color, Double), lit(Color, Light), mixed(Color, Color, Double, device: Bool), named(NamedColor), accent, asked(Asks) }
    struct NamedColor: Hashable, Sendable, CustomStringConvertible { let name: String, bundle: Bundle?; var description: String { "NamedColor(name: \"\(name)\", bundle: \(bundle.map { "Optional(\($0))" } ?? "nil"))" } }
    /// A style that is always one colour
    struct Asks: Hashable, @unchecked Sendable {
        let it: AnyHashable, color: (EnvironmentValues) -> Color
        init(_ it: some Hashable, _ color: @escaping (EnvironmentValues) -> Color) { (self.it, self.color) = (AnyHashable(it), color) }
        static func == (a: Self, b: Self) -> Bool { a.it == b.it }
        func hash(into h: inout Hasher) { h.combine(it) }
    }
    /// One of SwiftUI's own, which no other is the same as, however it looks.
    enum Name: String, Sendable { case clear, black, white, red, orange, yellow, green, mint, teal, cyan, blue, indigo, purple, pink, brown, gray }
    let own: Own
    private(set) var name: Name?
    private func called(_ n: Name) -> Color { var c = self; c.name = n; return c }
    init(_ own: Own) { self.own = own }
    public init(_ c: UIColor) { own = .ui(c) }
    public init(uiColor: UIColor) { own = .ui(uiColor) }
    public init(cgColor: CGColor) { own = .ui(UIColor(cgColor: cgColor)) }
    public init(_ c: CGColor) { self.init(cgColor: c) }
    public init(_ r: Resolved) { own = .fixed(r) }
    public init(_ name: String, bundle: Bundle? = nil) { own = .named(NamedColor(name: name, bundle: bundle)) }
    public init(_ r: ColorResource) { own = .named(NamedColor(name: r.name, bundle: r.bundle)) }
    public init(_ space: RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) { own = .fixed(Resolved(colorSpace: space, red: Float(red), green: Float(green), blue: Float(blue), opacity: Float(opacity))) }
    public init(_ space: RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) { self.init(space, red: white, green: white, blue: white, opacity: opacity) }
    public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) { own = .ui(UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: opacity)) }
    public func opacity(_ o: Double) -> Color { Color(.faded(self, o)) }
    public func mix(with c: Color, by t: Double, in space: Gradient.ColorSpace = .perceptual) -> Color { Color(.mixed(self, c, t, device: space == .device)) }
    public func resolve(in e: EnvironmentValues) -> Resolved {
        switch own {
        case .fixed(let r): return r
        case .ui(let c), .system(_, let c):
            let v = c.resolvedColor(with: e.traits).cgColor.rgba
            return Resolved(red: Float(v.red), green: Float(v.green), blue: Float(v.blue), opacity: Float(v.alpha))
        case .primary: return Color(UIColor.label).resolve(in: e)
        case .secondary: return Color(UIColor.secondaryLabel).resolve(in: e)
        case .faded(let c, let o): var r = c.resolve(in: e); r.opacity *= Float(o); return r
        // That it is brighter or darker shows only to who asks for that, and on the screen.
        case .lit(let c, _): return c.resolve(in: e)
        case .mixed(let a, let b, let t, let isPlain): return isPlain ? .plain(a.resolve(in: e), b.resolve(in: e), Float(t)) : .between(a.resolve(in: e), b.resolve(in: e), Float(t))
        case .named(let n): return Color(Catalogue.of(n.bundle).colour(n.name) ?? .clear).resolve(in: e)
        case .accent: return Color(Catalogue.accent ?? .systemBlue).resolve(in: e)
        case .asked(let a): return a.color(e).resolve(in: e)
        }
    }
    public var cgColor: CGColor? { if case .fixed(let r) = own { r.cgColor } else { nil } }
    public var description: String {
        if let name { return name.rawValue }
        return switch own {
        case .named(let n): "\(n)"
        case .asked(let a): "\(a.it)"
        case .lit(let c, let l): "\(c)\(l)"
        case .fixed(let r): "\(r)"
        case .ui(let c): "\(c)"
        case .faded(let c, let o): "\(Int((o * 100).rounded()))% \(c)"
        default: "\(own)"
        }
    }
    public var gradient: AnyGradient { AnyGradient(own: Gradient(colors: [self]), soft: true) }
    public static let clear = Color(white: 0, opacity: 0).called(.clear), black = Color(white: 0).called(.black), white = Color(white: 1).called(.white), primary = Color(.primary), secondary = Color(.secondary), accentColor = Color(.accent)
    public static let red = Color(UIColor.systemRed).called(.red), orange = Color(UIColor.systemOrange).called(.orange), yellow = Color(UIColor.systemYellow).called(.yellow), green = Color(UIColor.systemGreen).called(.green), mint = Color(UIColor.systemMint).called(.mint), teal = Color(UIColor.systemTeal).called(.teal), cyan = Color(UIColor.systemCyan).called(.cyan), blue = Color(UIColor.systemBlue).called(.blue), indigo = Color(UIColor.systemIndigo).called(.indigo), purple = Color(UIColor.systemPurple).called(.purple), pink = Color(UIColor.systemPink).called(.pink), brown = Color(UIColor.systemBrown).called(.brown), gray = Color(UIColor.systemGray).called(.gray)
}
extension ShapeStyle where Self == Color {
    public static var clear: Color { .clear }; public static var black: Color { .black }; public static var white: Color { .white }; public static var red: Color { .red }; public static var orange: Color { .orange }; public static var yellow: Color { .yellow }; public static var green: Color { .green }; public static var mint: Color { .mint }; public static var teal: Color { .teal }; public static var cyan: Color { .cyan }
    public static var blue: Color { .blue }; public static var indigo: Color { .indigo }; public static var purple: Color { .purple }; public static var pink: Color { .pink }; public static var brown: Color { .brown }; public static var gray: Color { .gray }
}
extension UIColor {
    public convenience init(_ c: Color) {
        switch c.own {
        case .fixed(let r): self.init(cgColor: r.cgColor)
        case .ui(let u), .system(_, let u): self.init(u)
        case .primary: self.init(of: c) { UIColor.label.resolvedColor(with: $0) }
        case .secondary: self.init(of: c) { UIColor.secondaryLabel.resolvedColor(with: $0) }
        default: self.init(of: c) { t in var e = EnvironmentValues(); e.colorScheme = t.userInterfaceStyle == .dark ? .dark : .light; return UIColor(cgColor: c.seen(in: e)) }
        }
    }
}

public struct Gradient: Hashable, ShapeStyle, Sendable {
    public struct Stop: Hashable, Sendable { public var color: Color, location: CGFloat; public init(color: Color, location: CGFloat) { (self.color, self.location) = (color, location) } }
    public struct ColorSpace: Hashable, Sendable { let own: Int; public static let device = Self(own: 0), perceptual = Self(own: 1) }
    public var stops: [Stop]
    public init(stops: [Stop]) { self.stops = stops }
    public init(colors: [Color]) { stops = colors.enumerated().map { Stop(color: $1, location: colors.count < 2 ? 0 : CGFloat($0) / CGFloat(colors.count - 1)) } }
}
public struct AnyGradient: Hashable, ShapeStyle, Sendable {
    let own: Gradient, soft: Bool, space: Gradient.ColorSpace
    init(own: Gradient, soft: Bool, space: Gradient.ColorSpace = .perceptual) { (self.own, self.soft, self.space) = (own, soft, space) }
    public init(_ g: Gradient) { self.init(own: g, soft: false) }
    public func colorSpace(_ s: Gradient.ColorSpace) -> AnyGradient { AnyGradient(own: own, soft: soft, space: s) }
    /// A colour's own gradient begins lighter and has come to the colour at 0.7 of the way. How much lighter was read off Apple's pictures of four colours, and holds for each of them within 2 of 255.
    /// What is full already goes beyond sRGB there, which shows in what kind of picture an ImageRenderer makes of it.
    func shown(_ e: EnvironmentValues) -> Gradient {
        guard soft, let c = own.stops.first?.color.resolve(in: e) else { return own }
        func up(_ v: Float) -> Double { v > 0.995 ? 1.01 : Double(1 - 0.82 * pow(max(0, 1 - v), 1.19)) }
        return Gradient(stops: [Gradient.Stop(color: Color(red: up(c.red), green: up(c.green), blue: up(c.blue), opacity: Double(c.opacity)), location: 0), Gradient.Stop(color: Color(c), location: 0.7), Gradient.Stop(color: Color(c), location: 1)])
    }
}
extension Gradient { public func colorSpace(_ s: ColorSpace) -> AnyGradient { AnyGradient(own: self, soft: false, space: s) } }
public nonisolated struct LinearGradient: Basic, ShapeStyle, Sendable {
    let gradient: AnyGradient, from: UnitPoint, to: UnitPoint
    init(any: AnyGradient, startPoint: UnitPoint, endPoint: UnitPoint) { (gradient, from, to) = (any, startPoint, endPoint) }
    public init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) { self.init(any: AnyGradient(gradient), startPoint: startPoint, endPoint: endPoint) }
    public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) { self.init(gradient: Gradient(colors: colors), startPoint: startPoint, endPoint: endPoint) }
    public init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) { self.init(gradient: Gradient(stops: stops), startPoint: startPoint, endPoint: endPoint) }
}
extension ShapeStyle where Self == LinearGradient {
    public static func linearGradient(_ g: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) -> Self { Self(gradient: g, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(_ g: AnyGradient, startPoint: UnitPoint, endPoint: UnitPoint) -> Self { Self(any: g, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) -> Self { Self(colors: colors, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) -> Self { Self(stops: stops, startPoint: startPoint, endPoint: endPoint) }
}
public nonisolated struct RadialGradient: Basic, ShapeStyle, Sendable {
    let gradient: AnyGradient, center: UnitPoint, from: CGFloat, to: CGFloat
    init(any: AnyGradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { (gradient, self.center, from, to) = (any, center, startRadius, endRadius) }
    public init(gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { self.init(any: AnyGradient(gradient), center: center, startRadius: startRadius, endRadius: endRadius) }
    public init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { self.init(gradient: Gradient(colors: colors), center: center, startRadius: startRadius, endRadius: endRadius) }
    public init(stops: [Gradient.Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { self.init(gradient: Gradient(stops: stops), center: center, startRadius: startRadius, endRadius: endRadius) }
}
extension ShapeStyle where Self == RadialGradient {
    public static func radialGradient(_ g: Gradient, center: UnitPoint = .center, startRadius: CGFloat = 0, endRadius: CGFloat) -> Self { Self(gradient: g, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(_ g: AnyGradient, center: UnitPoint = .center, startRadius: CGFloat = 0, endRadius: CGFloat) -> Self { Self(any: g, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(colors: [Color], center: UnitPoint = .center, startRadius: CGFloat = 0, endRadius: CGFloat) -> Self { Self(colors: colors, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(stops: [Gradient.Stop], center: UnitPoint = .center, startRadius: CGFloat = 0, endRadius: CGFloat) -> Self { Self(stops: stops, center: center, startRadius: startRadius, endRadius: endRadius) }
}
/// As a radial one in a square, whose side is 1, that is stretched to the room.
public nonisolated struct EllipticalGradient: Basic, ShapeStyle, Sendable {
    let gradient: AnyGradient, center: UnitPoint, from: CGFloat, to: CGFloat
    init(any: AnyGradient, center: UnitPoint, startRadiusFraction: CGFloat, endRadiusFraction: CGFloat) { (gradient, self.center, from, to) = (any, center, startRadiusFraction, endRadiusFraction) }
    public init(gradient: Gradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { self.init(any: AnyGradient(gradient), center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public init(colors: [Color], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { self.init(gradient: Gradient(colors: colors), center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public init(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { self.init(gradient: Gradient(stops: stops), center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
}
extension ShapeStyle where Self == EllipticalGradient {
    public static func ellipticalGradient(_ g: Gradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(gradient: g, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(_ g: AnyGradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(any: g, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(colors: [Color], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(colors: colors, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(stops: stops, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
}
/// A turn in such a square
public nonisolated struct AngularGradient: Basic, ShapeStyle, Sendable {
    let gradient: AnyGradient, center: UnitPoint, from: Angle, to: Angle
    init(any: AnyGradient, center: UnitPoint, startAngle: Angle, endAngle: Angle) { (gradient, self.center, from, to) = (any, center, startAngle, endAngle) }
    public init(gradient: Gradient, center: UnitPoint, startAngle: Angle, endAngle: Angle = .zero) { self.init(any: AnyGradient(gradient), center: center, startAngle: startAngle, endAngle: endAngle) }
    public init(gradient: Gradient, center: UnitPoint, endAngle: Angle) { self.init(gradient: gradient, center: center, startAngle: .zero, endAngle: endAngle) }
    public init(colors: [Color], center: UnitPoint, startAngle: Angle, endAngle: Angle) { self.init(gradient: Gradient(colors: colors), center: center, startAngle: startAngle, endAngle: endAngle) }
    public init(stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle, endAngle: Angle) { self.init(gradient: Gradient(stops: stops), center: center, startAngle: startAngle, endAngle: endAngle) }
    /// The one that is meant where no angle is said.
    public init(gradient: Gradient, center: UnitPoint, angle: Angle = .zero) { self.init(gradient: gradient, center: center, startAngle: angle, endAngle: angle + .degrees(360)) }
    public init(colors: [Color], center: UnitPoint, angle: Angle = .zero) { self.init(gradient: Gradient(colors: colors), center: center, angle: angle) }
    public init(stops: [Gradient.Stop], center: UnitPoint, angle: Angle = .zero) { self.init(gradient: Gradient(stops: stops), center: center, angle: angle) }
}
extension ShapeStyle where Self == AngularGradient {
    public static func angularGradient(_ g: Gradient, center: UnitPoint = .center, startAngle: Angle, endAngle: Angle) -> Self { Self(gradient: g, center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func angularGradient(_ g: AnyGradient, center: UnitPoint = .center, startAngle: Angle, endAngle: Angle) -> Self { Self(any: g, center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func angularGradient(colors: [Color], center: UnitPoint, startAngle: Angle, endAngle: Angle) -> Self { Self(colors: colors, center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func angularGradient(stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle, endAngle: Angle) -> Self { Self(stops: stops, center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func conicGradient(_ g: Gradient, center: UnitPoint = .center, angle: Angle = .zero) -> Self { Self(any: AnyGradient(g), center: center, startAngle: angle, endAngle: angle + .degrees(360)) }
    public static func conicGradient(_ g: AnyGradient, center: UnitPoint = .center, angle: Angle = .zero) -> Self { Self(any: g, center: center, startAngle: angle, endAngle: angle + .degrees(360)) }
    public static func conicGradient(colors: [Color], center: UnitPoint, angle: Angle = .zero) -> Self { Self(colors: colors, center: center, startAngle: angle, endAngle: angle + .degrees(360)) }
    public static func conicGradient(stops: [Gradient.Stop], center: UnitPoint, angle: Angle = .zero) -> Self { Self(stops: stops, center: center, startAngle: angle, endAngle: angle + .degrees(360)) }
}
public struct ImagePaint: ShapeStyle { public var image: Image, sourceRect: CGRect, scale: CGFloat; public init(image: Image, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) { (self.image, self.sourceRect, self.scale) = (image, sourceRect, scale) } }
extension ShapeStyle where Self == ImagePaint { public static func image(_ i: Image, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> Self { Self(image: i, sourceRect: sourceRect, scale: scale) } }
public enum BlendMode: Hashable, Sendable { case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn, softLight, hardLight, difference, exclusion, hue, saturation, color, luminosity, sourceAtop, destinationOver, destinationOut, plusDarker, plusLighter }
public struct FillStyle: Hashable, Sendable { public var isEOFilled: Bool, isAntialiased: Bool; public init(eoFill: Bool = false, antialiased: Bool = true) { (isEOFilled, isAntialiased) = (eoFill, antialiased) } }
public struct StrokeStyle: Hashable, Sendable, Animatable {
    public var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> { get { AnimatablePair(lineWidth, AnimatablePair(miterLimit, dashPhase)) } set { (lineWidth, miterLimit, dashPhase) = (newValue.first, newValue.second.first, newValue.second.second) } }
    public var lineWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, dash: [CGFloat], dashPhase: CGFloat
    public init(lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0) { (self.lineWidth, self.lineCap, self.lineJoin, self.miterLimit, self.dash, self.dashPhase) = (lineWidth, lineCap, lineJoin, miterLimit, dash, dashPhase) }
}
public enum ColorRenderingMode: Sendable { case nonLinear, linear, extendedLinear }
