@_spi(Modules) import UIKit

// What touches a screen besides a finger, and what there is of it on a phone: no pencil, no pointer, no hand that is seen. An app
// may name them all, and hears as much of them as it does there.

// MARK: Which touches make a gesture

/// A phone in a simulator has fingers, which touch directly.
public struct GestureInputKinds: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let directTouch = Self(rawValue: 1), indirectTouch = Self(rawValue: 2), pencil = Self(rawValue: 4), pointer = Self(rawValue: 8), all: Self = [.directTouch, .indirectTouch, .pencil, .pointer]
    func has(_ t: UITouch.TouchType) -> Bool { contains(t == .direct ? .directTouch : t == .indirect ? .indirectTouch : t == .pencil ? .pencil : .pointer) }
}
extension TapGesture { public nonisolated init(count: Int = 1, inputKinds: GestureInputKinds) { self.init(count: count); kinds = inputKinds } }
extension SpatialTapGesture { public nonisolated init(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds) { self.init(count: count, coordinateSpace: coordinateSpace); kinds = inputKinds } }
extension LongPressGesture { public nonisolated init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, inputKinds: GestureInputKinds) { self.init(minimumDuration: minimumDuration, maximumDistance: maximumDistance); kinds = inputKinds } }
extension DragGesture { public nonisolated init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds) { self.init(minimumDistance: minimumDistance, coordinateSpace: coordinateSpace); kinds = inputKinds } }
extension MagnifyGesture { public nonisolated init(minimumScaleDelta: CGFloat = 0.01, inputKinds: GestureInputKinds) { self.init(minimumScaleDelta: minimumScaleDelta); kinds = inputKinds } }
extension RotateGesture { public nonisolated init(minimumAngleDelta: Angle = .degrees(1), inputKinds: GestureInputKinds) { self.init(minimumAngleDelta: minimumAngleDelta); kinds = inputKinds } }
extension View {
    public nonisolated func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds, perform: @escaping (CGPoint) -> Void) -> some View { kept("onTapGesture", count, coordinateSpace, inputKinds, perform) }
    public nonisolated func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, inputKinds: GestureInputKinds, perform: @escaping () -> Void, onPressingChanged: ((Bool) -> Void)? = nil) -> some View { kept("onLongPressGesture", minimumDuration, maximumDistance, perform, onPressingChanged as Any, inputKinds) }
    // By its name a recognizer of UIKit's may find a gesture, to wait for it. None does here.
    public nonisolated func gesture<G: Gesture>(_ g: G, name: String, isEnabled: Bool = true) -> some View { gesture(g, isEnabled: isEnabled) }
    public nonisolated func highPriorityGesture<G: Gesture>(_ g: G, name: String, isEnabled: Bool = true) -> some View { highPriorityGesture(g, isEnabled: isEnabled) }
    public nonisolated func simultaneousGesture<G: Gesture>(_ g: G, name: String, isEnabled: Bool = true) -> some View { simultaneousGesture(g, isEnabled: isEnabled) }
}

// MARK: Every touch by itself

/// Where each finger on a view is.
public struct SpatialEventCollection: Collection, Equatable {
    public struct Event: Identifiable, Hashable {
        public struct ID: Hashable { let own: Int }
        public enum Kind: Hashable { case touch, pencil, pointer }
        public enum Phase: Hashable { case active, ended, cancelled }
        /// How a pencil is held
        public struct InputDevicePose: Hashable { public var altitude: Angle, azimuth: Angle }
        public var id: ID, timestamp: TimeInterval, kind: Kind, modifierKeys: EventModifiers = [], location: CGPoint, inputDevicePose: InputDevicePose?, phase: Phase
    }
    public struct Index: Comparable { let own: Int; public static func < (a: Self, b: Self) -> Bool { a.own < b.own } }
    public typealias Iterator = IndexingIterator<Self>
    var all: [Event]
    public var startIndex: Index { Index(own: 0) }
    public var endIndex: Index { Index(own: all.count) }
    public func index(after i: Index) -> Index { Index(own: i.own + 1) }
    public subscript(i: Index) -> Event { all[i.own] }
    public subscript(id: Event.ID) -> Event? { all.first { $0.id == id } }
}
nonisolated public struct SpatialEventGesture: BasicGesture {
    public typealias Value = SpatialEventCollection
    public let coordinateSpace: CoordinateSpace
    public nonisolated init(coordinateSpace: any CoordinateSpaceProtocol = .local) { self.coordinateSpace = coordinateSpace.coordinateSpace }
}

// MARK: A pencil

