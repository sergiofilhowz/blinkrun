// What may only stand in a file, or only in some types: in another place it would not be there
protocol Made { associatedtype T = Int; init(); subscript(i: Int) -> Int { get }; static var all: Int { get } }
struct Empty {}
extension Made {
    public struct A<C> {} // refused: type 'A' cannot be nested in protocol extension of 'Made'
    extension Empty {} // refused: declaration is only valid at file scope
    enum B { case a } // refused: type 'B' cannot be nested in protocol extension of 'Made'
    protocol P {} // refused: protocol 'P' cannot be nested in protocol 'Made'
    associatedtype U // refused: associated types can only be defined in a protocol; define a type or introduce a 'typealias'
    var kept = 1 // refused: extensions must not contain stored properties
    static let one = 1 // refused: static stored properties not supported in protocol extensions
    static var all: Int { 1 }
    typealias Number = Int
    func f() {
        struct Local {} // refused: type 'Local' cannot be nested in generic function 'f()'
    }
}
protocol Asks {
    class Inner {} // refused: type 'Inner' cannot be nested in protocol 'Asks'
    var x: Int // refused: property in protocol must have explicit { get } or { get set } specifier
    let y: Int // refused: protocols cannot require properties to be immutable; declare read-only properties by using 'var'
    class func g() // refused: class methods are only allowed within classes; use 'static' to declare a requirement fulfilled by either
    deinit {} // refused: deinitializers may only be declared within a class, actor, or noncopyable type
}
struct S {
    import Foundation // refused: declaration is only valid at file scope
    infix operator +++ // refused: 'operator' may only be declared at file scope
    precedencegroup G {} // refused: declaration is only valid at file scope
#if true
    extension Empty {} // refused: declaration is only valid at file scope
#endif
    case a // refused: enum 'case' is not allowed outside of an enum
    deinit {} // refused: deinitializer cannot be declared in struct 'S' that conforms to 'Copyable'
    class var x: Int { 1 } // refused: class properties are only allowed within classes; use 'static' to declare a static property
    class func f() {} // refused: class methods are only allowed within classes; use 'static' to declare a static method
    static var y = 1
    protocol Inside {}
    struct Deep { extension Empty {} } // refused: declaration is only valid at file scope
}
struct Alone: ~Copyable { deinit {} }
struct G<T> {
    static var one = 1 // refused: static stored properties not supported in generic types
    static var two: Int { 1 }
    protocol P {} // refused: protocol 'P' cannot be nested in a generic context
    enum E { static let three = 3 } // refused: static stored properties not supported in generic types
}
extension G where T == Int { static let whole = 1 }
typealias Whole = G<Int>
extension Whole { static let half = 1; enum Under { static let near = 1 } }
extension G<String> { static let text = "" }
extension G { enum More { static let x = 1 } } // refused: static stored properties not supported in generic types
enum E {
    case a
    var x = 1 // refused: enums must not contain stored properties
    static let y = 2
}
extension E {
    case b // refused: enum 'case' is not allowed outside of an enum
    let z = 1, w = 2 // refused: extensions must not contain stored properties
    static let here = 1
    var got: Int { 1 }
}
class C {
    class var x = 1 // refused: class stored properties not supported in classes; did you mean 'static'?
    class var y: Int { 1 }
    static var z = 1
    deinit {}
}
extension C {
    deinit {} // refused: deinitializers may only be declared within a class, actor, or noncopyable type
    class func more() {}
}
actor Act { deinit {}; static let one = 1 }
func plain() {
    struct Local { static let x = 1 }
    protocol Near {}
    extension Empty {} // refused: declaration is only valid at file scope
    import Foundation // refused: declaration is only valid at file scope
    prefix operator --- // refused: 'operator' may only be declared at file scope
    _ = { struct Here {} }
}
func generic<T>(_ t: T) {
    struct Local {} // refused: type 'Local' cannot be nested in generic function 'generic'
    _ = { enum Here {} } // refused: type 'Here' cannot be nested in closure in generic context
}
static func lost() {} // refused: static methods may only be declared on a type
static let alone = 1 // refused: static properties may only be declared on a type
struct Every: Sequence { func makeIterator() -> IndexingIterator<[Int]> { [1].makeIterator() } }
extension Every.Iterator { func more() {} } // refused: extension of type 'Every.Iterator' (aka 'IndexingIterator<Array<Int>>') must be declared as an extension of 'IndexingIterator<Array<Int>>'
struct Told: Sequence { typealias Iterator = IndexingIterator<[Int]>; func makeIterator() -> Iterator { [1].makeIterator() } }
extension Told.Iterator { func less() {} }
