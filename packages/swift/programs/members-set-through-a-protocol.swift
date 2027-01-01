// A setter that a protocol asks for is given the place of the value, also where a name holds an object that stays the same.
protocol Kept: AnyObject { var k: Int { get set }; subscript(i: Int) -> Int { get set } }
class Plain: Kept { var k = 5; var all = [1, 2, 3]; subscript(i: Int) -> Int { get { all[i] } set { all[i] = newValue } } }
class Told: Kept { var k = 5 { didSet { print("told", oldValue, k) } }; subscript(i: Int) -> Int { get { i } set { print("sub", i, newValue) } } }
protocol Usual: AnyObject { var k: Int { get set } }
extension Usual { var k: Int { get { 0 } set { print("the usual one", newValue) } } }
final class Own: Usual { var k = 5 }
final class None: Usual {}

func set(_ v: any Kept) { v.k = 9; v[1] = 7; print(v.k, v[1]) }
func add(_ v: any Kept) { v.k += 1; v[0] += 10; print(v.k, v[0]) }
func maybe(_ v: (any Kept)?) { v?.k = 4; print(v?.k ?? -1) }
func other(_ v: any Kept) { let w = v; w.k = 7; print(v.k) }
func usual(_ v: any Usual) { v.k = 9; print(v.k) }
for one in [Plain(), Told()] as [any Kept] { set(one); add(one); maybe(one); other(one) }
usual(Own()); usual(None())
protocol Value { var k: Int { get set } }
struct Small: Value { var k = 1 }
struct Large: Value { var k = 1; var a = "a", b = "b", c = "c" }
func change(_ v: any Value) { var w = v; w.k = 8; print(v.k, w.k) }
change(Small()); change(Large())
