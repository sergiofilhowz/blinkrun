@MainActor @preconcurrency public protocol Gesture<Value> { associatedtype Value; associatedtype Body: Gesture; @MainActor @preconcurrency var body: Body { get } }
extension Never: Gesture { public typealias Value = Never }
/// One that isn't there hears nothing and keeps nobody else from it.
extension Optional: Gesture where Wrapped: Gesture { public typealias Value = Wrapped.Value; public var body: Never { unready("the body of \(Self.self)") } }
nonisolated public protocol BasicGesture: Gesture where Body == Never {}
extension BasicGesture { public var body: Never { unready("the body of \(Self.self)") } }
public struct GestureMask: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let none: Self = [], gesture = Self(rawValue: 1), subviews = Self(rawValue: 2), all: Self = [.gesture, .subviews] }
@propertyWrapper public struct GestureState<Value>: DynamicProperty {
    var own: Cell<Value>
    let first: Value, reset: (Value, inout Transaction) -> Void
    public init(wrappedValue: Value) { first = wrappedValue; own = Cell(wrappedValue); reset = { _, _ in } }
    public init(initialValue: Value) { self.init(wrappedValue: initialValue) }
    public init(wrappedValue: Value, resetTransaction: Transaction) { self.init(wrappedValue: wrappedValue) { $1 = resetTransaction } }
    public init(initialValue: Value, resetTransaction: Transaction) { self.init(wrappedValue: initialValue, resetTransaction: resetTransaction) }
    public init(initialValue: Value, reset: @escaping (Value, inout Transaction) -> Void) { self.init(wrappedValue: initialValue, reset: reset) }
    public init(wrappedValue: Value, reset: @escaping (Value, inout Transaction) -> Void) { first = wrappedValue; own = Cell(wrappedValue); self.reset = reset }
    public var wrappedValue: Value { own.value }
    public var projectedValue: GestureState<Value> { self }
}
extension GestureState where Value: ExpressibleByNilLiteral { public init() { self.init(wrappedValue: nil) }; public init(resetTransaction: Transaction) { self.init(wrappedValue: nil, resetTransaction: resetTransaction) }; public init(reset: @escaping (Value, inout Transaction) -> Void) { self.init(wrappedValue: nil, reset: reset) } }

public struct TapGesture: BasicGesture, Sendable { public typealias Value = Void; public var count: Int; var kinds = GestureInputKinds.all; public nonisolated init(count: Int = 1) { self.count = count } }
public struct SpatialTapGesture: BasicGesture { public struct Value: Equatable, Sendable { public var location: CGPoint }; public var count: Int; var space: any CoordinateSpaceProtocol; public var coordinateSpace: CoordinateSpace { get { space.coordinateSpace } set { space = NamedCoordinateSpace(own: newValue) } }; var kinds = GestureInputKinds.all; public nonisolated init(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local) { (self.count, space) = (count, coordinateSpace) } }
public struct LongPressGesture: BasicGesture, Sendable { public typealias Value = Bool; public var minimumDuration: Double, maximumDistance: CGFloat; var kinds = GestureInputKinds.all; public nonisolated init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) { (self.minimumDuration, self.maximumDistance) = (minimumDuration, maximumDistance) } }
@MainActor @preconcurrency public struct DragGesture: BasicGesture {
    public struct Value: Equatable, Sendable {
        public var time: Date, location: CGPoint, startLocation: CGPoint, velocity: CGSize
        public var translation: CGSize { CGSize(width: location.x - startLocation.x, height: location.y - startLocation.y) }
        /// Where a finger would stop that lifts now, by the pull of a scroll.
        public var predictedEndLocation: CGPoint { CGPoint(x: location.x + velocity.width * 0.25, y: location.y + velocity.height * 0.25) }
        public var predictedEndTranslation: CGSize { CGSize(width: predictedEndLocation.x - startLocation.x, height: predictedEndLocation.y - startLocation.y) }
    }
    public var minimumDistance: CGFloat
    public var coordinateSpace: CoordinateSpace { get { space.coordinateSpace } set { space = NamedCoordinateSpace(own: newValue) } }
    var space: any CoordinateSpaceProtocol
    var kinds = GestureInputKinds.all
    public nonisolated init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local) { (self.minimumDistance, space) = (minimumDistance, coordinateSpace) }
    @_disfavoredOverload public nonisolated init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace) { (self.minimumDistance, space) = (minimumDistance, NamedCoordinateSpace(own: coordinateSpace)) }
}
public struct MagnifyGesture: BasicGesture { public struct Value: Equatable, Sendable { public var time: Date, magnification: CGFloat, velocity: CGFloat, startAnchor: UnitPoint, startLocation: CGPoint }; public var minimumScaleDelta: CGFloat; var kinds = GestureInputKinds.all; public nonisolated init(minimumScaleDelta: CGFloat = 0.01) { self.minimumScaleDelta = minimumScaleDelta } }
public struct MagnificationGesture: BasicGesture { public typealias Value = CGFloat; public var minimumScaleDelta: CGFloat; public nonisolated init(minimumScaleDelta: CGFloat = 0.01) { self.minimumScaleDelta = minimumScaleDelta } }
public struct RotateGesture: BasicGesture { public struct Value: Equatable, Sendable { public var time: Date, rotation: Angle, velocity: Angle, startAnchor: UnitPoint, startLocation: CGPoint }; public var minimumAngleDelta: Angle; var kinds = GestureInputKinds.all; public nonisolated init(minimumAngleDelta: Angle = .degrees(1)) { self.minimumAngleDelta = minimumAngleDelta } }
public struct RotationGesture: BasicGesture { public typealias Value = Angle; public var minimumAngleDelta: Angle; public nonisolated init(minimumAngleDelta: Angle = .degrees(1)) { self.minimumAngleDelta = minimumAngleDelta } }

