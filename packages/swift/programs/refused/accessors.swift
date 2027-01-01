// Getters, setters and bodies where they don't belong, and where they are missing
struct A1 {
    var x: Int { set } // refused
}
struct A2 {
    var x: Int { get } // refused
}
struct A3 {
    var x: Int { get set } // refused
}
struct A4 {
    var x: Int { set {} } // refused
}
struct A5 { var x: Int { get { 1 } set } } // refused
struct A6 { var x: Int { get set { } } } // refused
class A7 { var x: Int { willSet } } // refused
protocol A8 { var x: Int { set } } // refused
protocol A9 { var x: Int { get set }; var y: Int { get } }
struct B1 { subscript(i: Int) -> Int { get } } // refused
struct B2 { subscript(i: Int) -> Int { set {} } } // refused
protocol B3 { var x: Int { get { 1 } } } // refused
protocol B4 { subscript(i: Int) -> Int { set } } // refused
func b5() { var x: Int { get }; var y: Int { set {} } } // refused
var b6: Int { get } // refused
protocol B8 { var x: Int } // refused
protocol B9 { var x: Int { get async throws }; static var y: Int { get set } }
struct C1 { var x: Int = 1 { get { 1 } } } // refused
struct C2 { var x: Int { get { 1 } get { 2 } } } // refused
struct C3 { var x: Int { get { 1 } willSet {} } } // refused
struct C4 { var x: Int = 1 { willSet {} didSet {} } }
struct C5 { var x: Int { didSet {} } }
struct C6 { let x: Int { 1 } } // refused
struct C7 { let x: Int { didSet {} } } // refused
struct C8 { var x: Int { set { _ = newValue } get { 1 } } }
struct C9 { subscript(i: Int) -> Int { willSet {} } } // refused
struct D1 { var x { 1 } } // refused
struct D2 { func f(); init() } // refused
protocol D3 { func f() {} } // refused
func d4() // refused
