// The list of what a `for` of a builder makes is none of a program's own `append`.
struct Stamp { var hour: Int }
extension Array where Element == UInt8 {
    mutating func append(_ s: Stamp) { append(UInt8(s.hour)); append(58) }
}
@resultBuilder struct Lines {
    static func buildBlock(_ all: [String]...) -> [String] { all.flatMap { $0 } }
    static func buildExpression(_ s: String) -> [String] { [s] }
    static func buildArray(_ all: [[String]]) -> [String] { all.flatMap { $0 } }
}
func lines(@Lines _ f: () -> [String]) -> [String] { f() }
func buildersBesideAnAppend() {
    var bytes: [UInt8] = []
    bytes.append(Stamp(hour: 7))
    print(bytes, lines { "a"; for i in 1...3 { "b\(i)" } })
}
buildersBesideAnAppend()
