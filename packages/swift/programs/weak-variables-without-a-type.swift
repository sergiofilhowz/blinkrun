// A `weak` variable is of an optional, also where its value isn't one and no type is written.
class Part { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("ends", n) } }
var all = [Part(1), Part(2)]
weak var one = all[0]
print(type(of: one), one!.n)
all = []
print(one as Any)
let kept = Part(3)
struct Places { nonisolated(unsafe) static weak var shared = kept }
class Holder { weak var part = kept }
let holder = Holder()
print(Places.shared!.n, holder.part?.n as Any)
func inside() {
    var some: Part? = Part(4)
    weak var local = some
    some = nil
    print(local as Any)
}
inside()