public struct PencilPreferredAction: Hashable, Sendable {
    let own: UIPencilPreferredAction
    public static let ignore = Self(own: .ignore), runSystemShortcut = Self(own: .runSystemShortcut), showColorPalette = Self(own: .showColorPalette), showContextualPalette = Self(own: .showContextualPalette), showInkAttributes = Self(own: .showInkAttributes), switchEraser = Self(own: .switchEraser), switchPrevious = Self(own: .switchPrevious)
}
extension EnvironmentValues {
    @MainActor public var preferredPencilDoubleTapAction: PencilPreferredAction { PencilPreferredAction(own: UIPencilInteraction.preferredTapAction) }
    @MainActor public var preferredPencilSqueezeAction: PencilPreferredAction { PencilPreferredAction(own: UIPencilInteraction.preferredSqueezeAction) }
}
public struct PencilHoverPose: Hashable, Sendable { public let location: CGPoint, anchor: UnitPoint, zDistance: CGFloat, altitude: Angle, azimuth: Angle, roll: Angle }
public struct PencilDoubleTapGestureValue: Hashable, Sendable { public let hoverPose: PencilHoverPose? }
public struct PencilSqueezeGestureValue: Hashable, Sendable { public let hoverPose: PencilHoverPose? }
public enum PencilSqueezeGesturePhase: Equatable, Sendable { case active(PencilSqueezeGestureValue), ended(PencilSqueezeGestureValue), failed }
extension View {
    public nonisolated func onPencilDoubleTap(perform: @escaping (PencilDoubleTapGestureValue) -> Void) -> some View { kept("onPencilDoubleTap", perform) }
    public nonisolated func onPencilSqueeze(perform: @escaping (PencilSqueezeGesturePhase) -> Void) -> some View { kept("onPencilSqueeze", perform) }
}

// MARK: A pointer over a view

/// How a view looks with a pointer over it: made of one of these, or of several.
@MainActor @preconcurrency public protocol CustomHoverEffect { associatedtype Body: CustomHoverEffect; typealias Content = EmptyHoverEffect; func body(content: Content) -> Body }
extension Never: CustomHoverEffect {}
extension ModifiedContent: CustomHoverEffect where Content: CustomHoverEffect, Modifier: CustomHoverEffect { public typealias Body = Never }
extension CustomHoverEffect where Body == Never { public func body(content: Content) -> Never { unready("the body of \(Self.self)") } }
public struct AutomaticHoverEffect: CustomHoverEffect { public typealias Body = Never; public nonisolated init() {} }
public struct EmptyHoverEffect: CustomHoverEffect { public typealias Body = Never; public nonisolated init() {} }
public struct HighlightHoverEffect: CustomHoverEffect { public typealias Body = Never; public nonisolated init() {} }
public struct LiftHoverEffect: CustomHoverEffect { public typealias Body = Never; public nonisolated init() {} }
public struct HoverEffect: CustomHoverEffect {
    public typealias Body = Never
    let own: any CustomHoverEffect
    public nonisolated init<E: CustomHoverEffect>(_ e: E) { own = e }
    public static var automatic: Self { Self(AutomaticHoverEffect()) }
    public static var highlight: Self { Self(HighlightHoverEffect()) }
    public static var lift: Self { Self(LiftHoverEffect()) }
}
extension CustomHoverEffect where Self == AutomaticHoverEffect { public nonisolated static var automatic: Self { Self() } }
extension CustomHoverEffect where Self == EmptyHoverEffect { public nonisolated static var empty: Self { Self() } }
extension CustomHoverEffect where Self == HighlightHoverEffect { public nonisolated static var highlight: Self { Self() } }
extension CustomHoverEffect where Self == LiftHoverEffect { public nonisolated static var lift: Self { Self() } }
extension CustomHoverEffect { public func hoverEffectDisabled(_ d: Bool = true) -> some CustomHoverEffect { d ? HoverEffect(EmptyHoverEffect()) : HoverEffect(self) } }
extension View {
    public nonisolated func defaultHoverEffect(_ e: HoverEffect?) -> some View { kept("defaultHoverEffect", e as Any) }
    @_disfavoredOverload public nonisolated func defaultHoverEffect(_ e: some CustomHoverEffect) -> some View { defaultHoverEffect(HoverEffect(e)) }
    @_disfavoredOverload public nonisolated func hoverEffect(_ e: some CustomHoverEffect = .automatic, isEnabled: Bool = true) -> some View { hoverEffect(HoverEffect(e), isEnabled: isEnabled) }
}
extension EnvironmentValues { public var isHoverEffectEnabled: Bool { get { told("hoverEffectDisabled") != true } set { self[told: "hoverEffectDisabled"] = newValue ? nil : [true] } } }

// MARK: A hand in the air, a crown, a look

/// Two fingers of the hand that wears a watch, tapped together
public struct HandGestureShortcut: Equatable, Sendable { let own: Int; public static let primaryAction = Self(own: 0) }
/// What a view scrolls by besides touches. An iPhone has none: each is another device's.
public struct ScrollInputKind: Equatable, Sendable { let own: Int }
public struct ScrollInputBehavior: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), enabled = Self(own: 1), disabled = Self(own: 2) }
extension View {
    public nonisolated func handGestureShortcut(_ s: HandGestureShortcut, isEnabled: Bool = true) -> some View { kept("handGestureShortcut", s, isEnabled) }
    public nonisolated func scrollInputBehavior(_ b: ScrollInputBehavior, for input: ScrollInputKind) -> some View { kept("scrollInputBehavior", b, input) }
    public nonisolated func webViewScrollInputBehavior(_ b: ScrollInputBehavior, for input: ScrollInputKind) -> some View { kept("webViewScrollInputBehavior", b, input) }
}

// MARK: What opens by itself under something that is carried

public struct SpringLoadingBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), enabled = Self(own: 1), disabled = Self(own: 2) }
extension View { public nonisolated func springLoadingBehavior(_ b: SpringLoadingBehavior) -> some View { kept("springLoadingBehavior", b) } }
extension EnvironmentValues { public var springLoadingBehavior: SpringLoadingBehavior { told("springLoadingBehavior") ?? .automatic } }