/// A gesture with what it calls.
public struct Heard<G: Gesture>: BasicGesture { public typealias Value = G.Value; let own: G, name: String, call: Any }
public struct MappedGesture<G: Gesture, Value>: BasicGesture { let own: G, map: (G.Value) -> Value }
public struct GestureStateGesture<Base: Gesture, State>: BasicGesture { public typealias Value = Base.Value; public var base: Base, state: GestureState<State>, body: (Base.Value, inout State, inout Transaction) -> Void; public nonisolated init(base: Base, state: GestureState<State>, body: @escaping (Base.Value, inout State, inout Transaction) -> Void) { (self.base, self.state, self.body) = (base, state, body) } }
public struct SimultaneousGesture<First: Gesture, Second: Gesture>: BasicGesture { public struct Value { public var first: First.Value?, second: Second.Value? }; public var first: First, second: Second; public nonisolated init(_ a: First, _ b: Second) { (first, second) = (a, b) } }
public struct SequenceGesture<First: Gesture, Second: Gesture>: BasicGesture { public enum Value { case first(First.Value), second(First.Value, Second.Value?) }; public var first: First, second: Second; public nonisolated init(_ a: First, _ b: Second) { (first, second) = (a, b) } }
extension SequenceGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
extension ExclusiveGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
extension SimultaneousGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
extension SimultaneousGesture.Value: Hashable where First.Value: Hashable, Second.Value: Hashable {}
public struct ExclusiveGesture<First: Gesture, Second: Gesture>: BasicGesture { public enum Value { case first(First.Value), second(Second.Value) }; public var first: First, second: Second; public nonisolated init(_ a: First, _ b: Second) { (first, second) = (a, b) } }
extension Gesture {
    public nonisolated func onChanged(_ f: @escaping (Value) -> Void) -> Heard<Self> where Value: Equatable { Heard(own: self, name: "onChanged", call: f) }
    public nonisolated func onEnded(_ f: @escaping (Value) -> Void) -> Heard<Self> { Heard(own: self, name: "onEnded", call: f) }
    public nonisolated func map<T>(_ f: @escaping (Value) -> T) -> MappedGesture<Self, T> { MappedGesture(own: self, map: f) }
    public nonisolated func updating<S>(_ s: GestureState<S>, body: @escaping (Value, inout S, inout Transaction) -> Void) -> GestureStateGesture<Self, S> { GestureStateGesture(base: self, state: s, body: body) }
    public nonisolated func simultaneously<G: Gesture>(with g: G) -> SimultaneousGesture<Self, G> { SimultaneousGesture(self, g) }
    public nonisolated func sequenced<G: Gesture>(before g: G) -> SequenceGesture<Self, G> { SequenceGesture(self, g) }
    public nonisolated func exclusively<G: Gesture>(before g: G) -> ExclusiveGesture<Self, G> { ExclusiveGesture(self, g) }
    public nonisolated func modifiers(_ m: EventModifiers) -> Heard<Self> { Heard(own: self, name: "modifiers", call: m) }
}
/// A gesture that is one only if something is where the finger lands, e.g. an entity of RealityKit's: `aim` looks for it at a place of the window.
@_spi(Modules) public struct AimedGesture<G: Gesture, Value>: BasicGesture {
    let own: G, aim: @MainActor (CGPoint) -> Any?, join: @MainActor (G.Value, Any, _ inWindow: @escaping @MainActor (CGPoint, CoordinateSpace) -> CGPoint) -> Value
    public nonisolated init(_ g: G, aim: @escaping @MainActor (CGPoint) -> Any?, join: @escaping @MainActor (G.Value, Any, @escaping @MainActor (CGPoint, CoordinateSpace) -> CGPoint) -> Value) { (own, self.aim, self.join) = (g, aim, join) }
}
public struct AnyGesture<Value>: BasicGesture { let own: Any; public nonisolated init<G: Gesture>(_ g: G) where G.Value == Value { own = g } }

