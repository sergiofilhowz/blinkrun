// Values among the parameters of types, as on Apple's
import Foundation
struct Ring<let n: Int, Element> {
  var store: InlineArray<n, Element>
  var head = 0
  init(repeating x: Element) { store = InlineArray(repeating: x) }
  mutating func push(_ x: Element) { store[head] = x; head = (head + 1) % n }
  var size: Int { n }
  static var capacity: Int { n }
  subscript(i: Int) -> Element { get { store[(head + i) % n] } set { store[(head + i) % n] = newValue } }
}
struct Matrix<let rows: Int, let columns: Int> {
  var cells = [Double](repeating: 0, count: rows * columns)
  subscript(r: Int, c: Int) -> Double { get { cells[r * columns + c] } set { cells[r * columns + c] = newValue } }
  func times<let other: Int>(_ m: Matrix<columns, other>) -> Matrix<rows, other> {
    var out = Matrix<rows, other>()
    for i in 0..<rows { for j in 0..<other { for k in 0..<columns { out[i, j] += self[i, k] * m[k, j] } } }
    return out
  }
  var flipped: Matrix<columns, rows> { var out = Matrix<columns, rows>(); for i in 0..<rows { for j in 0..<columns { out[j, i] = self[i, j] } }; return out }
}
func count<let n: Int, T>(_ x: InlineArray<n, T>) -> Int { n }
extension Matrix where rows == columns { static var identity: Self { var m = Self(); for i in 0..<rows { m[i, i] = 1 }; return m } }
extension Matrix where rows == 2 { var top: Double { self[0, 0] } }
func same<let n: Int>(_ x: Matrix<n, n>, _ y: Matrix<n, n>) -> String { "\(n) by \(n)" }
typealias Square<let n: Int> = Matrix<n, n>
protocol Sized { static var size: Int { get } }
extension Ring: Sized { static var size: Int { n } }
enum Tree<let depth: Int> { case leaf, node([Tree<depth>]); var d: Int { depth } }
class Box<let n: Int> { var x = n; func twice() -> Int { n * 2 } }
final class Small: Box<4> { override func twice() -> Int { super.twice() + 1 } }
struct Neg<let n: Int> { let v = n }
func made<let n: Int>() -> InlineArray<n, Int> { InlineArray { $0 * n } }
func question() async throws {
  var r = Ring<3, Int>(repeating: 0)
  for i in 1...5 { r.push(i) }
  print(r[0], r[1], r[2], r.size, Ring<7, String>.capacity, type(of: r))
  r[1] = 40; print(r[1])
  var a = Matrix<2, 3>(); for i in 0..<2 { for j in 0..<3 { a[i, j] = Double(i * 3 + j) } }
  let p = a.times(a.flipped); print(p.cells, type(of: p), type(of: a.flipped))
  print(count([1, 2, 3, 4]), count(InlineArray<2, String>(repeating: "a")))
  print(Matrix<3, 3>.identity.cells)
  print(a.top)
  print(same(.identity, Matrix<4, 4>()))
  print(type(of: Square<5>()))
  let any: any Sized.Type = Ring<9, Int>.self; print(any.size, any)
  print(Tree<6>.leaf.d, Tree<3>.node([.leaf]))
  print(Box<8>().x, Small().twice(), Small().x, type(of: Box<8>()))
  let neg: Neg<-5> = Neg(); print(neg.v, type(of: neg), Ring<3, Int>.self == Ring<4, Int>.self, Ring<3, Int>.self == Ring<3, Int>.self)
  let x: Any = Matrix<2, 2>(); print(x is Matrix<2, 2>, x is Matrix<2, 3>)
  let grid: [2 of [3 of Int]] = [[1, 2, 3], [4, 5, 6]]; print(grid[1][2], grid.count, type(of: grid))
  var t = 0; for i in grid.indices { for j in grid[i].indices { t += grid[i][j] } }; print(t)
  let five: InlineArray<5, Int> = made(); print(five[4])
  let c = { (m: Matrix<1, 2>) in m.cells.count }; print(c(Matrix()))
}
try await question()
