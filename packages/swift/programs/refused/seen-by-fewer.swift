// What may be used is not always there to be changed or refined: `public` isn't `open`, and who is asked
// by a protocol has to be seen by all who see that it conforms.
import Shelf

class A: Closed {} // refused: cannot inherit from non-open class 'Closed' outside of its defining module

class B: Opened {
    override func name() -> String { "b" }
    override func kept() {} // refused: overriding non-open instance method outside of its defining module
    override var size: Int { get { 1 } set {} }
    func hidden() {}
}

public class C: Opened {
    override func name() -> String { "c" } // refused: overriding instance method must be as accessible as its enclosing type
    override public var size: Int { get { 1 } set {} }
}

public struct D: Asked {
    func answer() -> Int { 1 } // refused: method 'answer()' must be declared public because it matches a requirement in public protocol 'Asked'
    public private(set) var size = 1
}

struct E: Asked {
    private func answer() -> Int { 1 } // refused: method 'answer()' must be as accessible as its enclosing type because it matches a requirement in protocol 'Asked'
    fileprivate var size: Int { 1 } // refused: property 'size' must be as accessible as its enclosing type because it matches a requirement in protocol 'Asked'
}

private struct F: Asked {
    func answer() -> Int { 1 }
    fileprivate var size: Int { 1 }
}

protocol Made { associatedtype Part; init(); func part() -> Part }

struct G: Made {
    private typealias Part = Int // refused: type alias 'Part' must be declared internal because it matches a requirement in internal protocol 'Made'
    private init() {} // refused: initializer 'init()' must be declared internal because it matches a requirement in internal protocol 'Made'
    func part() -> Int { 1 }
}

open class H {
    public init() {}
    required init(x: Int) {} // refused: 'required' initializer must be accessible wherever class 'H' can be subclassed
}
