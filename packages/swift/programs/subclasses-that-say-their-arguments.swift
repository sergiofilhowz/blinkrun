// A generic argument that only the `where` of a subclass says, and two things of one name.
protocol Hears { associatedtype Element; func on(_ one: Element) }
struct Prints<Element>: Hears { func on(_ one: Element) { print(one, Element.self) } }
enum Event<Element> { case next(Element), end }

class Sink<Hearer: Hears> {
    let hearer: Hearer
    init(hearer: Hearer) { self.hearer = hearer }
}
final class FirstSink<Element, Hearer: Hears>: Sink<Hearer>, Hears where Hearer.Element == Element? {
    func on(_ one: Event<Element>) {
        if case .next(let value) = one { hearer.on(value) } else { hearer.on(nil) }
    }
}
class Source<Element> {
    func run<Hearer: Hears>(_ hearer: Hearer) where Hearer.Element == Element {}
}
final class First<Element>: Source<Element?> {
    let value: Element
    init(_ value: Element) { self.value = value }
    override func run<Hearer: Hears>(_ hearer: Hearer) where Hearer.Element == Element? {
        let sink = FirstSink(hearer: hearer)
        sink.on(.next(value))
        sink.on(.end)
        print(type(of: sink))
    }
}

protocol Locks { func lock() }
final class Lock: Locks { func lock() { print("locked") } }
protocol Owner: AnyObject, Locks { var lock: Lock { get } }
extension Owner { func lock() { lock.lock() } }
final class Door: Owner { let lock = Lock() }

func sinks() {
    First(3).run(Prints<Int?>())
    Door().lock()
}
sinks()
