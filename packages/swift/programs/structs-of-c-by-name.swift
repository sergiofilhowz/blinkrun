// The names that C's own structures have in Swift, what stands for a list's element, and what a pair becomes by an operator
import Foundation
import QuartzCore

struct Both: Sequence, IteratorProtocol { var n = 0; mutating func next() -> Int? { n += 1; return n > 3 ? nil : n } }
struct Wrapper<Element>: Sequence {
    let all: [Element]
    func makeIterator() -> AnyIterator<(Int, Element)> { AnyIterator(all.enumerated().map { ($0.offset, $0.element) }.makeIterator()) }
}
protocol Givers { associatedtype Gift; func give() -> Gift }
struct Words: Givers { func give() -> String { "words" } }
func opened<G: Givers, T>(_ make: () -> G, _ use: (G.Gift) -> T) -> T { use(make().give()) }
final class Gradient: CAGradientLayer { override var isOpaque: Bool { get { true } set {} } }
final class Loud: Thread { override var isExecuting: Bool { true } }
final class Codes: NSObject { static func pair(_ s: Substring) -> (Int, Int)? { let p = s.split(separator: "-"); return p.count == 2 ? (Int(p[0])!, Int(p[1])!) : nil } }

func structsOfC() {
    print("1-2 3-4 5".split(separator: " ").compactMap(Codes.pair).map(+), Both().map { $0 * 2 }, Wrapper(all: ["a", "b"]).map { "\($0)\($1)" })
    print(opened({ Words() }) { $0.count }, opened({ Words() }, { $0.uppercased() }))
    print(Gradient().isOpaque, Loud().isExecuting)
    let key = "kCFStreamPropertyDataWritten" as NSString
    print(Stream.PropertyKey(key as String) == Stream.PropertyKey(rawValue: key as String), (key as Stream.PropertyKey).rawValue, NSNotification.Name("a") as NSString)
}
structsOfC()