public struct EventModifiers: OptionSet, Sendable, Hashable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let capsLock = Self(rawValue: 1), shift = Self(rawValue: 2), control = Self(rawValue: 4), option = Self(rawValue: 8), command = Self(rawValue: 16), numericPad = Self(rawValue: 32), all = Self(rawValue: 63) }
public struct KeyEquivalent: Hashable, ExpressibleByExtendedGraphemeClusterLiteral, Sendable {
    public var character: Character
    public init(_ c: Character) { character = c }
    public init(extendedGraphemeClusterLiteral c: Character) { character = c }
    public static let upArrow = Self("\u{F700}"), downArrow = Self("\u{F701}"), leftArrow = Self("\u{F702}"), rightArrow = Self("\u{F703}"), escape = Self("\u{1B}"), delete = Self("\u{8}"), deleteForward = Self("\u{F728}"), home = Self("\u{F729}"), end = Self("\u{F72B}"), pageUp = Self("\u{F72C}"), pageDown = Self("\u{F72D}"), clear = Self("\u{F739}"), tab = Self("\t"), space = Self(" "), `return` = Self("\r")
}
public struct KeyboardShortcut: Hashable, Sendable { public enum Localization: Hashable, Sendable { case automatic, withoutMirroring, custom }; public var key: KeyEquivalent, modifiers: EventModifiers, localization = Localization.automatic; public init(_ k: KeyEquivalent, modifiers: EventModifiers = .command, localization: Localization = .automatic) { (key, self.modifiers, self.localization) = (k, modifiers, localization) }; public static let defaultAction = Self(.return, modifiers: []), cancelAction = Self(.escape, modifiers: []) }
extension KeyPress: CustomDebugStringConvertible { public var debugDescription: String { "KeyPress(phase: \(phase), key: \(key), characters: \(characters.debugDescription), modifiers: \(modifiers))" } }
extension KeyPress.Phases: CustomDebugStringConvertible { public var debugDescription: String { self == .all ? ".all" : isOne ? String(one.dropFirst().dropLast()) : one }
    private var isOne: Bool { rawValue.nonzeroBitCount == 1 }
    private var one: String { told([(".down", .down), (".repeat", .repeat), (".up", .up)], of: self) }
 }
public struct KeyPress: Sendable { public struct Phases: OptionSet, Sendable, Hashable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let down = Self(rawValue: 1), `repeat` = Self(rawValue: 2), up = Self(rawValue: 4), all: Self = [.down, .repeat, .up] }; public enum Result: Sendable { case handled, ignored }; public let phase: Phases, key: KeyEquivalent, characters: String, modifiers: EventModifiers }
public enum HoverPhase: Equatable, Sendable { case active(CGPoint), ended }
public struct DefaultFocusEvaluationPriority: Sendable { let own: Int; public static let automatic = Self(own: 0), userInitiated = Self(own: 1) }
public struct FocusInteractions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let activate = Self(rawValue: 1), edit = Self(rawValue: 2), automatic: Self = [.activate, .edit] }

