// A package's own `append` for bytes, beside what a result builder's `for` and an initialiser with a list do by themselves
struct Name: Equatable { var parts: [String]; init(_ p: [String] = []) { parts = p } }
extension Name: RandomAccessCollection { var startIndex: Int { 0 }; var endIndex: Int { parts.count }; subscript(i: Int) -> String { parts[i] } }
protocol Makes { func make() throws -> String }
struct A: Makes { var x: String; init(_ x: String) { self.x = x }; func make() throws -> String { "a" + x } }
struct B: Makes { var x: String; init(_ x: String) { self.x = x }; func make() throws -> String { "b" + x } }
@resultBuilder struct Build {
    static func buildExpression<E: Makes>(_ e: E) -> Result<Name, any Error> { Result { try Name([e.make()]) } }
    static func buildBlock(_ c: Result<Name, any Error>...) -> Result<Name, any Error> { Result { Name(try c.flatMap { try $0.get() }) } }
    static func buildOptional(_ c: Result<Name, any Error>?) -> Result<Name, any Error> { c ?? .success(Name()) }
    static func buildEither(first c: Result<Name, any Error>) -> Result<Name, any Error> { c }
    static func buildEither(second c: Result<Name, any Error>) -> Result<Name, any Error> { c }
    static func buildArray(_ c: [Result<Name, any Error>]) -> Result<Name, any Error> { Result { Name(try c.flatMap { try $0.get() }) } }
}
extension Name { init(@Build _ b: () throws -> Result<Name, any Error>) throws { self = try b().get() } }
let x = 1
let n = try Name {
    A("1")
    if x == 1 { B("3") }
    if x == 2 { A("4") } else { B("5") }
    for i in 7..<10 { A("\(i)") }
}
print(n.parts)
struct Time { var y = 1 }
extension Array where Element == UInt8 { mutating func append(_ t: Time) { precondition(t.y > 5); append(UInt8(t.y)) } }
extension AnyHashable { init<T: Collection>(_ t: T) { self = "wrong" } }
var b: [UInt8] = []; b.append(Time(y: 7)); print(b)
let h: AnyHashable = [1, 2]; print(h)
