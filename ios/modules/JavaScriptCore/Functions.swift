import Foundation
import Native

/// A function of the program that scripts can call. What its parameters want of a value goes over with the call.
final class Function {
    /// What a script gives back where it has this
    let value: Any, kinds: [UInt8]
    /// Who gives the same object again gives the same function.
    let identity: AnyObject
    private let run: (inout Reply, JSContext, AnyObject?) throws -> Any?

    /// Nil for what is no function.
    static func of(_ value: Any) -> Function? {
        let block = value as? _BlockObject
        let function = block?.function ?? value
        guard let shape = Shape.of(type(of: function)) else {
            if "\(type(of: function))".contains(") -> ") { unready("a function with more than 16 parameters for JavaScript") }
            return nil
        }
        return Function(value, block, shape.kinds) { r, c, _ in try shape.call(function, &r, c) }
    }
    init(_ value: Any, _ identity: AnyObject?, _ kinds: [UInt8], _ run: @escaping (inout Reply, JSContext, AnyObject?) throws -> Any?) {
        (self.value, self.identity, self.kinds, self.run) = (value, identity ?? Mark(), kinds, run)
    }
    private final class Mark {}

    /// `this` is the object of the program that the script calls it on.
    func call(_ reply: inout Reply, _ context: JSContext, _ this: AnyObject?) -> Result<Any?, Wrong> {
        do { return .success(try run(&reply, context, this)) } catch { return .failure(error as! Wrong) }
    }
}

/// How a function of some type is called.
final class Shape {
    let kinds: [UInt8]
    let call: (Any, inout Reply, JSContext) throws -> Any?
    /// Its only argument, for who passes it on by himself
    let first: ((inout Reply, JSContext) throws -> Any?)?
    init(_ kinds: [UInt8], first: ((inout Reply, JSContext) throws -> Any?)? = nil, _ call: @escaping (Any, inout Reply, JSContext) throws -> Any?) {
        (self.kinds, self.first, self.call) = (kinds, first, call)
    }

    nonisolated(unsafe) private static var known: [ObjectIdentifier: Shape] = [:]
    private static let nobody = NSObject()
    static func of(_ type: Any.Type) -> Shape? {
        if let shape = known[ObjectIdentifier(type)] { return shape }
        guard let open = _opener(type, "JavaScriptCore", "_shape") else { return nil }
        let shape = open(nobody, nobody) as! Shape
        known[ObjectIdentifier(type)] = shape
        return shape
    }
}

/// An argument isn't what a parameter takes: a `TypeError` for the script.
struct Wrong: Error { let text: String }

// What a parameter wants: see packages/jscore/src/desk.kova.
private let value: UInt8 = 0, text: UInt8 = 1, number: UInt8 = 2, truth: UInt8 = 3, any: UInt8 = 4, list: UInt8 = 5, record: UInt8 = 6

protocol ListType {}
extension Array: ListType {}
protocol RecordType {}
extension Dictionary: RecordType {}
protocol MaybeType { static var inner: Any.Type { get }; var flat: Any? { get } }
extension Optional: MaybeType {
    static var inner: Any.Type { Wrapped.self }
    /// What is in there, whatever it is in
    var flat: Any? { if case .some(let it) = self { (it as? any MaybeType).map { $0.flat } ?? it } else { nil } }
}

private func kind(_ type: Any.Type) -> UInt8 {
    if let maybe = type as? any MaybeType.Type { return kind(maybe.inner) }
    if type == String.self || type == NSString.self { return text }
    if type == Bool.self { return truth }
    if type is any BinaryInteger.Type || type is any BinaryFloatingPoint.Type || type == NSNumber.self || type == Date.self || type == NSDate.self { return number }
    if type == JSValue.self || type == CGPoint.self || type == CGSize.self || type == CGRect.self || type == NSRange.self { return value }
    if type is any ListType.Type || type == NSArray.self { return list }
    if type is any RecordType.Type || type == NSDictionary.self { return record }
    return any
}

/// The next argument. The engine has written it in the form that `kind` asked for.
private func next<A>(_ kind: UInt8, _ r: inout Reply, _ c: JSContext) throws -> A {
    switch kind {
    case text: return fit(r.text())
    case truth: return fit(r.byte() != 0)
    case number: return fit(r.real(), A.self)
    case value:
        let v = r.value(c)
        if A.self == JSValue.self || A.self == JSValue?.self { return fit(v) }
        if A.self == CGPoint.self { return fit(v.toPoint()) }
        if A.self == CGSize.self { return fit(v.toSize()) }
        if A.self == CGRect.self { return fit(v.toRect()) }
        return fit(v.toRange())
    default:
        let found = r.tree(c.virtualMachine)
        if A.self == Any.self { return fit(found ?? NSNull()) }
        if A.self == Any?.self { return fit(found) }
        if let it = found as? A, !(found is NSNull) { return it }
        if (found == nil || found is NSNull), let none = (Any?.none as Any) as? A { return none }
        throw Wrong(text: "Argument does not match Objective-C Class")
    }
}
@inline(__always) private func fit<T, A>(_ x: T) -> A { T.self == A.self ? unsafeBitCast(x, to: A.self) : x as! A }

