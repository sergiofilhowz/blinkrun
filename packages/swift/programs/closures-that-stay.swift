// What `@escaping @autoclosure` is given lives on, also when it stands in a function that is put in the place of its call.
var kept: [() -> String] = []
func keep(_ a: @escaping @autoclosure () -> String) { kept.append(a) }
func named(_ n: Int = 1, name: @autoclosure @escaping () -> String) { kept.append(name) }
struct Of {
    let all: [Int]
    func one() { keep("\(all)") }
    func two() { named(name: "\(all.reversed())") }
    var three: Void { keep("three \(all)") }
    var place: Int { get { kept.count } nonmutating set { keep("set \(all) \(newValue)") } }
    func four(_ plus: Int) { place += plus }
}
func preset(_ n: Int, _ a: @escaping @autoclosure () -> String = "preset \(kept.count)", _ b: @escaping () -> String = { "closed \(kept.count)" }) { kept.append(a); kept.append(b) }
func run(_ i: Int) { Of(all: [i, i]).one(); Of(all: [i, i + 1]).two(); keep("x\(i)"); Of(all: [i]).three; Of(all: [i, 7]).four(i); preset(i) }
func deep(_ n: Int) -> Int { n == 0 ? 0 : 1 + deep(n - 1) }

final class Thing { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone \(n)") } }
final class Box { let make: () -> Thing; init(_ m: @autoclosure @escaping () -> Thing) { make = m } }
struct Maker { let t: Thing; func box() -> Box { Box(t) } }
func boxed(_ n: Int) -> Box { Maker(t: Thing(n)).box() }

for i in 0..<3 { run(i) }
print(deep(50))
for one in kept { print(one()) }
kept = []
var boxes = [boxed(1), boxed(2)]
print(deep(60), boxes.map { $0.make().n })
boxes.removeFirst()
print("one left")
boxes = []
print("end")
