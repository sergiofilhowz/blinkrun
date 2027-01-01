// ways: --language=6
// An attribute is one of the language, a type or a macro
@Shiny struct A {} // refused: unknown attribute 'Shiny'
@frozen public struct B { @usableFromInline var n = 1; @inlinable public init() {} }
struct C { @Loud var n: Int; var m = 1 } // refused: unknown attribute 'Loud'
let c = C(m: 2)
let d = #nothing(1) // refused: no macro named 'nothing'
@propertyWrapper struct Kept { var wrappedValue: Int }
struct D { @Kept var n: Int; @available(iOS 13, *) func f() {} }
let e = D(n: 1)
struct F { @Loud private var n: Int; var m = 1; mutating func g() { n = 2 } } // refused: unknown attribute 'Loud'
let f = F(m: 2)
