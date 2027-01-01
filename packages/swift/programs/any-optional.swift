// `any P?` and `some P?` are `(any P)?` and `(some P)?`
protocol Shape { var sides: Int { get } }
struct Square: Shape { var sides: Int { 4 } }
struct Line: Shape { var sides: Int { 1 } }
class Box { weak var near: any Near?; var shape: any Shape?; var forced: any Shape! = Line() }
protocol Near: AnyObject { var name: String { get } }
final class Friend: Near { let name = "friend" }

func count(_ s: any Shape?) -> Int { s?.sides ?? 0 }
func each(_ s: some Shape?) -> Int { if let s { return s.sides }; return -1 }
func made(_ on: Bool) -> some Shape? { on ? Square() : nil }
func list() -> some Sequence<Int>? { [1, 2, 3] as Array? }

let box = Box(), friend = Friend()
box.near = friend
box.shape = Square()
print(count(box.shape), count(nil), each(Square()), each(nil as Line?), box.near!.name, box.forced.sides)
print(made(true)?.sides ?? 0, made(false)?.sides ?? 0)
if let all = list() { for x in all { print(x, terminator: " ") }; print() }
let all: [any Shape?] = [Square(), nil, Line()]
print(all.map { $0?.sides ?? 0 }, all.count)
let type: any Shape.Type? = Square.self
print(type == nil, type.map { "\($0)" } ?? "")
let twice: any Shape?? = Square()
print(twice??.sides ?? 9)
struct Row: Shape { let inner: (any Shape)?; var sides: Int { count(inner) } }
print(Row(inner: box.shape).sides)
