// Literals of types of one's own beside calls that say what they are, and functions that are chosen by what goes beside them
protocol Storable {}
extension Int: Storable {}
extension String: Storable {}
extension Optional: Storable where Wrapped: Storable {}
final class Record: ExpressibleByDictionaryLiteral, Equatable {
    var n: Int
    init(dictionaryLiteral e: (String, (any Storable)?)...) { n = e.count }
    static func == (a: Record, b: Record) -> Bool { a.n == b.n }
}
struct Values: Equatable, ExpressibleByArrayLiteral { var n: Int; init(arrayLiteral e: (any Storable)?...) { n = e.count } }
struct Kept { subscript(_ k: String) -> [Record]? { k == "x" ? [["a": 1]] : nil } }
func alike<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T) { do { print(try a() == b()) } catch {} }
struct Request<T> { func all(_ d: Int) throws -> [T] { [] } }
extension Request where T: Record { func all(_ d: Int) throws -> [Record] { [["content": "x"]] }; func all(_ d: Int) throws -> Set<Int> { [] } }
protocol Reducing { associatedtype Value }
struct Fetch<V>: Reducing { typealias Value = V }
struct Observation<R> { static func tracking<V>(_ f: @escaping (Int) throws -> V) -> Self where R == Fetch<V> { Observation() } }
func observe<R: Reducing>(_ o: Observation<R>, records: [R.Value], n: Int = 1) where R.Value: Equatable { print(R.self, records.count) }
struct Row {
    subscript(_ n: Int) -> (any Storable)? { n }
    subscript<V: Storable>(_ n: Int) -> V { if V.self == Int?.self { return Int?(n + 10) as! V }; return n as! V }
}
func forced<T: Storable>(_ row: Row, _ v: T) { print(row[1]! as T, row[2] as T, (row[3] as T?)!) }
protocol Said { var text: String { get } }
struct Typed<V>: Said { var text: String; init(_ t: String) { text = t } }
func joined(_ all: [any Said]) -> String { all.map(\.text).joined(separator: " ") }
func named<T>(_ n: Int) -> Typed<T> { Typed("\(n) of \(T.self)") }
func literalsBesideCalls() {
    let k = Kept(), rows: [Record] = [["a": 1]], lists: [Values] = [[1]], i = 1
    alike(rows[0], ["a": i]); alike(k["x"]![0], ["a": i]); alike(k["x"]?[0], ["a": i, "b": "c"]); alike(k["y"]?.first, ["a": i]); alike(rows[0], [:])
    alike(lists[0], [i]); alike(lists.first, [i, "a", nil])
    observe(.tracking(Request<Record>().all), records: [[], [["content": "foo"]]])
    observe(.tracking { try Request<Record>().all($0) }, records: [[], [["content": "foo", "b": 3, "c": nil]]])
    forced(Row(), 1)
    print(joined([named(1), Typed<Int>("two")]), joined([Typed<String>("two"), named(1), named(2)]))
}
literalsBesideCalls()
