import Foundation
#if canImport(Glibc)
import FoundationNetworking
import Glibc
#endif
// Each case prints one line. The same source runs with Apple's Foundation, with Linux's and with ours.
setvbuf(stdout, nil, _IOLBF, 0)  // what was said before a fall is seen
nonisolated(unsafe) var topic = ""
func say(_ name: String, _ value: Any?) {
    let s = value.map { "\($0)" } ?? "nil"
    print("\(topic)\(name): \(s.replacingOccurrences(of: "\n", with: "⏎").replacingOccurrences(of: "\r", with: "␍").replacingOccurrences(of: "\u{202F}", with: "·").replacingOccurrences(of: "\u{A0}", with: "~"))")
}
func trying(_ name: String, _ f: () throws -> Any?) {
    do { say(name, try f()) } catch {
        var s = "\(error)"
        // Where an object is in memory changes from run to run.
        while let r = s.range(of: "0x[0-9a-f]{6,}", options: .regularExpression) { s.replaceSubrange(r, with: "@") }
        say(name, "threw " + s)
    }
}
struct Seeded: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s } }
