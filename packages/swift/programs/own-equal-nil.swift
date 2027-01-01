// A type's own `==` with an optional beats the comparison of an optional with nil, for which the other side would first have to become one.
protocol Expressible { var sql: String { get } }
protocol Value { associatedtype Datatype }
extension Bool: Value, Expressible { typealias Datatype = Int64; var sql: String { self ? "1" : "0" } }
struct Expression<D>: Expressible { var sql: String; init(_ s: String) { sql = s } }
func ==<V: Value>(lhs: Expression<V>, rhs: V) -> Expression<Bool> where V.Datatype: Equatable { .init("\(lhs.sql) = \(rhs)") }
func ==<V: Value>(lhs: Expression<V?>, rhs: V?) -> Expression<Bool?> where V.Datatype: Equatable { .init(rhs == nil ? "\(lhs.sql) IS NULL" : "\(lhs.sql) = \(rhs!)") }
func ==<V: Value>(lhs: V?, rhs: Expression<V?>) -> Expression<Bool?> where V.Datatype: Equatable { .init(lhs == nil ? "NULL IS \(rhs.sql)" : "\(lhs!) = \(rhs.sql)") }
func !=<V: Value>(lhs: Expression<V?>, rhs: V?) -> Expression<Bool?> where V.Datatype: Equatable { .init(rhs == nil ? "\(lhs.sql) IS NOT NULL" : "\(lhs.sql) != \(rhs!)") }
func show(_ e: @autoclosure () -> Expressible) { print(e().sql) }
let b = Expression<Bool?>("b")
show(b == nil); show(nil == b); show(b != nil); show(b == true)
let o: Int? = nil
print(o == nil, nil != o, b.sql == nil)
