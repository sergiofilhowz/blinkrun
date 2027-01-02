import Foundation

// A tree of things with names, and where each of them stands.

public protocol MDLObjectContainerComponent: MDLComponent, NSFastEnumeration {
    func add(_ o: MDLObject)
    func remove(_ o: MDLObject)
    func object(at i: Int) -> MDLObject
    var count: Int { get }
    var objects: [MDLObject] { get }
}
open class MDLObjectContainer: NSObject, MDLObjectContainerComponent, Sequence {
    public private(set) var objects: [MDLObject] = []
    fileprivate weak var owner: MDLObject?
    public override init() {}
    open func add(_ o: MDLObject) { o.parent = owner; objects.append(o) }
    open func remove(_ o: MDLObject) { if let i = objects.firstIndex(where: { $0 === o }) { objects[i].parent = nil; objects.remove(at: i) } }
    open func object(at i: Int) -> MDLObject { objects[i] }
    open var count: Int { objects.count }
    public func makeIterator() -> AnyIterator<Any> { var i = objects.makeIterator(); return AnyIterator { i.next() } }
}
open class MDLObject: NSObject, MDLNamed {
    open var name = "", hidden = false
    public internal(set) weak var parent: MDLObject?
    open var instance: MDLObject?
    private var parts: [(ObjectIdentifier, any MDLComponent)] = []
    private var standing: (any MDLTransformComponent)?
    private lazy var held: any MDLObjectContainerComponent = { let c = MDLObjectContainer(); c.owner = self; return c }()
    public override init() {}
    open var components: [any MDLComponent] { (standing.map { [$0] } ?? []) + parts.map(\.1) }
    open func setComponent(_ c: any MDLComponent, for p: Any.Type) {
        if let t = c as? any MDLTransformComponent { standing = t } else if let k = c as? any MDLObjectContainerComponent { held = k } else { parts.removeAll { $0.0 == ObjectIdentifier(p) }; parts.append((ObjectIdentifier(p), c)) }
    }
    open func componentConforming(to p: Any.Type) -> (any MDLComponent)? { parts.first { $0.0 == ObjectIdentifier(p) }?.1 }
    open var transform: (any MDLTransformComponent)? { get { standing } set { standing = newValue } }
    open var children: any MDLObjectContainerComponent { get { held } set { held = newValue; (newValue as? MDLObjectContainer)?.owner = self; for o in newValue.objects { o.parent = self } } }
    /// From the top, each name after a slash
    open var path: String { (parent?.path ?? "") + "/" + name }
    open func atPath(_ p: String) -> MDLObject { find(p) ?? self }
    func find(_ p: String) -> MDLObject? {
        let words = p.split(separator: "/").map(String.init)
        guard let first = words.first else { return nil }
        if first == name { return words.count == 1 ? self : children.objects.lazy.compactMap { $0.find(words.dropFirst().joined(separator: "/")) }.first }
        return nil
    }
    open func addChild(_ c: MDLObject) { held.add(c); c.parent = self }
    /// The space of its own and of all below it, where they stand at a time, seen from where it is itself
    open func boundingBox(atTime t: TimeInterval) -> MDLAxisAlignedBoundingBox { room(t).orZero }
    func room(_ t: TimeInterval) -> MDLAxisAlignedBoundingBox {
        var b = own
        for c in children.objects { b.take(c.room(t), c.transform?.at(t) ?? matrix_identity_float4x4) }
        return b
    }
    var own: MDLAxisAlignedBoundingBox { .nothing }
    open func enumerateChildObjects(of c: AnyClass, root: MDLObject, using f: (MDLObject, UnsafeMutablePointer<ObjCBool>) -> Void, stopPointer: UnsafeMutablePointer<ObjCBool>) {
        for o in root.children.objects {
            if stopPointer.pointee.boolValue { return }
            if o.isKind(of: c) { f(o, stopPointer) }
            enumerateChildObjects(of: c, root: o, using: f, stopPointer: stopPointer)
        }
    }
    func all(_ out: inout [MDLObject]) { out.append(self); for c in children.objects { c.all(&out) } }
}

