// A type that this module puts in one of another module goes before the one that is there, and what
// may not be used gives way to what may.
import Clocks
import Combine
import Extras

extension Clocks {
    struct Timer<Base> {
        var base: Base
        func same() -> Clocks.Timer<Base> { self }
        final class Kept { let timer: Clocks.Timer<Base>; init(_ timer: Clocks.Timer<Base>) { self.timer = timer } }
        func kept() -> Kept { Kept(timer: self) }
    }
}
extension Clocks.Timer.Kept { convenience init(timer: Clocks.Timer<Base>) { self.init(timer) } }
print(Clocks.Timer(base: 3).same().kept().timer)
print(Int?.none.twice())

func all() {
    var got: [Int] = [], ended = false
    _ = Int?.none.publisher.sink(receiveCompletion: { _ in ended = true }, receiveValue: { got.append($0) })
    _ = Optional(2).publisher.sink(receiveCompletion: { _ in }, receiveValue: { got.append($0) })
    print(got, ended)
}
all()
