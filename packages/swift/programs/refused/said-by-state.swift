// ways: --language=6
// What `@State`, a macro of Apple's, and property wrappers say of several variables, in the words of
// Apple's compiler
import SwiftUI
import SwiftData
import Observation

@propertyWrapper struct Twice { var wrappedValue: Int; init(wrappedValue: Int) { self.wrappedValue = wrappedValue } }
struct M01 { @State private var words = "", sel = 0 } // refused: '@State' can only be applied to a 'var' declaration with a simple name (from macro 'State ')
struct M02 { @State var (p, q) = (1, 2) } // refused: Expected an identifier for the property (from macro 'State ')
struct M03 { @State let a = 1 } // refused: '@State' can only be applied to a 'var' declaration (from macro 'State ')
struct M04 { @State var a: Int { 1 } }
struct M05 { @State var _: Int } // refused: property declaration does not bind any variables
struct M06 { @State var a: Int, b: Int; init() { a = 1; b = 2 } } // refused: '@State' can only be applied to a 'var' declaration with a simple name (from macro 'State ')
struct M07 { @Binding var x: Int, y: Int } // refused: property wrapper can only apply to a single variable
struct M08 { @AppStorage("k") var k = 1, l = 2 } // refused: property wrapper can only apply to a single variable
struct M09 { @FocusState var f: Bool, g: Bool } // refused: property wrapper can only apply to a single variable
struct M10 { @Environment(\.colorScheme) var c1, c2 } // refused: property wrapper can only apply to a single variable
struct M11 { @Twice var t = 1, u = 2 } // refused: property wrapper can only apply to a single variable
struct M12 { @Twice var (t, u) = (1, 2) } // refused: property wrapper can only apply to a single variable
struct M13 { @Twice let t = 1 } // refused: property wrapper can only be applied to a 'var'
struct M14 { @Twice var t: Int { 1 } } // refused: property wrapper cannot be applied to a computed property
struct M15 { @StateObject var a = Seen(), b = Seen() } // refused: property wrapper can only apply to a single variable
final class Seen: ObservableObject { @Published var a = 1, b = 2 } // refused: property wrapper can only apply to a single variable
func m16() { @Twice var t = 1, u = 2; print(t, u) } // refused: property wrapper can only apply to a single variable
func m17() { @State var t = 1, u = 2; print(t, u) } // refused: property wrapper can only apply to a single variable
@Twice var m18 = 1 // refused: property wrappers are not yet supported in top-level code
@State var m19 = 1
struct M20 { @Twice var t = 1 { didSet {} } }
struct M21 { @State var t = 1 { didSet {} } }
struct M22 { @Twice static var t = 1, u = 2 } // refused: property wrapper can only apply to a single variable
struct M23 { @State static var t = 1 }
struct M24 { @GestureState var a = 1, b = 2 } // refused: property wrapper can only apply to a single variable
struct M25 { @Namespace var a, b } // refused: property wrapper can only apply to a single variable
struct M26 { lazy var a = 1, b = 2 } // refused: 'lazy' cannot destructure an initializer
struct M27 { lazy var (a, b) = (1, 2) } // refused: 'lazy' cannot destructure an initializer
struct M28 { var a: Int { 1 }, b: Int { 2 } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct M29 { var (a, b): (Int, Int) { (1, 2) } } // refused: getter/setter can only be defined for a single variable
struct M30 { weak var a: Seen?, b: Seen? }