// MARK: Where it stands

@objc public protocol MDLTransformComponent: MDLComponent {
    var matrix: matrix_float4x4 { get set }
    var resetsTransform: Bool { get set }
    var minimumTime: TimeInterval { get }
    var maximumTime: TimeInterval { get }
    var keyTimes: [NSNumber] { get }
    @objc optional func setLocalTransform(_ m: matrix_float4x4, forTime t: TimeInterval)
    @objc optional func setLocalTransform(_ m: matrix_float4x4)
    @objc optional func localTransform(atTime t: TimeInterval) -> matrix_float4x4
}
extension MDLTransformComponent {
    func at(_ t: TimeInterval) -> matrix_float4x4 { localTransform?(atTime: t) ?? matrix }
}
/// Values at times: straight between two of them, and before the first and after the last those
struct Keys<V> {
    var all: [(TimeInterval, V)] = []
    mutating func set(_ v: V, _ t: TimeInterval) { if let i = all.firstIndex(where: { $0.0 >= t }) { if all[i].0 == t { all[i].1 = v } else { all.insert((t, v), at: i) } } else { all.append((t, v)) } }
    func at(_ t: TimeInterval, straight: Bool = true, _ mix: (V, V, Double) -> V) -> V? {
        guard let first = all.first, let last = all.last else { return nil }
        if t <= first.0 { return first.1 }
        if t >= last.0 { return last.1 }
        let i = all.firstIndex { $0.0 > t }!, (a, b) = (all[i - 1], all[i])
        return straight ? mix(a.1, b.1, (t - a.0) / (b.0 - a.0)) : a.1
    }
}
open class MDLTransform: NSObject, MDLTransformComponent, NSCopying {
    private var moves = Keys<vector_float3>(), turns = Keys<vector_float3>(), slants = Keys<vector_float3>(), sizes = Keys<vector_float3>()
    open var resetsTransform = false
    public override init() {}
    public convenience init(identity: ()) { self.init() }
    public convenience init(transformComponent c: any MDLTransformComponent) { self.init(transformComponent: c, resetsTransform: c.resetsTransform) }
    public convenience init(transformComponent c: any MDLTransformComponent, resetsTransform: Bool) {
        self.init(matrix: c.matrix, resetsTransform: resetsTransform)
        if let t = c as? MDLTransform { (moves, turns, slants, sizes) = (t.moves, t.turns, t.slants, t.sizes) } else { for k in c.keyTimes { setMatrix(c.at(k.doubleValue), forTime: k.doubleValue) } }
    }
    public convenience init(matrix: matrix_float4x4) { self.init(matrix: matrix, resetsTransform: false) }
    public convenience init(matrix: matrix_float4x4, resetsTransform: Bool) { self.init(); self.matrix = matrix; self.resetsTransform = resetsTransform }
    open func copy(with zone: NSZone? = nil) -> Any { MDLTransform(transformComponent: self) }
    open func setIdentity() { (moves, turns, slants, sizes) = (Keys(), Keys(), Keys(), Keys()) }

    private static func mix(_ a: vector_float3, _ b: vector_float3, _ t: Double) -> vector_float3 { a + (b - a) * Float(t) }
    open func translation(atTime t: TimeInterval) -> vector_float3 { moves.at(t, Self.mix) ?? vector_float3() }
    open func rotation(atTime t: TimeInterval) -> vector_float3 { turns.at(t, Self.mix) ?? vector_float3() }
    open func shear(atTime t: TimeInterval) -> vector_float3 { slants.at(t, Self.mix) ?? vector_float3() }
    open func scale(atTime t: TimeInterval) -> vector_float3 { sizes.at(t, Self.mix) ?? vector_float3(1, 1, 1) }
    open func setTranslation(_ v: vector_float3, forTime t: TimeInterval) { moves.set(v, t) }
    open func setRotation(_ v: vector_float3, forTime t: TimeInterval) { turns.set(v, t) }
    open func setShear(_ v: vector_float3, forTime t: TimeInterval) { slants.set(v, t) }
    open func setScale(_ v: vector_float3, forTime t: TimeInterval) { sizes.set(v, t) }
    open var translation: vector_float3 { get { translation(atTime: 0) } set { moves = Keys(all: [(0, newValue)]) } }
    open var rotation: vector_float3 { get { rotation(atTime: 0) } set { turns = Keys(all: [(0, newValue)]) } }
    open var shear: vector_float3 { get { shear(atTime: 0) } set { slants = Keys(all: [(0, newValue)]) } }
    open var scale: vector_float3 { get { scale(atTime: 0) } set { sizes = Keys(all: [(0, newValue)]) } }

