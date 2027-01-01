// Bytes that are given to C, and texts that are made while they are written
import Foundation
struct Message: Equatable, ExpressibleByStringInterpolation, CustomStringConvertible { let description: String; init(stringLiteral value: String) { description = value } }
func textsAtPointers() {
    let a: StaticString = "abc", b: StaticString = "abd"
    print("\(strcmp(a.utf8Start, a.utf8Start)) \(strcmp(a.utf8Start, b.utf8Start) < 0) \(strlen(a.utf8Start)) \(strncmp(a.utf8Start, b.utf8Start, 2))")
    let bytes = [UInt8]("abc\0".utf8)
    bytes.withUnsafeBufferPointer { print("\(strcmp($0.baseAddress!, $0.baseAddress)) \(strlen($0.baseAddress!))") }
    let x = 1, m: Message = "a \(x) 'b'"
    print("\(m)")
    var i = DefaultStringInterpolation(literalCapacity: 1, interpolationCount: 1)
    i.appendLiteral("a"); i.appendInterpolation(3)
    print("\(i) \(String(describing: i)) \(i.description)")
    print("\(Unicode.ASCII.isASCII(65)) \(Unicode.UTF8.isASCII(200))")
    print("\(_typeByName("Si") as Any) \(_typeByName("SaySSG") as Any) \(_typeByName("Nope") as Any)")
}
textsAtPointers()
