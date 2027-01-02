// What a type keeps once has nobody to give it its value later
struct S {
    static var a: Int // refused: 'static var' declaration requires an initializer expression or an explicitly stated getter
    static let b: String // refused: 'static let' declaration requires an initializer expression or an explicitly stated getter
    static let c: Int? // refused: 'static let' declaration requires an initializer expression or an explicitly stated getter
    static var d: Int?
    static var e: Int { 1 }
    static var f = 1
    static var g: Int! { didSet {} }
    var h: Int
}
protocol P { static var a: Int { get } }
var later: Int
later = 1
