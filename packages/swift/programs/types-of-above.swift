// The types that are in a class, in a protocol for its subclasses only
class Above { enum Step { case one, two }; struct Deep { enum In { case a } }; typealias Short = [Int] }
class Middle: Above {}
protocol Two: Above { func together(_ step: Step); func short(_ s: Short) -> Deep.In }
protocol Three: Middle { var step: Step { get } }
protocol Four: Two { var last: Step { get } }
protocol Five where Self: Above { func five(_ step: Step) }
extension Two { func again(_ s: Step) -> Step { s } }
final class Mine: Middle, Three, Four {
    func together(_ step: Step) { print("together", step) }
    func short(_ s: Short) -> Deep.In { print(s); return .a }
    var step: Step { .two }
    var last: Step { .one }
}
let m = Mine(); m.together(.one); print(m.short([1]), m.step, m.last, m.again(.two))