    /// Around x first, then y, then z
    static func turned(_ r: vector_float3) -> matrix_float4x4 { matrix_float4x4(simd_quatf(angle: r.z, axis: [0, 0, 1]) * simd_quatf(angle: r.y, axis: [0, 1, 0]) * simd_quatf(angle: r.x, axis: [1, 0, 0])) }
    open func rotationMatrix(atTime t: TimeInterval) -> matrix_float4x4 { Self.turned(rotation(atTime: t)) }
    open func localTransform(atTime t: TimeInterval) -> matrix_float4x4 {
        var m = rotationMatrix(atTime: t)
        let h = shear(atTime: t), s = scale(atTime: t)
        if h != vector_float3() { m = m * matrix_float4x4(SIMD4(1, 0, 0, 0), SIMD4(h.x, 1, 0, 0), SIMD4(h.y, h.z, 1, 0), SIMD4(0, 0, 0, 1)) }
        m = m * matrix_float4x4(diagonal: SIMD4(s.x, s.y, s.z, 1))
        m.columns.3 = SIMD4(translation(atTime: t), 1)
        return m
    }
    /// What it is made of: its columns are straightened one after the other
    open func setMatrix(_ m: matrix_float4x4, forTime t: TimeInterval) {
        func three(_ v: SIMD4<Float>) -> vector_float3 { vector_float3(v.x, v.y, v.z) }
        var x = three(m.columns.0), y = three(m.columns.1), z = three(m.columns.2), s = vector_float3(), h = vector_float3()
        s.x = simd_length(x); if s.x > 0 { x /= s.x }
        h.x = simd_dot(x, y); y -= x * h.x
        s.y = simd_length(y); if s.y > 0 { y /= s.y; h.x /= s.y }
        h.y = simd_dot(x, z); z -= x * h.y
        h.z = simd_dot(y, z); z -= y * h.z
        s.z = simd_length(z); if s.z > 0 { z /= s.z; h.y /= s.z; h.z /= s.z }
        if simd_dot(x, simd_cross(y, z)) < 0 { (s, x, y, z) = (-s, -x, -y, -z) }
        setTranslation(three(m.columns.3), forTime: t); setScale(s, forTime: t)
        setShear(simd_length(h) < 1e-6 ? vector_float3() : h, forTime: t)
        let up = asin(max(-1, min(1, -x.z)))
        setRotation(abs(x.z) < 0.999999 ? vector_float3(atan2(y.z, z.z), up, atan2(x.y, x.x)) : vector_float3(atan2(-z.y, y.y), up, 0), forTime: t)
        whole[t] = m
    }
    /// What was given stays as it was given.
    private var whole: [TimeInterval: matrix_float4x4] = [:]
    open var matrix: matrix_float4x4 { get { let m = localTransform(atTime: 0); if let w = whole[0], simd_almost_equal_elements(m, w, 1e-4) { return w }; return m } set { setIdentity(); whole = [:]; setMatrix(newValue, forTime: 0) } }
    open func setLocalTransform(_ m: matrix_float4x4, forTime t: TimeInterval) { setMatrix(m, forTime: t) }
    open func setLocalTransform(_ m: matrix_float4x4) { matrix = m }
    private var times: [TimeInterval] { Set(moves.all.map(\.0) + turns.all.map(\.0) + slants.all.map(\.0) + sizes.all.map(\.0)).sorted() }
    open var minimumTime: TimeInterval { times.first ?? 0 }
    open var maximumTime: TimeInterval { times.last ?? 0 }
    open var keyTimes: [NSNumber] { times.map { NSNumber(value: $0) } }
    /// From the top of its tree
    open class func globalTransform(with o: MDLObject, atTime t: TimeInterval) -> matrix_float4x4 {
        let m = o.transform?.at(t) ?? matrix_identity_float4x4
        guard let p = o.parent, o.transform?.resetsTransform != true else { return m }
        return globalTransform(with: p, atTime: t) * m
    }
    public class func localTransform(with o: MDLObject, atTime t: TimeInterval) -> matrix_float4x4 { o.transform?.at(t) ?? matrix_identity_float4x4 }
}

