// The same for the protocols of the library, and what is made for a type
protocol P5 { associatedtype Unit; func d<I: IteratorProtocol>(_ i: inout I) -> Int where I.Element == Unit; func e<I: Sequence>(_ i: I) where I.Element: Equatable }
struct A1: P5 { typealias Unit = Int; func d<J: IteratorProtocol>(_ i: inout J) -> Int where J.Element == Int { 1 }; func e<I: Sequence>(_ i: I) where I.Element: Equatable {} }
struct A2: P5 { typealias Unit = Int; func d<J: IteratorProtocol>(_ i: inout J) -> Int where J.Element == String { 1 }; func e<I: Sequence>(_ i: I) where I.Element: Equatable {} } // refused
struct A3: P5 { typealias Unit = Int; func d<J: IteratorProtocol>(_ i: inout J) -> Int { 1 }; func e<I: Sequence>(_ i: I) {} }
struct A4: P5 { typealias Unit = Int; func d<J: IteratorProtocol>(_ i: inout J) -> Int { 1 }; func e<I: Sequence>(_ i: I) where I.Element: Hashable {} } // refused
struct A5: P5 { typealias Unit = Int; func d<J: IteratorProtocol>(_ i: inout J) -> Int { 1 }; func e<I: Collection>(_ i: I) {} } // refused
struct A6: P5 { typealias Unit = Int; func d(_ i: inout some IteratorProtocol) -> Int { 1 }; func e(_ i: some Sequence) {} }
struct A7: P5 { typealias Unit = Int; func d(_ i: inout any IteratorProtocol) -> Int { 1 }; func e(_ i: some Sequence) {} } // refused
enum L1: Comparable { case a, b }
enum L2: Comparable { case a, b(Int), c(String, Int) }
enum L3: Int, Comparable { case a, b } // refused
struct N {}
enum L4: Comparable { case a, b(N) } // refused
enum L5: Equatable { case a, b(N) } // refused
struct L6: Hashable { var n: N } // refused
struct L7: Codable { var n: N } // refused
struct L8: Comparable { var n: Int } // refused
enum L9: CaseIterable { case a, b(Int) } // refused
struct M1: Equatable { let f: () -> Void } // refused
class M2: Equatable { var n = 1 } // refused
class M3: Hashable { static func == (a: M3, b: M3) -> Bool { true } } // refused
struct M4: Hashable { static func == (a: M4, b: M4) -> Bool { true }; let n: N } // refused
struct M5: Hashable { func hash(into h: inout Hasher) {}; let n: N } // refused
struct M6: Identifiable { var x = 1 } // refused
class M7: Identifiable {}
struct M8: RawRepresentable { var rawValue: Int }
struct M9: RawRepresentable { let raw: Int } // refused
struct O1: OptionSet { let rawValue: Int }
struct O2: OptionSet { let raw: Int } // refused
struct Q1: Sequence { func makeIterator() -> [Int].Iterator { [1].makeIterator() } }
struct Q2: Sequence, IteratorProtocol { mutating func next() -> Int? { nil } }
struct Q3: Sequence { mutating func next() -> Int? { nil } } // refused
struct Q4: Collection { var startIndex: Int { 0 }; var endIndex: Int { 1 }; subscript(i: Int) -> String { "" }; func index(after i: Int) -> Int { i + 1 } }
struct Q5: Collection { var startIndex: Int { 0 }; var endIndex: Int { 1 }; subscript(i: Int) -> String { "" } } // refused
struct Q6: RandomAccessCollection { var startIndex: Int { 0 }; var endIndex: Int { 1 }; subscript(i: Int) -> String { "" } }
struct Q7: BidirectionalCollection { let a = [1]; var startIndex: String.Index { "".startIndex }; var endIndex: String.Index { "".endIndex }; subscript(i: String.Index) -> String { "" }; func index(after i: String.Index) -> String.Index { i } } // refused
struct Q8: ExpressibleByArrayLiteral { init(arrayLiteral: Int...) {} }
struct Q9: ExpressibleByArrayLiteral { init(arrayLiteral: [Int]) {} } // refused
struct R1: ExpressibleByStringLiteral { init(stringLiteral: String) {} }
struct R2: ExpressibleByStringLiteral { init(s: String) {} } // refused
struct R3: CustomStringConvertible { var description = "" }
struct R4: CustomStringConvertible { func description() -> String { "" } } // refused
struct R5: Error {}
struct R6: Strideable { var n: Int; func distance(to o: R6) -> Int { 1 }; func advanced(by n: Int) -> R6 { self } }
struct R7: AsyncSequence { struct I: AsyncIteratorProtocol { mutating func next() async -> Int? { nil } }; func makeAsyncIterator() -> I { I() } }
struct R8: AsyncSequence { struct I: AsyncIteratorProtocol { mutating func next() async throws -> Int? { nil } }; func makeAsyncIterator() -> I { I() } }
struct R9: AsyncSequence { struct I: AsyncIteratorProtocol { func next() async -> Int { 1 } }; func makeAsyncIterator() -> I { I() } } // refused
struct G0 { var a = 1 }
func == (a: G0, b: G0) -> Bool { false }
extension G0: Equatable {}
struct G9: Comparable { var a = 1 }
func < (a: G9, b: G9) -> Bool { a.a > b.a }
protocol K1: AnyObject {}
struct K2: K1 {} // refused
class K3 {}
protocol K4: K3 {}
class K5: K4 {} // refused
class K6: K3, K4 {}
protocol K7 { var x: Int { get async throws }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int); func o() -> Int?; func t() -> (a: Int, Int); func v(_ x: Int...); func any() -> any K7; func au(_ x: @autoclosure () -> Int) }
struct K8: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int? { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> any K7 { self }; func au(_ x: @autoclosure () -> Int) {} }
struct K9: K7 { var x: Int { 1 }; func c(_ f: () -> Void, _ g: () throws -> Int) {}; func o() -> Int! { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J1: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () -> Int) {}; func o() -> Int? { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> any K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J2: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> any K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J3: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int? { 1 }; func t() -> (Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> any K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J4: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int? { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: [Int]) {}; func any() -> any K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J5: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int? { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> some K7 { self }; func au(_ x: @autoclosure () -> Int) {} } // refused
struct J6: K7 { var x: Int { 1 }; func c(_ f: @escaping () -> Void, _ g: () throws -> Int) {}; func o() -> Int? { 1 }; func t() -> (a: Int, Int) { (1, 2) }; func v(_ x: Int...) {}; func any() -> any K7 { self }; func au(_ x: () -> Int) {} }
