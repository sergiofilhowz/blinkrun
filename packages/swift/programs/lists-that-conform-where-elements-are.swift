// `extension Array: Bytes where Element == UInt8`, with what the library gives already
protocol Bytes {
    associatedtype Element
    init(repeating: Element, count: Int)
    var count: Int { get }
    subscript(i: Int) -> Element { get set }
}
extension Array: Bytes where Element == UInt8 {}

func zeros<B: Bytes>(_ type: B.Type, _ n: Int) -> B where B.Element == UInt8 {
    var all = type.init(repeating: 0, count: n)
    all[0] = 7
    return all
}
print(zeros([UInt8].self, 3))
