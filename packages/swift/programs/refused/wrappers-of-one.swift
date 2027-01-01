// Property wrappers and macros like `State` are for one variable with a name, that keeps something
import SwiftUI
@propertyWrapper struct Twice { var wrappedValue: Int; init(wrappedValue: Int) { self.wrappedValue = wrappedValue } }
struct A { @State private var words = "", sel = 0 } // refused: '@State' can only be applied to a 'var' declaration with a simple name (from macro 'State ')
struct B {
    @State private // refused: '@State' can only be applied to a 'var' declaration with a simple name
    var words = "", // refused: accessor macro 'State()' can only apply to a single variable
        sel = 0 // refused: accessor macro 'State()' can only apply to a single variable
}
struct C { @State private var words = ""; @State private var sel = 0 }
struct D { @Twice var t = 1, u = 2 } // refused: property wrapper can only apply to a single variable
struct E { @Binding var t: Int, u: Int } // refused: property wrapper can only apply to a single variable
struct F { @AppStorage("k") var k = 1, l = 2 } // refused: property wrapper can only apply to a single variable
struct G { @FocusState var k: Bool, l: Bool } // refused: property wrapper can only apply to a single variable
struct H { @Twice let t = 1 } // refused: property wrapper can only be applied to a 'var'
struct I { @Twice var t: Int { 1 } } // refused: property wrapper cannot be applied to a computed property
func j() { @Twice var t = 1, u = 2; print(t, u) } // refused: property wrapper can only apply to a single variable
struct K { @Twice var t = 1; var u = 2, v = 3 }
@resultBuilder struct Made { static func buildBlock(_ x: Int...) -> [Int] { x } }
@globalActor actor Own { static let shared = Own() }
struct L { @Made var a: [Int] { 1; 2 }; @MainActor var b = 1, c = 2; @Own var d: Int { 1 }; @MainActor let e = 1 }
