@_spi(Modules) import Foundation
// What can be said of any view. Each one is kept by its name with what it was given, for the tree to read.

public enum Prominence: Hashable, Sendable { case standard, increased }
public enum Visibility: Hashable, CaseIterable, Sendable { case automatic, visible, hidden }
public struct RedactionReasons: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let placeholder = Self(rawValue: 1), privacy = Self(rawValue: 2), invalidated = Self(rawValue: 4) }
public struct TaskPriorityOrNone {}
/// A turn in space, around an axis through a place of the frame.
struct Turn3: Sendable { let angle: Angle, x: CGFloat, y: CGFloat, z: CGFloat, anchor: UnitPoint, deep: CGFloat, perspective: CGFloat }
public protocol VisualEffect: Sendable, Animatable {}
public struct EmptyVisualEffect: VisualEffect { public nonisolated init() {} }
public struct ChangedEffect<E: VisualEffect>: VisualEffect { let own: E, name: String, values: [any Sendable] }
extension VisualEffect {
    private nonisolated func with(_ n: String, _ v: any Sendable...) -> ChangedEffect<Self> { ChangedEffect(own: self, name: n, values: v) }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some VisualEffect { with("offset", CGSize(width: x, height: y)) }
    public nonisolated func offset(_ s: CGSize) -> some VisualEffect { with("offset", s) }
    public nonisolated func transformEffect(_ t: CGAffineTransform) -> some VisualEffect { with("transformEffect", t) }
    public nonisolated func blendMode(_ m: BlendMode) -> some VisualEffect { with("blendMode", m) }
    public nonisolated func opacity(_ o: Double) -> some VisualEffect { with("opacity", o) }
    public nonisolated func scaleEffect(_ k: CGFloat, anchor: UnitPoint = .center) -> some VisualEffect { with("scaleEffect", k, anchor) }
    public nonisolated func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some VisualEffect { with("scaleEffect", x, y, anchor) }
    public nonisolated func blur(radius: CGFloat, opaque: Bool = false) -> some VisualEffect { with("blur", radius, opaque) }
    public nonisolated func rotationEffect(_ a: Angle, anchor: UnitPoint = .center) -> some VisualEffect { with("rotationEffect", a, anchor) }
    public nonisolated func brightness(_ v: Double) -> some VisualEffect { with("brightness", v) }
    public nonisolated func contrast(_ v: Double) -> some VisualEffect { with("contrast", v) }
    public nonisolated func saturation(_ v: Double) -> some VisualEffect { with("saturation", v) }
    public nonisolated func grayscale(_ v: Double) -> some VisualEffect { with("saturation", 1 - max(0, min(1, v))) }
    public nonisolated func hueRotation(_ a: Angle) -> some VisualEffect { with("hueRotation", a) }
    public nonisolated func rotation3DEffect(_ a: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some VisualEffect { with("rotation3DEffect", Turn3(angle: a, x: axis.x, y: axis.y, z: axis.z, anchor: anchor, deep: anchorZ, perspective: perspective)) }
}

extension View {
    // MARK: Size and place
    public nonisolated func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { kept("frame", width as Any, height as Any, alignment) }
    public nonisolated func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View { kept("frame", minWidth as Any, idealWidth as Any, maxWidth as Any, minHeight as Any, idealHeight as Any, maxHeight as Any, alignment) }
    public nonisolated func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View { kept("containerRelativeFrame", axes, alignment) }
    public nonisolated func containerRelativeFrame(_ axes: Axis.Set, count: Int, span: Int = 1, spacing: CGFloat, alignment: Alignment = .center) -> some View { kept("containerRelativeFrame", axes, count, span, spacing, alignment) }
    public nonisolated func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View { kept("containerRelativeFrame", axes, alignment, length) }
    public nonisolated func padding(_ i: EdgeInsets) -> some View { kept("padding", i) }
    public nonisolated func padding(_ e: Edge.Set = .all, _ n: CGFloat? = nil) -> some View { kept("padding", e, n as Any) }
    public nonisolated func padding(_ n: CGFloat) -> some View { kept("padding", n) }
    public nonisolated func safeAreaPadding(_ i: EdgeInsets) -> some View { kept("safeAreaPadding", i) }
    public nonisolated func safeAreaPadding(_ e: Edge.Set = .all, _ n: CGFloat? = nil) -> some View { kept("safeAreaPadding", e, n as Any) }
    public nonisolated func safeAreaPadding(_ n: CGFloat) -> some View { kept("safeAreaPadding", n) }
    public nonisolated func safeAreaInset<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { kept("safeAreaInset", edge, alignment, spacing as Any, content()) }
    public nonisolated func safeAreaInset<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { kept("safeAreaInset", edge, alignment, spacing as Any, content()) }
    public nonisolated func ignoresSafeArea(_ r: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { kept("ignoresSafeArea", r, edges) }
    /// `alignment`: where in the larger room it is if it isn't as large.
    public nonisolated func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all, alignment: Alignment?) -> some View { kept("ignoresSafeArea", regions, edges, alignment as Any) }
    /// Out of the corners of the window that it is in. Apple's moves nothing for it on a phone.
    public nonisolated func containerCornerOffset(_ edges: Edge.Set, sizeToFit: Bool = false) -> some View { kept("ofControl") }
    public nonisolated func edgesIgnoringSafeArea(_ e: Edge.Set) -> some View { kept("ignoresSafeArea", SafeAreaRegions.all, e) }
    public nonisolated func fixedSize() -> some View { kept("fixedSize", true, true) }
    public nonisolated func fixedSize(horizontal: Bool, vertical: Bool) -> some View { kept("fixedSize", horizontal, vertical) }
    public nonisolated func layoutPriority(_ p: Double) -> some View { kept("layoutPriority", p) }
    public nonisolated func layoutValue<K: LayoutValueKey>(key: K.Type, value: K.Value) -> some View { kept("layoutValue", key, value) }
    public nonisolated func alignmentGuide(_ g: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { kept("alignmentGuide", g, computeValue) }
    public nonisolated func alignmentGuide(_ g: VerticalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { kept("alignmentGuide", g, computeValue) }
    public nonisolated func aspectRatio(_ r: CGFloat? = nil, contentMode: ContentMode) -> some View { kept("aspectRatio", r as Any, contentMode) }
    public nonisolated func aspectRatio(_ r: CGSize, contentMode: ContentMode) -> some View { kept("aspectRatio", r.width / r.height, contentMode) }
    public nonisolated func scaledToFit() -> some View { aspectRatio(contentMode: .fit) }
    public nonisolated func scaledToFill() -> some View { aspectRatio(contentMode: .fill) }
    public nonisolated func offset(_ s: CGSize) -> some View { kept("offset", s) }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { kept("offset", CGSize(width: x, height: y)) }
    public nonisolated func position(_ p: CGPoint) -> some View { kept("position", p) }
    public nonisolated func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { kept("position", CGPoint(x: x, y: y)) }
    public nonisolated func zIndex(_ z: Double) -> some View { kept("zIndex", z) }
    public nonisolated func coordinateSpace(_ s: NamedCoordinateSpace) -> some View { kept("coordinateSpace", s) }
    public nonisolated func coordinateSpace<T: Hashable>(name: T) -> some View { kept("coordinateSpace", NamedCoordinateSpace(own: .named(AnyHashable(name)))) }
    public nonisolated func onGeometryChange<T: Equatable>(for: T.Type, of: @escaping (GeometryProxy) -> T, action: @escaping (T) -> Void) -> some View { kept("onGeometryChange", Measures(of) { action($1) }) }
    public nonisolated func onGeometryChange<T: Equatable>(for: T.Type, of: @escaping (GeometryProxy) -> T, action: @escaping (T, T) -> Void) -> some View { kept("onGeometryChange", Measures(of, action)) }
    public nonisolated func visualEffect(_ e: @escaping @Sendable (EmptyVisualEffect, GeometryProxy) -> some VisualEffect) -> some View { let f: (EmptyVisualEffect, GeometryProxy) -> any VisualEffect = { e($0, $1) }; return kept("visualEffect", f) }
    public nonisolated func dynamicTypeSize(_ s: DynamicTypeSize) -> some View { kept("dynamicTypeSize", s) }
    public nonisolated func dynamicTypeSize<R: RangeExpression>(_ r: R) -> some View where R.Bound == DynamicTypeSize { kept("dynamicTypeSize", r) }

    // MARK: Look
    public nonisolated func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { kept("background", content(), alignment) }
    @_disfavoredOverload public nonisolated func background<V: View>(_ v: V, alignment: Alignment = .center) -> some View { kept("background", v, alignment) }
    public nonisolated func background(ignoresSafeAreaEdges: Edge.Set = .all) -> some View { kept("background", BackgroundStyle(), ignoresSafeAreaEdges) }
    public nonisolated func background<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { kept("background", s, ignoresSafeAreaEdges) }
    public nonisolated func background<T: Shape>(in shape: T, fillStyle: FillStyle = FillStyle()) -> some View { kept("background", BackgroundStyle(), shape, fillStyle) }
    public nonisolated func background<S: ShapeStyle, T: Shape>(_ s: S, in shape: T, fillStyle: FillStyle = FillStyle()) -> some View { kept("background", s, shape, fillStyle) }
    public nonisolated func backgroundStyle<S: ShapeStyle>(_ s: S) -> some View { kept("backgroundStyle", s) }
    public nonisolated func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { kept("overlay", content(), alignment) }
    @_disfavoredOverload public nonisolated func overlay<V: View>(_ v: V, alignment: Alignment = .center) -> some View { kept("overlay", v, alignment) }
    public nonisolated func overlay<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { kept("overlay", s, ignoresSafeAreaEdges) }
    public nonisolated func overlay<S: ShapeStyle, T: Shape>(_ s: S, in shape: T, fillStyle: FillStyle = FillStyle()) -> some View { kept("overlay", s, shape, fillStyle) }
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some View { kept("foregroundStyle", s) }
    public nonisolated func foregroundStyle<A: ShapeStyle, B: ShapeStyle>(_ a: A, _ b: B) -> some View { kept("foregroundStyle", a, b) }
    public nonisolated func foregroundStyle<A: ShapeStyle, B: ShapeStyle, C: ShapeStyle>(_ a: A, _ b: B, _ c: C) -> some View { kept("foregroundStyle", a, b, c) }
    public nonisolated func foregroundColor(_ c: Color?) -> some View { kept("foregroundColor", c as Any) }
    public nonisolated func tint(_ c: Color?) -> some View { kept("tint", c as Any) }
    @_disfavoredOverload public nonisolated func tint<S: ShapeStyle>(_ s: S?) -> some View { kept("tint", s as Any) }
    public nonisolated func accentColor(_ c: Color?) -> some View { kept("tint", c as Any) }
    public nonisolated func opacity(_ o: Double) -> some View { kept("opacity", o) }
    public nonisolated func hidden() -> some View { kept("hidden") }
    public nonisolated func border<S: ShapeStyle>(_ s: S, width: CGFloat = 1) -> some View { kept("border", s, width) }
    public nonisolated func cornerRadius(_ r: CGFloat, antialiased: Bool = true) -> some View { kept("cornerRadius", r) }
    public nonisolated func clipShape<S: Shape>(_ s: S, style: FillStyle = FillStyle()) -> some View { kept("clipShape", s, style) }
    public nonisolated func clipped(antialiased: Bool = false) -> some View { kept("clipped") }
    public nonisolated func mask<V: View>(alignment: Alignment = .center, @ViewBuilder _ v: () -> V) -> some View { kept("mask", v(), alignment) }
    public nonisolated func mask<V: View>(_ v: V) -> some View { kept("mask", v, Alignment.center) }
    public nonisolated func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View { kept("shadow", color, radius, x, y) }
    public nonisolated func blur(radius: CGFloat, opaque: Bool = false) -> some View { kept("blur", radius, opaque) }
    public nonisolated func brightness(_ v: Double) -> some View { kept("brightness", v) }
    public nonisolated func contrast(_ v: Double) -> some View { kept("contrast", v) }
    public nonisolated func saturation(_ v: Double) -> some View { kept("saturation", v) }
    public nonisolated func grayscale(_ v: Double) -> some View { kept("grayscale", v) }
    public nonisolated func colorInvert() -> some View { kept("colorInvert") }
    public nonisolated func luminanceToAlpha() -> some View { kept("luminanceToAlpha") }
    /// Windows that aren't in use have duller materials on a Mac; an iPhone's are always in use.
    public nonisolated func materialActiveAppearance(_ a: MaterialActiveAppearance) -> some View { environment(\.materialActiveAppearance, a) }
    public nonisolated func colorMultiply(_ c: Color) -> some View { kept("colorMultiply", c) }
    public nonisolated func hueRotation(_ a: Angle) -> some View { kept("hueRotation", a) }
    public nonisolated func blendMode(_ m: BlendMode) -> some View { kept("blendMode", m) }
    public nonisolated func compositingGroup() -> some View { kept("compositingGroup") }
    public nonisolated func drawingGroup(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear) -> some View { kept("drawingGroup", opaque) }
    public nonisolated func scaleEffect(_ k: CGFloat, anchor: UnitPoint = .center) -> some View { kept("scaleEffect", CGSize(width: k, height: k), anchor) }
    public nonisolated func scaleEffect(_ s: CGSize, anchor: UnitPoint = .center) -> some View { kept("scaleEffect", s, anchor) }
    public nonisolated func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View { kept("scaleEffect", CGSize(width: x, height: y), anchor) }
    public nonisolated func rotationEffect(_ a: Angle, anchor: UnitPoint = .center) -> some View { kept("rotationEffect", a, anchor) }
    public nonisolated func rotation3DEffect(_ a: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some View { kept("rotation3DEffect", a, axis, anchor, anchorZ, perspective) }
    public nonisolated func transformEffect(_ t: CGAffineTransform) -> some View { kept("transformEffect", t) }
    public nonisolated func projectionEffect(_ t: ProjectionTransform) -> some View { kept("projectionEffect", t) }
    public nonisolated func flipsForRightToLeftLayoutDirection(_ on: Bool) -> some View { kept("flipsForRightToLeftLayoutDirection", on) }
    public nonisolated func preferredColorScheme(_ s: ColorScheme?) -> some View { kept("preferredColorScheme", s as Any) }
    public nonisolated func colorScheme(_ s: ColorScheme) -> some View { kept("environment", Env { $0.colorScheme = s }) }
    public nonisolated func redacted(reason: RedactionReasons) -> some View { kept("redacted", reason) }
    public nonisolated func unredacted() -> some View { kept("unredacted") }
    /// A widget dims it while it waits for what comes next. An app's own views never wait.
    public nonisolated func invalidatableContent(_ on: Bool = true) -> some View { self }
    public nonisolated func privacySensitive(_ on: Bool = true) -> some View { kept("privacySensitive", on) }
    public nonisolated func imageScale(_ s: Image.Scale) -> some View { kept("imageScale", s) }
    public nonisolated func statusBarHidden(_ h: Bool = true) -> some View { kept("statusBarHidden", h) }
    public nonisolated func persistentSystemOverlays(_ v: Visibility) -> some View { kept("persistentSystemOverlays", v) }

    // MARK: Words
    public nonisolated func font(_ f: Font?) -> some View { kept("font", f as Any) }
    public nonisolated func fontWeight(_ w: Font.Weight?) -> some View { kept("fontWeight", w as Any) }
    public nonisolated func fontDesign(_ d: Font.Design?) -> some View { kept("fontDesign", d as Any) }
    public nonisolated func fontWidth(_ w: Font.Width?) -> some View { kept("fontWidth", w as Any) }
    public nonisolated func bold(_ on: Bool = true) -> some View { kept("fontWeight", on) }
    public nonisolated func italic(_ on: Bool = true) -> some View { kept("italic", on) }
    public nonisolated func monospaced(_ on: Bool = true) -> some View { kept("monospaced", on) }
    public nonisolated func monospacedDigit() -> some View { kept("monospacedDigit") }
    public nonisolated func underline(_ on: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { kept("underline", on, pattern, color as Any) }
    public nonisolated func strikethrough(_ on: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { kept("strikethrough", on, pattern, color as Any) }
    public nonisolated func kerning(_ k: CGFloat) -> some View { kept("kerning", k) }
    public nonisolated func tracking(_ k: CGFloat) -> some View { kept("tracking", k) }
    public nonisolated func baselineOffset(_ k: CGFloat) -> some View { kept("baselineOffset", k) }
    public nonisolated func textCase(_ c: Text.Case?) -> some View { kept("textCase", c as Any) }
    public nonisolated func lineLimit(_ n: Int?) -> some View { kept("lineLimit", n as Any) }
    public nonisolated func lineLimit(_ r: ClosedRange<Int>) -> some View { kept("lineLimit", r) }
    public nonisolated func lineLimit(_ r: PartialRangeThrough<Int>) -> some View { kept("lineLimit", r) }
    public nonisolated func lineLimit(_ r: PartialRangeFrom<Int>) -> some View { kept("lineLimit", r) }
    public nonisolated func lineLimit(_ n: Int, reservesSpace: Bool) -> some View { kept("lineLimit", n, reservesSpace) }
    public nonisolated func lineHeight(_ h: AttributedString.LineHeight?) -> some View { kept("lineHeight", h as Any) }
    public nonisolated func lineSpacing(_ n: CGFloat) -> some View { kept("lineSpacing", n) }
    public nonisolated func multilineTextAlignment(_ a: TextAlignment) -> some View { kept("multilineTextAlignment", a) }
    public nonisolated func minimumScaleFactor(_ k: CGFloat) -> some View { kept("minimumScaleFactor", k) }
    public nonisolated func truncationMode(_ m: Text.TruncationMode) -> some View { kept("truncationMode", m) }
    public nonisolated func multilineTextAlignment(strategy s: Text.AlignmentStrategy) -> some View { kept("multilineTextAlignmentStrategy", s) }
    public nonisolated func writingDirection(strategy s: Text.WritingDirectionStrategy) -> some View { kept("writingDirectionStrategy", s) }
    public nonisolated func textScale(_ s: Text.Scale, isEnabled: Bool = true) -> some View { kept("textScale", s, isEnabled) }
    public nonisolated func allowsTightening(_ on: Bool) -> some View { kept("allowsTightening", on) }
    public nonisolated func textSelection<S: TextSelectability>(_ s: S) -> some View { kept("textSelection", s) }
    public nonisolated func textRenderer<R: TextRenderer>(_ r: R) -> some View { kept("textRenderer", r) }
    public nonisolated func typesettingLanguage(_ l: Locale.Language, isEnabled: Bool = true) -> some View { kept("typesettingLanguage", TypesettingLanguage.explicit(l), isEnabled) }
    public nonisolated func typesettingLanguage(_ l: TypesettingLanguage, isEnabled: Bool = true) -> some View { kept("typesettingLanguage", l, isEnabled) }

    // MARK: Fields and controls
    public nonisolated func disabled(_ d: Bool) -> some View { kept("disabled", d) }
    public nonisolated func buttonStyle<S: PrimitiveButtonStyle>(_ s: S) -> some View { kept("buttonStyle", s) }
    @_disfavoredOverload public nonisolated func buttonStyle<S: ButtonStyle>(_ s: S) -> some View { kept("buttonStyle", s) }
    public nonisolated func buttonBorderShape(_ s: ButtonBorderShape) -> some View { kept("buttonBorderShape", s) }
    public nonisolated func buttonRepeatBehavior(_ b: ButtonRepeatBehavior) -> some View { kept("buttonRepeatBehavior", b) }
    public nonisolated func controlSize(_ s: ControlSize) -> some View { kept("controlSize", s) }
    /// The one around, or the nearest to it that is among these.
    public nonisolated func controlSize<T: RangeExpression>(_ range: T) -> some View where T.Bound == ControlSize { transformEnvironment(\.controlSize) { s in
        let all = ControlSize.allCases.filter { range.contains($0) }
        if let first = all.first, let last = all.last { s = min(max(s, first), last) }
    } }
    public nonisolated func labelStyle<S: LabelStyle>(_ s: S) -> some View { kept("labelStyle", s) }
    public nonisolated func toggleStyle<S: ToggleStyle>(_ s: S) -> some View { kept("toggleStyle", s) }
    public nonisolated func pickerStyle<S: PickerStyle>(_ s: S) -> some View { kept("pickerStyle", s) }
    public nonisolated func datePickerStyle<S: DatePickerStyle>(_ s: S) -> some View { kept("datePickerStyle", s) }
    public nonisolated func textFieldStyle<S: TextFieldStyle>(_ s: S) -> some View { kept("textFieldStyle", s) }
    public nonisolated func textInputBorderShape(_ s: TextInputBorderShape) -> some View { kept("textInputBorderShape", s) }
    public nonisolated func textInputFormattingControlVisibility(_ v: Visibility, for p: TextInputFormattingControlPlacement.Set) -> some View { kept("textInputFormattingControlVisibility", v, p) }
    public nonisolated func textEditorStyle(_ s: some TextEditorStyle) -> some View { kept("textEditorStyle", s) }
    public nonisolated func progressViewStyle<S: ProgressViewStyle>(_ s: S) -> some View { kept("progressViewStyle", s) }
    public nonisolated func listStyle<S: ListStyle>(_ s: S) -> some View { kept("listStyle", s) }
    public nonisolated func tabViewStyle<S: TabViewStyle>(_ s: S) -> some View { kept("tabViewStyle", s) }
    public nonisolated func labelsHidden() -> some View { kept("labelsHidden") }
    public nonisolated func keyboardType(_ t: UIKeyboardType) -> some View { kept("keyboardType", t) }
    public nonisolated func textContentType(_ t: UITextContentType?) -> some View { kept("textContentType", t as Any) }
    public nonisolated func textInputAutocapitalization(_ c: TextInputAutocapitalization?) -> some View { kept("textInputAutocapitalization", c as Any) }
    public nonisolated func autocorrectionDisabled(_ d: Bool = true) -> some View { kept("autocorrectionDisabled", d) }
    public nonisolated func disableAutocorrection(_ d: Bool?) -> some View { kept("autocorrectionDisabled", d as Any) }
    public nonisolated func submitLabel(_ l: SubmitLabel) -> some View { kept("submitLabel", l) }
    public nonisolated func onSubmit(of t: SubmitTriggers = .text, _ f: @escaping () -> Void) -> some View { kept("onSubmit", t, f) }
    public nonisolated func submitScope(_ on: Bool = true) -> some View { kept("submitScope", on) }
    public nonisolated func writingToolsBehavior(_ b: WritingToolsBehavior) -> some View { kept("writingToolsBehavior", b) }
    public nonisolated func listRowInsets(_ i: EdgeInsets?) -> some View { kept("listRowInsets", i as Any) }
    public nonisolated func listRowBackground<V: View>(_ v: V?) -> some View { kept("listRowBackground", v as Any) }
    public nonisolated func listRowSeparator(_ v: Visibility, edges: VerticalEdge.Set = .all) -> some View { kept("listRowSeparator", v, edges) }
    public nonisolated func gridCellColumns(_ n: Int) -> some View { kept("gridCellColumns", n) }
    public nonisolated func gridCellAnchor(_ a: UnitPoint) -> some View { kept("gridCellAnchor", a) }
    public nonisolated func gridCellUnsizedAxes(_ a: Axis.Set) -> some View { kept("gridCellUnsizedAxes", a) }
    public nonisolated func gridColumnAlignment(_ a: HorizontalAlignment) -> some View { kept("gridColumnAlignment", a) }
    public nonisolated func listRowSeparatorTint(_ c: Color?, edges: VerticalEdge.Set = .all) -> some View { kept("listRowSeparatorTint", c as Any, edges) }
    public nonisolated func listSectionSeparator(_ v: Visibility, edges: VerticalEdge.Set = .all) -> some View { kept("listSectionSeparator", v, edges) }
    public nonisolated func listSectionSeparatorTint(_ c: Color?, edges: VerticalEdge.Set = .all) -> some View { kept("listSectionSeparatorTint", c as Any, edges) }
    public nonisolated func listSectionSpacing(_ s: ListSectionSpacing) -> some View { kept("listSectionSpacing", s) }
    public nonisolated func listSectionSpacing(_ s: CGFloat) -> some View { kept("listSectionSpacing", ListSectionSpacing.custom(s)) }
    public nonisolated func listSectionMargins(_ e: Edge.Set = .all, _ n: CGFloat?) -> some View { kept("listSectionMargins", e, n as Any) }
    public nonisolated func listRowInsets(_ e: Edge.Set = .all, _ n: CGFloat?) -> some View { kept("listRowInsets", e, n as Any) }
    public nonisolated func headerProminence(_ p: Prominence) -> some View { environment(\.headerProminence, p) }
    public nonisolated func listRowSpacing(_ n: CGFloat?) -> some View { kept("listRowSpacing", n as Any) }
    public nonisolated func swipeActions<V: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> V) -> some View { kept("swipeActions", edge, allowsFullSwipe, content()) }
    public nonisolated func swipeActions(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> some View, onPresentationChanged: @escaping (Bool) -> Void) -> some View { kept("swipeActions", edge, allowsFullSwipe, content(), onPresentationChanged) }
    public nonisolated func badge(_ n: Int) -> some View { Badged(own: kept("badge", n), badge: n == 0 ? nil : Text("\(n)"), told: "\(n)") }
    public nonisolated func badge(_ t: Text?) -> some View { Badged(own: kept("badge", t as Any), badge: t) }
    public nonisolated func badge(_ k: LocalizedStringKey?) -> some View { badge(k.map { Text($0) }) }
    @_disfavoredOverload public nonisolated func badge(_ r: LocalizedStringResource?) -> some View { badge(r.map { Text($0) }) }
    @_disfavoredOverload public nonisolated func badge<S: StringProtocol>(_ s: S?) -> some View { badge(s.map { Text($0) }) }
    public nonisolated func tag<V: Hashable>(_ v: V, includeOptional: Bool = true) -> some View { includeOptional ? kept("tag", v) : kept("tag", v, true) }
    public nonisolated func tabItem<V: View>(@ViewBuilder _ v: () -> V) -> some View { kept("tabItem", v()) }
    public nonisolated func help(_ k: LocalizedStringKey) -> some View { kept("help", k) }
    public nonisolated func help(_ t: Text) -> some View { kept("help", t) }
    @_disfavoredOverload public nonisolated func help<S: StringProtocol>(_ s: S) -> some View { kept("help", String(s)) }

    // MARK: Fingers
    public nonisolated func contentShape<S: Shape>(_ s: S, eoFill: Bool = false) -> some View { kept("contentShape", s, eoFill) }
    public nonisolated func contentShape<S: Shape>(_ k: ContentShapeKinds, _ s: S, eoFill: Bool = false) -> some View { kept("contentShape", k, s, eoFill) }
    public nonisolated func allowsHitTesting(_ on: Bool) -> some View { kept("allowsHitTesting", on) }
    public nonisolated func contextMenu<V: View>(@ViewBuilder menuItems: () -> V) -> some View { kept("contextMenu", menuItems()) }
    public nonisolated func contextMenu<V: View, P: View>(@ViewBuilder menuItems: () -> V, @ViewBuilder preview: () -> P) -> some View { kept("contextMenu", menuItems(), preview()) }
    public nonisolated func sensoryFeedback<T: Equatable>(_ f: SensoryFeedback, trigger: T) -> some View { kept("sensoryFeedback", f, trigger) }
    public nonisolated func sensoryFeedback<T: Equatable>(_ f: SensoryFeedback, trigger: T, condition: @escaping (T, T) -> Bool) -> some View { kept("sensoryFeedback", f, trigger, condition) }
    public nonisolated func sensoryFeedback<T: Equatable>(trigger: T, _ f: @escaping (T, T) -> SensoryFeedback?) -> some View { kept("sensoryFeedback", trigger, f) }
    public nonisolated func sensoryFeedback<T: Equatable>(trigger: T, _ f: @escaping () -> SensoryFeedback?) -> some View { sensoryFeedback(trigger: trigger) { _, _ in f() } }

    // MARK: Scrolling
    public nonisolated func scrollIndicators(_ v: ScrollIndicatorVisibility, axes: Axis.Set = [.vertical, .horizontal]) -> some View { kept("scrollIndicators", v, axes) }
    public nonisolated func scrollIndicatorsFlash(onAppear: Bool) -> some View { kept("scrollIndicatorsFlash", Flashes(0, first: onAppear)) }
    public nonisolated func scrollIndicatorsFlash(trigger: some Equatable) -> some View { kept("scrollIndicatorsFlash", Self.flashes(trigger)) }
    private nonisolated static func flashes<V: Equatable>(_ v: V) -> Doing { Flashes(v, first: false) }
    /// The bar that finds words in an editor in it.
    public nonisolated func findNavigator(isPresented: Binding<Bool>) -> some View { kept("findNavigator", isPresented) }
    public nonisolated func findDisabled(_ off: Bool = true) -> some View { kept("findDisabled", off) }
    public nonisolated func replaceDisabled(_ off: Bool = true) -> some View { kept("replaceDisabled", off) }
    public nonisolated func scrollDisabled(_ d: Bool) -> some View { kept("scrollDisabled", d) }
    public nonisolated func scrollClipDisabled(_ d: Bool = true) -> some View { kept("scrollClipDisabled", d) }
    public nonisolated func scrollBounceBehavior(_ b: ScrollBounceBehavior, axes: Axis.Set = [.vertical]) -> some View { kept("scrollBounceBehavior", b, axes) }
    public nonisolated func scrollDismissesKeyboard(_ m: ScrollDismissesKeyboardMode) -> some View { kept("scrollDismissesKeyboard", m) }
    public nonisolated func scrollContentBackground(_ v: Visibility) -> some View { kept("scrollContentBackground", v) }
    public nonisolated func scrollTargetLayout(isEnabled: Bool = true) -> some View { kept("scrollTargetLayout", isEnabled) }
    public nonisolated func scrollTargetBehavior(_ b: some ScrollTargetBehavior) -> some View { kept("scrollTargetBehavior", b) }
    public nonisolated func scrollPosition(id: Binding<(some Hashable)?>, anchor: UnitPoint? = nil) -> some View { kept("scrollPosition", ScrollTo(id, anchor)) }
    public nonisolated func scrollPosition(_ p: Binding<ScrollPosition>, anchor: UnitPoint? = nil) -> some View { kept("scrollPosition", ScrollAt(p, anchor)) }
    public nonisolated func defaultScrollAnchor(_ a: UnitPoint?) -> some View { kept("defaultScrollAnchor", a as Any) }
    public nonisolated func defaultScrollAnchor(_ a: UnitPoint?, for r: ScrollAnchorRole) -> some View { kept("defaultScrollAnchor", a as Any, r) }
    public nonisolated func contentMargins(_ e: Edge.Set = .all, _ i: EdgeInsets, for p: ContentMarginPlacement = .automatic) -> some View { kept("contentMargins", e, i, p) }
    public nonisolated func contentMargins(_ e: Edge.Set = .all, _ n: CGFloat?, for p: ContentMarginPlacement = .automatic) -> some View { kept("contentMargins", e, n as Any, p) }
    public nonisolated func contentMargins(_ n: CGFloat, for p: ContentMarginPlacement = .automatic) -> some View { kept("contentMargins", Edge.Set.all, n, p) }
    public nonisolated func scrollTransition(_ c: ScrollTransitionConfiguration = .interactive, axis: Axis? = nil, transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect) -> some View { scrollTransition(topLeading: c, bottomTrailing: c, axis: axis, transition: transition) }
    public nonisolated func scrollTransition(topLeading a: ScrollTransitionConfiguration, bottomTrailing b: ScrollTransitionConfiguration, axis: Axis? = nil, transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect) -> some View { kept("scrollTransition", Crossing(a, b, axis) { transition(EmptyVisualEffect(), $0) }) }
    public nonisolated func onScrollPhaseChange(_ f: @escaping (ScrollPhase, ScrollPhase) -> Void) -> some View { kept("onScrollPhaseChange", f) }
    public nonisolated func onScrollPhaseChange(_ f: @escaping (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void) -> some View { kept("onScrollPhaseChange", f) }
    public nonisolated func onScrollGeometryChange<T: Equatable>(for: T.Type, of: @escaping (ScrollGeometry) -> T, action: @escaping (T, T) -> Void) -> some View { kept("onScrollGeometryChange", ScrollWatch(of, action)) }
    public nonisolated func onScrollTargetVisibilityChange<ID: Hashable>(idType: ID.Type, threshold: Double = 0.5, _ f: @escaping ([ID]) -> Void) -> some View { kept("onScrollTargetVisibilityChange", TargetsInSight<ID>(threshold, f)) }
    public nonisolated func onScrollVisibilityChange(threshold: Double = 0.5, _ f: @escaping (Bool) -> Void) -> some View { kept("onScrollVisibilityChange", InSight(threshold, f)) }
    public nonisolated func refreshable(@_inheritActorContext action: @escaping @Sendable () async -> Void) -> some View { kept("refreshable", action) }

    // MARK: Life
    public nonisolated func id<ID: Hashable>(_ i: ID) -> some View { kept("id", i) }
    public nonisolated func onAppear(perform: (() -> Void)? = nil) -> some View { kept("onAppear", Appears(perform, nil)) }
    public nonisolated func onDisappear(perform: (() -> Void)? = nil) -> some View { kept("onDisappear", Appears(nil, perform)) }
    public nonisolated func task(name: String? = nil, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext _ f: sending @escaping @isolated(any) () async -> Void) -> some View { kept("task", Working(id: nil, same: { _ in true }) { [f = Handed(f)] in Task.immediate(name: name, priority: priority, operation: f.v) }) }
    public nonisolated func task(name: String? = nil, executorPreference: any TaskExecutor, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext action f: sending @escaping @isolated(any) () async -> Void) -> some View { kept("task", Working(id: nil, same: { _ in true }) { [f = Handed(f)] in Task(name: name, executorPreference: executorPreference, priority: priority, operation: f.v) }) }
    public nonisolated func task<T: Equatable>(id: T, name: String? = nil, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext _ f: sending @escaping @isolated(any) () async -> Void) -> some View { kept("task", Working(id: id, same: { ($0.id as? T) == id }) { [f = Handed(f)] in Task.immediate(name: name, priority: priority, operation: f.v) }) }
    public nonisolated func task<T: Equatable>(id: T, name: String? = nil, executorPreference: any TaskExecutor, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext _ f: sending @escaping @isolated(any) () async -> Void) -> some View { kept("task", Working(id: id, same: { ($0.id as? T) == id }) { [f = Handed(f)] in Task(name: name, executorPreference: executorPreference, priority: priority, operation: f.v) }) }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping (V, V) -> Void) -> some View { kept("onChange", Changes(v, first: initial, f)) }
    public nonisolated func onChange<V: Equatable>(of v: V, initial: Bool = false, _ f: @escaping () -> Void) -> some View { kept("onChange", Changes(v, first: initial) { _, _ in f() }) }
    @_disfavoredOverload public nonisolated func onChange<V: Equatable>(of v: V, perform f: @escaping (V) -> Void) -> some View { kept("onChange", Changes(v, first: false) { f($1) }) }
    public nonisolated func onReceive<P: Publisher>(_ p: P, perform: @escaping (P.Output) -> Void) -> some View where P.Failure == Never { kept("onReceive", Hears(p, perform)) }
    public nonisolated func onOpenURL(perform: @escaping (URL) -> Void) -> some View { kept("onOpenURL", perform) }
    public nonisolated func onOpenURL(prefersInApp: Bool) -> some View { environment(\.openURL, OpenURLAction { .systemAction($0, prefersInApp: prefersInApp) }) }
    public nonisolated func onContinueUserActivity(_ t: String, perform: @escaping (NSUserActivity) -> Void) -> some View { kept("onContinueUserActivity", t, perform) }
    public nonisolated func userActivity<P>(_ t: String, element: P?, _ f: @escaping (P, NSUserActivity) -> Void) -> some View { kept("userActivity", t, element != nil, { (a: NSUserActivity) in if let element { f(element, a) } }) }
    public nonisolated func userActivity(_ t: String, isActive: Bool = true, _ f: @escaping (NSUserActivity) -> Void) -> some View { kept("userActivity", t, isActive, f) }
    public nonisolated func handlesExternalEvents(preferring: Set<String>, allowing: Set<String>) -> some View { kept("handlesExternalEvents", preferring, allowing) }

    // MARK: What comes over it
    public nonisolated func sheet<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View { kept("sheet", Presents(.sheet, isPresented, onDismiss, content)) }
    public nonisolated func sheet<I: Identifiable, V: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> V) -> some View { kept("sheet", Presents(.sheet, item, onDismiss, content)) }
    public nonisolated func fullScreenCover<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View { kept("fullScreenCover", Presents(.full, isPresented, onDismiss, content)) }
    public nonisolated func fullScreenCover<I: Identifiable, V: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> V) -> some View { kept("fullScreenCover", Presents(.full, item, onDismiss, content)) }
    public nonisolated func popover<V: View>(isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping () -> V) -> some View { kept("popover", Presents(.popover, isPresented, nil, content).from(attachmentAnchor, arrowEdge)) }
    public nonisolated func popover<I: Identifiable, V: View>(item: Binding<I?>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping (I) -> V) -> some View { kept("popover", Presents(.popover, item, nil, content).from(attachmentAnchor, arrowEdge)) }
    @_disfavoredOverload public nonisolated func alert<S: StringProtocol, A: View>(_ s: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { kept("alert", Alerts(String(s), isPresented, actions(), nil)) }
    @_disfavoredOverload public nonisolated func alert<S: StringProtocol, A: View, M: View>(_ s: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { kept("alert", Alerts(String(s), isPresented, actions(), message())) }
    public nonisolated func alert<A: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { kept("alert", Alerts(Text(k).words, isPresented, actions(), nil)) }
    public nonisolated func alert<A: View, M: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { kept("alert", Alerts(Text(k).words, isPresented, actions(), message())) }
    public nonisolated func alert<A: View, M: View, T>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { kept("alert", Alerts(Text(k).words, isPresented.only(presenting != nil), Group { presenting.map(actions) }, presenting.map(message))) }
    public nonisolated func confirmationDialog<A: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { kept("confirmationDialog", Alerts(titleVisibility == .visible ? Text(k).words : "", sheet: true, isPresented, actions(), nil)) }
    public nonisolated func confirmationDialog<A: View, M: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { kept("confirmationDialog", Alerts(titleVisibility == .visible ? Text(k).words : "", sheet: true, isPresented, actions(), message())) }
    public nonisolated func presentationDetents(_ d: Set<PresentationDetent>) -> some View { kept("presentationDetents", d) }
    public nonisolated func presentationDetents(_ d: Set<PresentationDetent>, selection: Binding<PresentationDetent>) -> some View { kept("presentationDetents", d, selection) }
    public nonisolated func presentationDragIndicator(_ v: Visibility) -> some View { kept("presentationDragIndicator", v) }
    public nonisolated func presentationBackground<S: ShapeStyle>(_ s: S) -> some View { kept("presentationBackground", s) }
    public nonisolated func presentationBackground<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { kept("presentationBackground", AnyView(content()), alignment) }
    public nonisolated func presentationCornerRadius(_ r: CGFloat?) -> some View { kept("presentationCornerRadius", r as Any) }
    public nonisolated func presentationCompactAdaptation(_ a: PresentationAdaptation) -> some View { presentationCompactAdaptation(horizontal: a, vertical: a) }
    public nonisolated func presentationCompactAdaptation(horizontal: PresentationAdaptation, vertical: PresentationAdaptation) -> some View { kept("presentationCompactAdaptation", horizontal, vertical) }
    public nonisolated func interactiveDismissDisabled(_ d: Bool = true) -> some View { kept("interactiveDismissDisabled", d) }
    public nonisolated func navigationTitle(_ k: LocalizedStringKey) -> some View { kept("navigationTitle", Text(k)) }
    public nonisolated func navigationTitle(_ t: Text) -> some View { kept("navigationTitle", t) }
    @_disfavoredOverload public nonisolated func navigationTitle<S: StringProtocol>(_ s: S) -> some View { kept("navigationTitle", Text(verbatim: String(s))) }
    public nonisolated func navigationTitle(_ t: Binding<String>) -> some View { kept("navigationTitle", Text(verbatim: t.wrappedValue), t) }
    public nonisolated func navigationBarTitleDisplayMode(_ m: NavigationBarItem.TitleDisplayMode) -> some View { kept("navigationBarTitleDisplayMode", m) }
    public nonisolated func navigationBarHidden(_ h: Bool) -> some View { kept("navigationBarHidden", h) }
    public nonisolated func navigationBarBackButtonHidden(_ h: Bool = true) -> some View { kept("navigationBarBackButtonHidden", h) }
    public nonisolated func navigationDestination<D: Hashable, C: View>(for: D.Type, @ViewBuilder destination: @escaping (D) -> C) -> some View { kept("navigationDestination", Knows { v in (v.base as? D).map { destination($0) } }) }
    public nonisolated func navigationDestination<C: View>(isPresented: Binding<Bool>, @ViewBuilder destination: () -> C) -> some View { let there = destination(); return kept("navigationDestination", Leads({ isPresented.wrappedValue ? there : nil }, off: { isPresented.wrappedValue = false })) }
    public nonisolated func navigationDestination<D: Hashable, C: View>(item: Binding<D?>, @ViewBuilder destination: @escaping (D) -> C) -> some View { kept("navigationDestination", Leads({ item.wrappedValue.map { destination($0) } }, off: { item.wrappedValue = nil })) }
    public nonisolated func toolbar<V: View>(@ViewBuilder content: () -> V) -> some View { kept("toolbar", content()) }
    public nonisolated func toolbar<V: View>(id: String, @ViewBuilder content: () -> V) -> some View { kept("toolbar", content()) }
    public nonisolated func toolbar(_ v: Visibility, for all: ToolbarPlacement...) -> some View { kept("toolbar", v, all) }
    public nonisolated func toolbarVisibility(_ v: Visibility, for all: ToolbarPlacement...) -> some View { kept("toolbar", v, all) }
    public nonisolated func toolbarBackground<S: ShapeStyle>(_ s: S, for all: ToolbarPlacement...) -> some View { kept("toolbarBackground", s, all) }
    @_disfavoredOverload public nonisolated func toolbarBackground(_ v: Visibility, for all: ToolbarPlacement...) -> some View { kept("toolbarBackground", v, all) }
    public nonisolated func toolbarBackgroundVisibility(_ v: Visibility, for all: ToolbarPlacement...) -> some View { kept("toolbarBackground", v, all) }
    public nonisolated func toolbarColorScheme(_ s: ColorScheme?, for all: ToolbarPlacement...) -> some View { kept("toolbarColorScheme", s as Any, all) }
    public nonisolated func toolbarTitleDisplayMode(_ m: ToolbarTitleDisplayMode) -> some View { kept("navigationBarTitleDisplayMode", m.own, m.inRow) }
}
public struct NavigationBarItem: Sendable { public enum TitleDisplayMode: Sendable { case automatic, inline, large } }
public struct ToolbarTitleDisplayMode: Sendable { let own: NavigationBarItem.TitleDisplayMode; var inRow = false; public static let automatic = Self(own: .automatic), inline = Self(own: .inline), large = Self(own: .large), inlineLarge = Self(own: .large, inRow: true) }
public struct ToolbarPlacement: Equatable, Sendable { let own: Int; public static let navigationBar = Self(own: 0), tabBar = Self(own: 1), bottomBar = Self(own: 2), automatic = Self(own: 3); public static var statusBar: Self { Self(own: 4) } }
public struct ButtonRepeatBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), enabled = Self(own: 1), disabled = Self(own: 2) }
public struct ContentShapeKinds: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let interaction = Self(rawValue: 1), dragPreview = Self(rawValue: 2), contextMenuPreview = Self(rawValue: 4), hoverEffect = Self(rawValue: 8), accessibility = Self(rawValue: 16) }
public enum PopoverAttachmentAnchor { case rect(Anchor<CGRect>.Source), point(UnitPoint) }
public struct PresentationDetent: Hashable, Sendable { let own: Int, value: CGFloat; var kind: Kind? = nil; public static let medium = Self(own: 0, value: 0), large = Self(own: 1, value: 0); public static func fraction(_ f: CGFloat) -> Self { Self(own: 2, value: f) }; public static func height(_ h: CGFloat) -> Self { Self(own: 3, value: h) } }
public struct PresentationAdaptation: Sendable { let own: Int; public static let automatic = Self(own: 0), none = Self(own: 1), popover = Self(own: 2), sheet = Self(own: 3), fullScreenCover = Self(own: 4) }
public struct SensoryFeedback: Equatable, Sendable { let name: String, strength: Double; init(_ n: String, _ s: Double = 1) { (name, strength) = (n, s) }; public enum Flexibility: Sendable { case rigid, solid, soft }; public enum Weight: Sendable { case light, medium, heavy }; public static let success = Self("success"), warning = Self("warning"), error = Self("error"), selection = Self("selection"), increase = Self("increase"), decrease = Self("decrease"), start = Self("start"), stop = Self("stop"), alignment = Self("alignment"), levelChange = Self("levelChange"), impact = Self("impact"), pathComplete = Self("pathComplete"); public static func impact(weight: Weight = .medium, intensity: Double = 1) -> Self { Self("impact \(weight)", intensity) }; public static func impact(flexibility: Flexibility, intensity: Double = 1) -> Self { Self("impact \(flexibility)", intensity) } }
/// What only Vision Pro answers a finger with. A phone keeps still.
extension SensoryFeedback {
    public struct PressFeedback: Hashable, Sendable { let name: String; public static let button = Self(name: "button"), buttonIconOnly = Self(name: "buttonIconOnly"), slider = Self(name: "slider"), tab = Self(name: "tab"), toggle = Self(name: "toggle") }
    public struct ReleaseFeedback: Hashable, Sendable { let name: String; public static let slider = Self(name: "slider") }
    public struct SelectionFeedback: Hashable, Sendable { let name: String; public static let `default` = Self(name: ""), minimum = Self(name: "minimum"), maximum = Self(name: "maximum"), on = Self(name: "on"), off = Self(name: "off") }
    public static func press(_ feedback: PressFeedback) -> SensoryFeedback { SensoryFeedback("press \(feedback.name)") }
    public static func release(_ feedback: ReleaseFeedback) -> SensoryFeedback { SensoryFeedback("release \(feedback.name)") }
    public static func selection(_ feedback: SelectionFeedback) -> SensoryFeedback { feedback == .default ? .selection : SensoryFeedback("selection \(feedback.name)") }
}

/// A view that hears a publisher.
public struct SubscriptionView<PublisherType: Publisher, Content: View>: View where PublisherType.Failure == Never {
    public var content: Content, publisher: PublisherType, action: (PublisherType.Output) -> Void
    public nonisolated init(content: Content, publisher: PublisherType, action: @escaping (PublisherType.Output) -> Void) { (self.content, self.publisher, self.action) = (content, publisher, action) }
    public var body: some View { content.onReceive(publisher, perform: action) }
}
