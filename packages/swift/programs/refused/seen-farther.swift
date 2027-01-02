// A declaration can't be seen farther than what it is written with.

private struct Hidden {}
fileprivate class Kept {}
struct Mine {}
public struct Shown {}
private protocol Secret {}
private typealias Short = Int

let a = Hidden() // refused: constant must be declared private or fileprivate because its type 'Hidden' uses a private type
private let b = Hidden()
fileprivate var c: [Hidden] = []
var d: [Hidden] = [] // refused: variable must be declared private or fileprivate because its type uses a private type
public var e = Mine() // refused: variable cannot be declared public because its type 'Mine' uses an internal type
public var f: Shown? = nil
internal let (g, h) = (1, Hidden()) // refused: constant cannot be declared internal because its type 'Hidden' uses a private type

func take(_ one: Hidden) {} // refused: function must be declared private or fileprivate because its parameter uses a private type
func give() -> Kept { Kept() } // refused: function must be declared private or fileprivate because its result uses a fileprivate type
public func both(_ one: Mine) -> Shown { Shown() } // refused: function cannot be declared public because its parameter uses an internal type
private func fine(_ one: Hidden) -> Kept { Kept() }
func inside() { let x = Hidden(); func f(_ y: Hidden) {}; f(x) }

public struct Box {
    var hidden: Hidden? // refused: property must be declared fileprivate because its type uses a private type
    var mine: Mine
    public var shown: Mine // refused: property cannot be declared public because its type uses an internal type
    private var own: Hidden?
    init(_ one: Hidden) { mine = Mine(); shown = mine } // refused: initializer must be declared fileprivate because its parameter uses a private type
    public subscript(one: Mine) -> Int { 1 } // refused: subscript cannot be declared public because its index uses an internal type
    subscript(one: Int) -> Hidden { Hidden() } // refused: subscript must be declared fileprivate because its element type uses a private type
}

class Lower: Kept {} // refused: class must be declared private or fileprivate because its superclass is fileprivate
public enum Choice {
    case one(Mine) // refused: enum case in a public enum uses an internal type
    case two(Shown)
}

protocol Wide: Secret {} // refused: protocol must be declared private or fileprivate because it refines a private protocol
struct Of<T: Secret> {} // refused: generic struct must be declared private or fileprivate because its generic parameter uses a private type
func whose<T>(_ t: T) where T: Secret {} // refused: global function must be declared private or fileprivate because its generic requirement uses a private type

typealias Long = [Hidden] // refused: type alias must be declared private or fileprivate because its underlying type uses a private type
typealias Fine = Short // refused: type alias must be declared private or fileprivate because its underlying type uses a private type

extension Hidden { func f() {}; var all: [Hidden] { [] } }
public extension Mine { func g() {} } // refused: extension of internal struct cannot be declared public
extension Shown { public func g(_ x: Hidden) {} } // refused: method cannot be declared public because its parameter uses a private type
