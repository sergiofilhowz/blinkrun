// A variable of a class above is watched, and there is a function of the same name beside it.
class Box {
    var held = 1
    var frame: Int { get { held } set { held = newValue } }
    var title = "none"
}
protocol Asked { func frame(in other: Box) -> Int }
extension Box: Asked {
    func frame(in other: Box) -> Int { frame - other.frame }
    func title(_ n: Int) -> String { String(repeating: title, count: n) }
}
final class Watched: Box {
    override var frame: Int { didSet { print("frame", oldValue, frame) } }
    override var title: String { willSet { print("title", newValue) } }
}
let one = Watched()
one.frame = 5
one.frame += 2
one.title = "a"
one.title.append("b")
print(one.frame, one.frame(in: Box()), one.title(2), one.held)
let path: ReferenceWritableKeyPath<Box, Int> = \.frame
(one as Box)[keyPath: path] = 9
