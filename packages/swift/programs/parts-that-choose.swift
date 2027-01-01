struct Maker {}
extension Maker { func make<S: Sequence>(_ s: S) -> (all: [Int], first: Int, last: Int) where S.Element == Int { let a = Array(s); return (a, a[0], a[a.count - 1]) } }
extension Maker { func make<S: Sequence>(_ s: S) -> (all: [Int], count: Int) where S.Element == Int { let a = Array(s); return (a, a.count) } }
func pair() -> (Int, Int) { (1, 2) }
func pair() -> Int { 3 }
let (all, first, last) = Maker().make(1...4)
print(all, first, last)
let (every, count) = Maker().make(1...4)
print(every, count)
let (one, two) = pair()
print(one, two)
func inside() { let (_, n) = Maker().make(5...9); var (a, _, z) = Maker().make(5...9); a.append(n); z += 1; print(a, z) }
inside()