// MARK: Values that change with time

open class MDLAnimatedValue: NSObject, NSCopying {
    open var interpolation = MDLAnimatedValueInterpolation.linear
    fileprivate var keys = Keys<[Double]>()
    fileprivate let wide: Int
    fileprivate init(_ n: Int) { wide = n }
    public override init() { wide = 1 }
    open var precision: Int { 2 }
    open var timeSampleCount: Int { keys.all.count }
    open var minimumTime: TimeInterval { keys.all.first?.0 ?? 0 }
    open var maximumTime: TimeInterval { keys.all.last?.0 ?? 0 }
    open var keyTimes: [NSNumber] { keys.all.map { NSNumber(value: $0.0) } }
    open func isAnimated() -> Bool { keys.all.count > 1 }
    open func clear() { keys = Keys() }
    open func copy(with zone: NSZone? = nil) -> Any { let v = fresh(); (v.keys, v.interpolation) = (keys, interpolation); return v }
    fileprivate func fresh() -> MDLAnimatedValue { MDLAnimatedValue(wide) }
    fileprivate func put(_ v: [Double], _ t: TimeInterval) { keys.set(v, t) }
    fileprivate func get(_ t: TimeInterval) -> [Double] { keys.at(t, straight: interpolation == .linear) { a, b, u in zip(a, b).map { $0 + ($1 - $0) * u } } ?? [Double](repeating: 0, count: wide) }
}
open class MDLAnimatedScalar: MDLAnimatedValue {
    public override init() { super.init(1) }
    fileprivate override func fresh() -> MDLAnimatedValue { MDLAnimatedScalar() }
    open func setFloat(_ v: Float, atTime t: TimeInterval) { put([Double(v)], t) }
    open func setDouble(_ v: Double, atTime t: TimeInterval) { put([v], t) }
    open func float(atTime t: TimeInterval) -> Float { Float(get(t)[0]) }
    open func double(atTime t: TimeInterval) -> Double { get(t)[0] }
}
open class MDLAnimatedVector2: MDLAnimatedValue {
    public override init() { super.init(2) }
    fileprivate override func fresh() -> MDLAnimatedValue { MDLAnimatedVector2() }
    open func setFloat2(_ v: vector_float2, atTime t: TimeInterval) { put([Double(v.x), Double(v.y)], t) }
    open func setDouble2(_ v: vector_double2, atTime t: TimeInterval) { put([v.x, v.y], t) }
    open func float2(atTime t: TimeInterval) -> vector_float2 { let v = get(t); return vector_float2(Float(v[0]), Float(v[1])) }
    open func double2(atTime t: TimeInterval) -> vector_double2 { let v = get(t); return vector_double2(v[0], v[1]) }
}
open class MDLAnimatedVector3: MDLAnimatedValue {
    public override init() { super.init(3) }
    fileprivate override func fresh() -> MDLAnimatedValue { MDLAnimatedVector3() }
    open func setFloat3(_ v: vector_float3, atTime t: TimeInterval) { put([Double(v.x), Double(v.y), Double(v.z)], t) }
    open func setDouble3(_ v: vector_double3, atTime t: TimeInterval) { put([v.x, v.y, v.z], t) }
    open func float3(atTime t: TimeInterval) -> vector_float3 { let v = get(t); return vector_float3(Float(v[0]), Float(v[1]), Float(v[2])) }
    open func double3(atTime t: TimeInterval) -> vector_double3 { let v = get(t); return vector_double3(v[0], v[1], v[2]) }
}
open class MDLAnimatedVector4: MDLAnimatedValue {
    public override init() { super.init(4) }
    fileprivate override func fresh() -> MDLAnimatedValue { MDLAnimatedVector4() }
    open func setFloat4(_ v: vector_float4, atTime t: TimeInterval) { put([Double(v.x), Double(v.y), Double(v.z), Double(v.w)], t) }
    open func setDouble4(_ v: vector_double4, atTime t: TimeInterval) { put([v.x, v.y, v.z, v.w], t) }
    open func float4(atTime t: TimeInterval) -> vector_float4 { let v = get(t); return vector_float4(Float(v[0]), Float(v[1]), Float(v[2]), Float(v[3])) }
    open func double4(atTime t: TimeInterval) -> vector_double4 { let v = get(t); return vector_double4(v[0], v[1], v[2], v[3]) }
}
open class MDLAnimatedMatrix4x4: MDLAnimatedValue {
    public override init() { super.init(16) }
    fileprivate override func fresh() -> MDLAnimatedValue { MDLAnimatedMatrix4x4() }
    open func setFloat4x4(_ m: matrix_float4x4, atTime t: TimeInterval) { put((0..<16).map { Double(m[$0 / 4][$0 % 4]) }, t) }
    open func setDouble4x4(_ m: matrix_double4x4, atTime t: TimeInterval) { put((0..<16).map { m[$0 / 4][$0 % 4] }, t) }
    open func double4x4(atTime t: TimeInterval) -> matrix_double4x4 { let v = get(t); var m = matrix_double4x4(); for i in 0..<16 { m[i / 4][i % 4] = v[i] }; return m }
    open func float4x4(atTime t: TimeInterval) -> matrix_float4x4 { let v = get(t); var m = matrix_float4x4(); for i in 0..<16 { m[i / 4][i % 4] = Float(v[i]) }; return m }
}

