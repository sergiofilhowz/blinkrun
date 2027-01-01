// What a type has only where something holds doesn't stand in the way of what it has anyway.
struct Few<Base: Collection>: Collection {
    var base: Base
    var startIndex: Base.Index { base.startIndex }
    var endIndex: Base.Index { base.endIndex }
    subscript(at: Base.Index) -> Base.Element { base[at] }
    func index(after at: Base.Index) -> Base.Index { base.index(after: at) }
}
extension Few where Base == [String: Int] {
    static func == (l: Few, r: Few) -> Bool { l.base.count == r.base.count }
}
extension Few: Equatable where Base: Equatable {}
print(Few(base: [1, 2]) == Few(base: [1, 2]), Few(base: [1, 2]) == Few(base: [1, 3]))

struct One { init?(_ parts: [Double]) {}; init() {} }
struct Two {}
extension [One] { init(_ parts: [Double]) { self = [One()] } }
extension [Two] { init(_ parts: [Double]) { self = [Two(), Two()] } }
print([One]([1.0]).count, [Two]([1.0]).count)

extension Optional where Wrapped: RawRepresentable, Wrapped.RawValue: Equatable {
    static func == (l: Optional, r: Wrapped.RawValue?) -> Bool { l?.rawValue == r }
    static func == (l: Wrapped.RawValue?, r: Optional) -> Bool { l == r?.rawValue }
}
enum Season: String { case summer, winter }
let season = Season.summer, text = "summer"
let maybe: String? = "summer", cold: Season? = .winter
print(season == text, text == season, season == maybe, maybe == cold, season == .summer, cold == nil)

extension Collection where Element: BinaryInteger {
    func average() -> Double { Double(reduce(.zero, +)) / Double(count) }
    func total() -> Double { Double(reduce(0, +)) }
}
print([1, 2].average(), [UInt8(3), 4].total())

protocol Bytes: Sequence where Element == UInt8 { var bytes: [UInt8] { get } }
extension Bytes { func makeIterator() -> Array<UInt8>.Iterator { bytes.makeIterator() } }
extension Bytes {
    var sum: Int {
        var all = 0
        for one in makeIterator() { all += Int(one) }
        return all
    }
}
struct Hash: Bytes { let bytes: [UInt8] = [1, 2] }
print(Hash().sum, Hash().count(where: { $0 > 1 }), Array(AnySequence { EmptyCollection<Int>.Iterator() }))
