protocol Arg { init?(argument: String) }
extension RawRepresentable where Self: Arg, RawValue: Arg {
    init?(argument: String) { if let v = RawValue(argument: argument) { self.init(rawValue: v) } else { return nil } }
}
extension LosslessStringConvertible where Self: Arg { init?(argument: String) { self.init(argument) } }
extension LosslessStringConvertible where Self: Arg & RawRepresentable, RawValue: Arg { init?(argument: String) { self.init(argument) } }
extension Int: Arg {}
enum Level: Int, Arg { case one = 1, two }
struct Both: RawRepresentable, LosslessStringConvertible, Arg {
    var rawValue: Int
    init(rawValue: Int) { self.rawValue = rawValue }
    init?(_ s: String) { guard let n = Int(s) else { return nil }; rawValue = n * 10 }
    var description: String { "both \(rawValue)" }
}
extension Both: Swift
    .ExpressibleByIntegerLiteral {
    init(integerLiteral n: Int) { rawValue = n }
}
print(Level(argument: "2")!, Int(argument: "5")!, Both(argument: "7")!, 3 as Both, Level(argument: "x") as Any)
let n = 4 as Int
print(n)
