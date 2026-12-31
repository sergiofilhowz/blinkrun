class Noisy { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("free", n) } }
struct Bag {
    var _list: [Noisy] = [Noisy(1)]
    var list: [Noisy] {
        get { print("get"); return _list }
        set { print("set", newValue.map { $0.n }); _list = newValue }
    }
    var _n = 5
    var n: Int {
        get { print("get n"); return _n }
        set { print("set n", newValue); _n = newValue }
    }
}
enum E: Error { case bad }
func add(_ x: inout [Noisy], _ y: Int) throws { x.append(Noisy(y)); if y > 5 { throw E.bad } }
func two(_ x: inout Int, _ y: Int) { x += y }
func side(_ s: String) -> Int { print("side", s); return 3 }
var b = Bag()
b.list.append(Noisy(2))
print(b._list.map { $0.n })
b.list.removeLast()
print(b._list.count)
do { try add(&b.list, 3); try add(&b.list, 6) } catch { print("caught", b._list.map { $0.n }) }
two(&b.n, side("a"))
two(&b.n, b._n)
print(b.n)
b.n += side("b")
b.list[0] = Noisy(9)
print(b.list[0].n)
var arr = [Bag(), Bag()]
arr[1].list.append(Noisy(7))
print(arr[1]._list.count, arr[0]._list.count)
class Holder { var bag = Bag(); var opt: Bag? = Bag() }
let h = Holder()
h.bag.list.append(Noisy(20))
h.opt?.list.append(Noisy(21))
h.opt?.n += 2
print(h.opt!._n, h.opt!._list.count)
h.opt = nil
h.opt?.n += side("never")
h.opt?.list.append(Noisy(22))
print("end")