// MARK: One step after the other

public protocol MDLTransformOp: NSObjectProtocol { var name: String { get }; func float4x4(atTime t: TimeInterval) -> matrix_float4x4; func double4x4(atTime t: TimeInterval) -> matrix_double4x4; func isInverseOp() -> Bool }
open class _TransformStep: NSObject, MDLTransformOp {
    public let name: String
    let back: Bool, value: MDLAnimatedValue, make: (TimeInterval) -> matrix_float4x4
    init(_ n: String, _ b: Bool, _ v: MDLAnimatedValue, _ m: @escaping (TimeInterval) -> matrix_float4x4) { (name, back, value, make) = (n, b, v, m) }
    open func float4x4(atTime t: TimeInterval) -> matrix_float4x4 { back ? make(t).inverse : make(t) }
    open func double4x4(atTime t: TimeInterval) -> matrix_double4x4 { let m = float4x4(atTime: t); return matrix_double4x4(SIMD4<Double>(m.columns.0), SIMD4<Double>(m.columns.1), SIMD4<Double>(m.columns.2), SIMD4<Double>(m.columns.3)) }
    open func isInverseOp() -> Bool { back }
}
open class MDLTransformRotateXOp: _TransformStep { open var animatedValue: MDLAnimatedScalar { value as! MDLAnimatedScalar } }
open class MDLTransformRotateYOp: _TransformStep { open var animatedValue: MDLAnimatedScalar { value as! MDLAnimatedScalar } }
open class MDLTransformRotateZOp: _TransformStep { open var animatedValue: MDLAnimatedScalar { value as! MDLAnimatedScalar } }
open class MDLTransformRotateOp: _TransformStep { open var animatedValue: MDLAnimatedVector3 { value as! MDLAnimatedVector3 } }
open class MDLTransformTranslateOp: _TransformStep { open var animatedValue: MDLAnimatedVector3 { value as! MDLAnimatedVector3 } }
open class MDLTransformScaleOp: _TransformStep { open var animatedValue: MDLAnimatedVector3 { value as! MDLAnimatedVector3 } }
open class MDLTransformMatrixOp: _TransformStep { open var animatedValue: MDLAnimatedMatrix4x4 { value as! MDLAnimatedMatrix4x4 } }
/// Its angles are in degrees, as in the files it is made for.
open class MDLTransformStack: NSObject, MDLTransformComponent, NSCopying {
    public private(set) var transformOps: [any MDLTransformOp] = []
    open var resetsTransform = false
    public override init() {}
    private func add<T: _TransformStep>(_ s: T) -> T { transformOps.append(s); return s }
    private static func turn(_ degrees: Float, _ axis: vector_float3) -> matrix_float4x4 { matrix_float4x4(simd_quatf(angle: degrees * .pi / 180, axis: axis)) }
    open func addTranslateOp(_ n: String, inverse b: Bool) -> MDLTransformTranslateOp { let v = MDLAnimatedVector3(); return add(MDLTransformTranslateOp(n, b, v) { var m = matrix_identity_float4x4; m.columns.3 = SIMD4(v.float3(atTime: $0), 1); return m }) }
    open func addRotateXOp(_ n: String, inverse b: Bool) -> MDLTransformRotateXOp { let v = MDLAnimatedScalar(); return add(MDLTransformRotateXOp(n, b, v) { Self.turn(v.float(atTime: $0), [1, 0, 0]) }) }
    open func addRotateYOp(_ n: String, inverse b: Bool) -> MDLTransformRotateYOp { let v = MDLAnimatedScalar(); return add(MDLTransformRotateYOp(n, b, v) { Self.turn(v.float(atTime: $0), [0, 1, 0]) }) }
    open func addRotateZOp(_ n: String, inverse b: Bool) -> MDLTransformRotateZOp { let v = MDLAnimatedScalar(); return add(MDLTransformRotateZOp(n, b, v) { Self.turn(v.float(atTime: $0), [0, 0, 1]) }) }
    open func addRotateOp(_ n: String, order: MDLTransformOpRotationOrder, inverse b: Bool) -> MDLTransformRotateOp {
        let v = MDLAnimatedVector3()
        return add(MDLTransformRotateOp(n, b, v) { t in
            let r = v.float3(atTime: t), x = Self.turn(r.x, [1, 0, 0]), y = Self.turn(r.y, [0, 1, 0]), z = Self.turn(r.z, [0, 0, 1])
            return switch order { case .XYZ: z * y * x; case .XZY: y * z * x; case .YXZ: z * x * y; case .YZX: x * z * y; case .ZXY: y * x * z; case .ZYX: x * y * z }
        })
    }
    open func addScaleOp(_ n: String, inverse b: Bool) -> MDLTransformScaleOp { let v = MDLAnimatedVector3(); return add(MDLTransformScaleOp(n, b, v) { matrix_float4x4(diagonal: SIMD4(v.float3(atTime: $0), 1)) }) }
    open func addMatrixOp(_ n: String, inverse b: Bool) -> MDLTransformMatrixOp { let v = MDLAnimatedMatrix4x4(); return add(MDLTransformMatrixOp(n, b, v) { v.float4x4(atTime: $0) }) }
    open func animatedValue(withName n: String) -> MDLAnimatedValue { transformOps.compactMap { $0 as? _TransformStep }.first { $0.name == n }?.value ?? MDLAnimatedValue() }
    open func float4x4(atTime t: TimeInterval) -> matrix_float4x4 { transformOps.reduce(matrix_identity_float4x4) { $0 * $1.float4x4(atTime: t) } }
    open func double4x4(atTime t: TimeInterval) -> matrix_double4x4 { transformOps.reduce(matrix_identity_double4x4) { $0 * $1.double4x4(atTime: t) } }
    open func localTransform(atTime t: TimeInterval) -> matrix_float4x4 { float4x4(atTime: t) }
    open var matrix: matrix_float4x4 { get { float4x4(atTime: 0) } set { transformOps = []; addMatrixOp("matrix", inverse: false).animatedValue.setFloat4x4(newValue, atTime: 0) } }
    private var values: [MDLAnimatedValue] { transformOps.compactMap { ($0 as? _TransformStep)?.value } }
    open func count() -> Int { transformOps.count }
    open var keyTimes: [NSNumber] { Set(values.flatMap { $0.keyTimes.map(\.doubleValue) }).sorted().map { NSNumber(value: $0) } }
    open var minimumTime: TimeInterval { keyTimes.first?.doubleValue ?? 0 }
    open var maximumTime: TimeInterval { keyTimes.last?.doubleValue ?? 0 }
    open func copy(with zone: NSZone? = nil) -> Any { let s = MDLTransformStack(); (s.transformOps, s.resetsTransform) = (transformOps, resetsTransform); return s }
}