extension View {
    public nonisolated func gesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { kept("gesture", g, including) }
    public nonisolated func gesture<G: Gesture>(_ g: G, isEnabled: Bool) -> some View { kept("gesture", g, isEnabled) }
    public nonisolated func gesture<G: UIGestureRecognizerRepresentable>(_ g: G) -> some View { kept("recognizer", Recognizing(g)) }
    public nonisolated func highPriorityGesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { kept("highPriorityGesture", g, including) }
    public nonisolated func highPriorityGesture<G: Gesture>(_ g: G, isEnabled: Bool) -> some View { kept("highPriorityGesture", g, isEnabled) }
    public nonisolated func simultaneousGesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { kept("simultaneousGesture", g, including) }
    public nonisolated func simultaneousGesture<G: Gesture>(_ g: G, isEnabled: Bool) -> some View { kept("simultaneousGesture", g, isEnabled) }
    public nonisolated func onTapGesture(count: Int = 1, perform: @escaping () -> Void) -> some View { kept("onTapGesture", count, perform) }
    public nonisolated func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, perform: @escaping (CGPoint) -> Void) -> some View { kept("onTapGesture", count, coordinateSpace, perform) }
    public nonisolated func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, perform: @escaping () -> Void, onPressingChanged: ((Bool) -> Void)? = nil) -> some View { kept("onLongPressGesture", minimumDuration, maximumDistance, perform, onPressingChanged as Any) }
    public nonisolated func onHover(perform: @escaping (Bool) -> Void) -> some View { kept("onHover", perform) }
    public nonisolated func onContinuousHover(coordinateSpace: some CoordinateSpaceProtocol = .local, perform: @escaping (HoverPhase) -> Void) -> some View { kept("onContinuousHover", coordinateSpace, perform) }
    public nonisolated func hoverEffect(_ e: HoverEffect = .automatic, isEnabled: Bool = true) -> some View { kept("hoverEffect", e, isEnabled) }
    public nonisolated func hoverEffectDisabled(_ d: Bool = true) -> some View { kept("hoverEffectDisabled", d) }
    public nonisolated func onKeyPress(_ k: KeyEquivalent, action: @escaping () -> KeyPress.Result) -> some View { kept("onKeyPress", k, action) }
    public nonisolated func onKeyPress(_ k: KeyEquivalent, phases: KeyPress.Phases, action: @escaping (KeyPress) -> KeyPress.Result) -> some View { kept("onKeyPress", k, phases, action) }
    public nonisolated func onKeyPress(keys: Set<KeyEquivalent>, phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View { kept("onKeyPress", keys, phases, action) }
    public nonisolated func onKeyPress(characters: CharacterSet, phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View { kept("onKeyPress", characters, phases, action) }
    public nonisolated func onKeyPress(phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View { kept("onKeyPress", phases, action) }
    public nonisolated func keyboardShortcut(_ k: KeyEquivalent, modifiers: EventModifiers = .command) -> some View { kept("keyboardShortcut", KeyboardShortcut(k, modifiers: modifiers)) }
    public nonisolated func keyboardShortcut(_ k: KeyEquivalent, modifiers: EventModifiers = .command, localization: KeyboardShortcut.Localization) -> some View { kept("keyboardShortcut", KeyboardShortcut(k, modifiers: modifiers, localization: localization)) }
    public nonisolated func keyboardShortcut(_ s: KeyboardShortcut) -> some View { kept("keyboardShortcut", s) }
    public nonisolated func keyboardShortcut(_ s: KeyboardShortcut?) -> some View { kept("keyboardShortcut", s as Any) }
    public nonisolated func focusable(_ on: Bool = true) -> some View { kept("focusable", on) }
    public nonisolated func focusable(_ on: Bool = true, interactions: FocusInteractions) -> some View { kept("focusable", on, interactions) }
    public nonisolated func focusEffectDisabled(_ d: Bool = true) -> some View { kept("focusEffectDisabled", d) }
    public nonisolated func focused<V: Hashable>(_ b: FocusState<V>.Binding, equals: V) -> some View { kept("focused", Focuses(b, equals)) }
    public nonisolated func focused(_ b: FocusState<Bool>.Binding) -> some View { kept("focused", Focuses(b, true)) }
    public nonisolated func containerValue<V>(_ path: WritableKeyPath<ContainerValues, V>, _ v: V) -> some View { kept("containerValue", SaidOfItself(path: path, value: v)) }
    /// Where the focus goes when it is moved by a remote control or the like. On an iPhone nothing gets it by this, neither when a
    /// view comes nor later, whatever the priority: a field has to be asked for.
    public nonisolated func defaultFocus<V: Hashable>(_ b: FocusState<V>.Binding, _ v: V, priority: DefaultFocusEvaluationPriority = .automatic) -> some View { kept("defaultFocus", b, v) }
    public nonisolated func focusSection() -> some View { kept("focusSection") }
    public nonisolated func focusScope(_ n: Namespace.ID) -> some View { kept("focusScope", n) }
    public nonisolated func defersSystemGestures(on: Edge.Set) -> some View { kept("defersSystemGestures", on) }
}