/// A number as C makes one type of another: what is too large ends where the type does, and less than 32 bits are the lowest of those.
private func fit<A>(_ x: Double, _ type: A.Type) -> A {
    if A.self == Double.self { return fit(x) }
    if A.self == Int.self { return fit(whole(x, Int.self)) }
    let inner: Any.Type = (A.self as? any MaybeType.Type)?.inner ?? A.self
    if inner == Date.self { return Date(timeIntervalSince1970: x / 1000) as! A }
    if inner == NSDate.self { return NSDate(timeIntervalSince1970: x / 1000) as! A }
    if inner == NSNumber.self { return NSNumber(value: x) as! A }
    if A.self == Int32.self { return fit(whole(x, Int32.self)) }
    if A.self == Int64.self { return fit(whole(x, Int64.self)) }
    if A.self == Float.self { return fit(Float(x)) }
    if A.self == CGFloat.self { return fit(CGFloat(x)) }
    if A.self == UInt.self { return fit(whole(x, UInt.self)) }
    if A.self == UInt64.self { return fit(whole(x, UInt64.self)) }
    if A.self == UInt32.self { return fit(whole(x, UInt32.self)) }
    if A.self == Int16.self { return fit(Int16(truncatingIfNeeded: whole(x, Int32.self))) }
    if A.self == Int8.self { return fit(Int8(truncatingIfNeeded: whole(x, Int32.self))) }
    if A.self == UInt16.self { return fit(UInt16(truncatingIfNeeded: whole(x, Int32.self))) }
    return fit(UInt8(truncatingIfNeeded: whole(x, Int32.self)))
}
private func whole<T: FixedWidthInteger>(_ x: Double, _ type: T.Type) -> T {
    if x.isNaN { return 0 }
    return T(exactly: x.rounded(.towardZero)) ?? (x < 0 ? T.min : T.max)
}

/// What a function gave: nothing is `undefined`.
@inline(__always) private func some<T>(_ x: T) -> Any? { T.self == Void.self ? nil : x }

// One for each number of parameters: the runner opens the one that fits with the types of a function, which only it knows.

func _shape0<Out>(_: Any, _: AnyObject) -> Any? {
    Shape([]) { f, _, _ in some((f as! () -> Out)()) }
}
func _shape1<A, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self)]
    return Shape(k, first: { r, c in try next(k[0], &r, c) as A }) { f, r, c in some(try (f as! (A) -> Out)(next(k[0], &r, c))) }
}
func _shape2<A, B, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B) -> Out)(next(k[0], &r, c), next(k[1], &r, c))) }
}
func _shape3<A, B, C, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c))) }
}
func _shape4<A, B, C, D, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c))) }
}
func _shape5<A, B, C, D, E, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c))) }
}
func _shape6<A, B, C, D, E, F, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c))) }
}
func _shape7<A, B, C, D, E, F, G, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c))) }
}
func _shape8<A, B, C, D, E, F, G, H, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c))) }
}
func _shape9<A, B, C, D, E, F, G, H, I, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c))) }
}
func _shape10<A, B, C, D, E, F, G, H, I, J, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c))) }
}
func _shape11<A, B, C, D, E, F, G, H, I, J, K, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c))) }
}
func _shape12<A, B, C, D, E, F, G, H, I, J, K, L, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self), kind(L.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K, L) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c), next(k[11], &r, c))) }
}
func _shape13<A, B, C, D, E, F, G, H, I, J, K, L, M, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self), kind(L.self), kind(M.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K, L, M) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c), next(k[11], &r, c), next(k[12], &r, c))) }
}
func _shape14<A, B, C, D, E, F, G, H, I, J, K, L, M, N, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self), kind(L.self), kind(M.self), kind(N.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K, L, M, N) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c), next(k[11], &r, c), next(k[12], &r, c), next(k[13], &r, c))) }
}
func _shape15<A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self), kind(L.self), kind(M.self), kind(N.self), kind(O.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K, L, M, N, O) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c), next(k[11], &r, c), next(k[12], &r, c), next(k[13], &r, c), next(k[14], &r, c))) }
}
func _shape16<A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Out>(_: Any, _: AnyObject) -> Any? {
    let k = [kind(A.self), kind(B.self), kind(C.self), kind(D.self), kind(E.self), kind(F.self), kind(G.self), kind(H.self), kind(I.self), kind(J.self), kind(K.self), kind(L.self), kind(M.self), kind(N.self), kind(O.self), kind(P.self)]
    return Shape(k) { f, r, c in some(try (f as! (A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P) -> Out)(next(k[0], &r, c), next(k[1], &r, c), next(k[2], &r, c), next(k[3], &r, c), next(k[4], &r, c), next(k[5], &r, c), next(k[6], &r, c), next(k[7], &r, c), next(k[8], &r, c), next(k[9], &r, c), next(k[10], &r, c), next(k[11], &r, c), next(k[12], &r, c), next(k[13], &r, c), next(k[14], &r, c), next(k[15], &r, c))) }
}