// MARK: Eyes and lights

open class MDLCamera: MDLObject {
    open var projection = MDLCameraProjection.perspective
    open var nearVisibilityDistance: Float = 0.1, farVisibilityDistance: Float = 1000, worldToMetersConversionScale: Float = 1
    open var barrelDistortion: Float = 0, fisheyeDistortion: Float = 0, opticalVignetting: Float = 0, chromaticAberration: Float = 0
    open var focalLength: Float = 50, focusDistance: Float = 2.5, fStop: Float = 5.6, apertureBladeCount = 0, maximumCircleOfConfusion: Float = 0.05, shutterOpenInterval: TimeInterval = 0
    open var sensorVerticalAperture: Float = 24, sensorAspect: Float = 1.5, sensorEnlargement = vector_float2(1, 1), sensorShift = vector_float2(0, 0)
    open var flash = vector_float3(), exposureCompression = vector_float2(1, 0), exposure = vector_float3(1, 1, 1)
    /// In degrees, from what the lens and the film are
    open var fieldOfView: Float { get { 2 * atan(sensorVerticalAperture / (2 * focalLength)) * 180 / .pi } set { focalLength = sensorVerticalAperture / (2 * tan(newValue * .pi / 360)) } }
    open var projectionMatrix: matrix_float4x4 {
        let (n, f) = (nearVisibilityDistance, farVisibilityDistance)
        if projection == .orthographic { return matrix_float4x4(SIMD4(2 / (sensorVerticalAperture * sensorAspect), 0, 0, 0), SIMD4(0, 2 / sensorVerticalAperture, 0, 0), SIMD4(0, 0, -2 / (f - n), 0), SIMD4(0, 0, -(f + n) / (f - n), 1)) }
        let y = 1 / tan(fieldOfView * .pi / 360)
        return matrix_float4x4(SIMD4(y / sensorAspect, 0, 0, 0), SIMD4(0, y, 0, 0), SIMD4(0, 0, -(f + n) / (f - n), -1), SIMD4(0, 0, -2 * f * n / (f - n), 0))
    }
    /// Looks from where it stands, with what is above kept above
    open func look(at p: vector_float3) { look(at: p, from: (transform as? MDLTransform)?.translation ?? vector_float3()) }
    open func look(at p: vector_float3, from e: vector_float3) {
        let z = simd_normalize(e - p), up: vector_float3 = abs(z.y) > 0.9999 ? [0, 0, 1] : [0, 1, 0], x = simd_normalize(simd_cross(up, z)), y = simd_cross(z, x)
        transform = MDLTransform(matrix: matrix_float4x4(SIMD4(x, 0), SIMD4(y, 0), SIMD4(z, 0), SIMD4(e, 1)))
    }
    open func frameBoundingBox(_ b: MDLAxisAlignedBoundingBox, setNearAndFar: Bool) {
        let middle = (b.maxBounds + b.minBounds) / 2, r = simd_length(b.maxBounds - b.minBounds) / 2, far = r / tan(fieldOfView * .pi / 360)
        look(at: middle, from: middle + vector_float3(0, 0, far + r))
        if setNearAndFar { (nearVisibilityDistance, farVisibilityDistance) = (max(0.001, far), far + 2 * r) }
    }
    open func ray(to pixel: vector_int2, forViewPort size: vector_int2) -> vector_float3 {
        let y = tan(fieldOfView * .pi / 360), u = (Float(pixel.x) + 0.5) / Float(size.x) * 2 - 1, v = 1 - (Float(pixel.y) + 0.5) / Float(size.y) * 2
        let d = (transform?.matrix ?? matrix_identity_float4x4) * SIMD4(simd_normalize(vector_float3(u * y * Float(size.x) / Float(size.y), v * y, -1)), 0)
        return vector_float3(d.x, d.y, d.z)
    }
}
open class MDLLight: MDLObject {
    open var lightType = MDLLightType.unknown, colorSpace = CGColorSpace.linearSRGB as String
    open func irradiance(atPoint p: vector_float3) -> Unmanaged<CGColor> { irradiance(atPoint: p, colorSpace: CGColorSpace(name: CGColorSpace.linearSRGB)!) }
    open func irradiance(atPoint p: vector_float3, colorSpace: CGColorSpace) -> Unmanaged<CGColor> { unready("how much light of Model I/O comes to a place") }
}
open class MDLPhysicallyPlausibleLight: MDLLight {
    open var color: CGColor? = CGColor(red: 1, green: 1, blue: 1, alpha: 1), lumens: Float = 1000, innerConeAngle: Float = 360, outerConeAngle: Float = 360, attenuationStartDistance: Float = 0, attenuationEndDistance: Float = 0
    open func setColorByTemperature(_ t: Float) { unready("the colour of a light of Model I/O by its temperature") }
}
open class MDLAreaLight: MDLPhysicallyPlausibleLight { open var areaRadius: Float = 1, superEllipticPower = vector_float2(2, 2), aspect: Float = 1 }
open class MDLPhotometricLight: MDLPhysicallyPlausibleLight { public init?(iesProfile: URL) { unready("a light of Model I/O from measurements (IES)") } }
open class MDLLightProbe: MDLLight { public init(reflectiveTexture: MDLTexture?, irradianceTexture: MDLTexture?) { (self.reflectiveTexture, self.irradianceTexture) = (reflectiveTexture, irradianceTexture); super.init(); lightType = .probe }; public let reflectiveTexture: MDLTexture?, irradianceTexture: MDLTexture? }
/// Cubes instead of surfaces
open class MDLVoxelArray: MDLObject { public init(asset: MDLAsset, divisions: Int32, patchRadius: Float) { super.init(); unready("a body of little cubes (MDLVoxelArray)") } }
open class MDLSkeleton: MDLObject, NSCopying {
    public let jointPaths: [String], jointBindTransforms: MDLMatrix4x4Array, jointRestTransforms: MDLMatrix4x4Array
    public init(name: String, jointPaths p: [String]) { (jointPaths, jointBindTransforms, jointRestTransforms) = (p, MDLMatrix4x4Array(elementCount: p.count), MDLMatrix4x4Array(elementCount: p.count)); super.init(); self.name = name }
    public func copy(with zone: NSZone? = nil) -> Any { MDLSkeleton(name: name, jointPaths: jointPaths) }
}
open class MDLMatrix4x4Array: NSObject, NSCopying {
    open var float4x4Array: [matrix_float4x4]
    public init(elementCount n: Int) { float4x4Array = Array(repeating: matrix_identity_float4x4, count: n) }
    open var elementCount: Int { float4x4Array.count }
    open func clear() { float4x4Array = [] }
    open func copy(with zone: NSZone? = nil) -> Any { let a = MDLMatrix4x4Array(elementCount: 0); a.float4x4Array = float4x4Array; return a }
}
