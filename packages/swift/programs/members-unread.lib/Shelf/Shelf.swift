import Foundation

// Nobody names what these have: it counts all the same.
public protocol Stacks { func height() -> Int }
public protocol Counts { associatedtype One; func each(_ n: Int) -> One }
public protocol Greets { var name: String { get } }

public struct Crate {
    public var wide = 2
    public init() {}
}
extension Crate: Stacks {
    public func height() -> Int { wide * 3 }
}
extension Greets {
    public func greets() -> String { "hello \(name)" }
}
public struct Guest: Greets {
    public let name: String
    public init(_ n: String) { name = n }
}
// What `One` is only the function says.
public struct Letters: Counts {
    public init() {}
    public func each(_ n: Int) -> String { String(repeating: "x", count: n) }
}
public func first<C: Counts>(_ c: C) -> C.One { c.each(3) }

public struct Box<Element> {
    public var all: [Element]
    public init(_ a: [Element]) { all = a }
}
extension Box: Equatable where Element: Equatable {
    public static func == (a: Box, b: Box) -> Bool { a.all.count == b.all.count }
}
extension Box: Sequence {
    public func makeIterator() -> IndexingIterator<[Element]> { all.makeIterator() }
}

public func usual() -> Int { 7 }
public struct Packs {
    public init() {}
    public func pack(_ n: Int = usual(), by other: Int = Packs.most) -> Int { n * other }
    public static let most = 6
}

public class Base {
    public init() {}
    public func says() -> String { "base" }
    public var tone: Int { 1 }
    public subscript(n: Int) -> Int { n }
}
final class Derived: Base {
    override func says() -> String { "derived" }
    override var tone: Int { 2 }
    override subscript(n: Int) -> Int { n * 10 }
}
// Who overrides is in the body of a function of a type that nobody opens.
struct Hides {
    func make() -> Base {
        final class Local: Base { override func says() -> String { "local" } }
        return Local()
    }
}
public func someone(_ n: Int) -> Base { n == 0 ? Base() : n == 1 ? Derived() : Hides().make() }

public enum Season: String, CaseIterable { case spring, summer = "hot", autumn }
public enum Shape: Hashable { case dot, line(Int), area(wide: Int, high: Int) }
public enum Plain { case one, two }
public struct Sheet: Codable, Hashable {
    public var title = "a", pages = [1, 2]
    public init() {}
}

@propertyWrapper public struct Doubled {
    private var n: Int
    public init(wrappedValue: Int) { n = wrappedValue * 2 }
    public var wrappedValue: Int { get { n } set { n = newValue * 2 } }
    public var projectedValue: String { "twice" }
}
public struct Dials {
    @Doubled public static var shared = 4
    @Doubled public var own = 5
    public init() {}
}
@resultBuilder public struct Lines {
    public static func buildBlock(_ all: String...) -> String { all.joined(separator: "|") }
}
@dynamicMemberLookup public struct Loose {
    public init() {}
    public subscript(dynamicMember n: String) -> String { "no \(n)" }
}
public struct Calls {
    public init() {}
    public func callAsFunction(_ n: Int) -> Int { n + 1 }
}
public struct Turn {
    public var by: Double
    public init(by: Double) { self.by = by }
    public static let full = Turn(by: 360)
    public static func * (n: Double, t: Turn) -> Turn { Turn(by: n * t.by) }
}
public struct Near { let at: Int; public init(_ n: Int) { at = n } }
public func ~= (a: Near, n: Int) -> Bool { abs(a.at - n) < 3 }

public struct Kept: CustomStringConvertible, ExpressibleByIntegerLiteral {
    public let n: Int
    public init(integerLiteral n: Int) { self.n = n }
    public var description: String { "kept \(n)" }
}

public final class Lamp: NSObject {
    @objc public dynamic var lit = 0
    @objc public func flip() { lit += 1 }
    @objc public func dims(_ by: NSNumber) -> NSNumber { NSNumber(value: lit - by.intValue) }
    public override var description: String { "a lamp" }
    public override func isEqual(_ o: Any?) -> Bool { (o as? Lamp)?.lit == lit }
    public override var hash: Int { lit }
    deinit { Lamp.gone += 1 }
    nonisolated(unsafe) static var gone = 0
}
public func lampsGone() -> Int { Lamp.gone }
open class Panel: NSObject {
    open func opens() -> String { "closed" }
    public func tells() -> String { opens() }
}
// An extension may say what is another in a class.
public class Wall: NSObject { @objc public dynamic func tint() -> String { "white" } }
final class Side: Wall { enum Kind { case left } }
extension Side { override func tint() -> String { "red" } }
final class Top: Wall {}
extension Top { @objc(tint) override func tint() -> String { "blue" } }
public func wall(_ n: Int) -> Wall { n == 0 ? Wall() : n == 1 ? Side() : Top() }
// Words that begin a type elsewhere are names here, and one that is a type is found.
public struct Words {
    public init() {}
    public enum Inner { case deep }
    public typealias Name = String
    public func tells(protocol actor: Int, struct: Name = "s") -> String { "\(actor)\(`struct`)" }
    /* struct Wrong {} */
    public let text = "enum Wrong {"
}
