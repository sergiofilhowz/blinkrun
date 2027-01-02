// Whether the nil that a closure gives is the closure's, or one of what it gives, where only what is beside it says that it gives
// optionals: that is as the value in the closure is known by itself, or by what is asked of it.
import Foundation
func list<T>(_ f: () throws -> T?, _ y: [T]) rethrows -> String { "\(T.self) \(try f() == nil)" }
struct Box {
    var name: String?
    init(name: String?) { self.name = name }
    init?(one: Int) { return nil }
    init?(two: String) { return nil }
    init?(two: Int) { return nil }
    func find(_ s: String) -> Int? { Int(s) }
    func pick(_ s: String) -> Int? { nil }
    func pick(_ s: Int) -> Int? { nil }
    func may() throws -> String? { nil }
    subscript(_ i: Int) -> String? { nil }
}
struct Bare { init?(_ s: String) { return nil } }
let none: String? = nil, box = Box(name: nil), boxes = [box], yes = boxes.count == 1, names = ["a": 1], empty: [Int] = [], any: Any = 1
print("value", list({ none }, [nil]), list({ (none) }, [nil]), list({ box.name }, [nil]), list({ boxes[0].name }, [nil]))
print("call", list({ box.find("x") }, [nil]), list({ box.pick("x") }, [nil]), list({ box.pick(1) }, [nil]))
print("init", list({ Int("x") }, [nil]), list({ Bare("x") }, [nil]), list({ Box(one: 1) }, [nil]), list({ Box(two: 1) }, [nil]), list({ URL(string: "") }, [nil]))
print("chain", list({ boxes.last?.name }, [nil]), list({ boxes.last?.find("x") }, [nil]), list({ none?.count }, [nil]))
print("list", list({ empty.first }, [nil]), list({ empty.first { $0 > 1 } }, [nil]), list({ empty.max() }, [nil]), list({ names["x"] }, [nil]), list({ box[1] }, [nil]))
print("cast", list({ any as? String }, [nil]), list({ nil as String? }, [nil]), list({ try? box.may() }, [nil]), list({ try? box.find("x") }, [nil]))
print("way", list({ yes ? none : nil }, [nil]), list({ yes ? none : "b" }, [nil]), list({ none ?? none }, [nil]))
print("try", try list({ try box.may() }, [nil]), list({ none.map { $0 + "a" } }, [nil]), list({ none.flatMap { Int($0) } }, [nil]))
