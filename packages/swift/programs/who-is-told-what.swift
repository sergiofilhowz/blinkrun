// Who sends and who is told: subjects, what is published, keys that are watched
import Combine
import Foundation

enum Oops: Error, Equatable { case one, two }
var notes: [String] = []
func note(_ s: String) { notes.append(s) }

/// Says all that it hears, and asks for as much as it's told to.
final class Ear<Input, Failure: Error>: Subscriber, Cancellable {
    let name: String, first: Subscribers.Demand, more: Subscribers.Demand
    var link: (any Subscription)?
    init(_ name: String = "", _ first: Subscribers.Demand = .unlimited, more: Subscribers.Demand = .none) { (self.name, self.first, self.more) = (name, first, more) }
    func receive(subscription s: any Subscription) { note("\(name)<\(s)>"); link = s; if first > 0 { s.request(first) } }
    func receive(_ v: Input) -> Subscribers.Demand { note("\(name)\(v)"); return more }
    func receive(completion c: Subscribers.Completion<Failure>) { note("\(name)\(c)") }
    func cancel() { link?.cancel() }
}
func run(_ what: String, _ body: () throws -> Void) { notes = []; do { try body() } catch { note("threw \(error)") }; print("\(what): \(notes.joined(separator: " "))") }
struct Lines: TextOutputStream { mutating func write(_ s: String) { if s != "\n" { note("[\(s)]") } } }

final class Model: ObservableObject { @Published var a = 1; @Published var b = "x"; var c = 0 { willSet { objectWillChange.send() } } }
final class Heir: ObservableObject { let objectWillChange = PassthroughSubject<String, Never>(); var n = 0 { didSet { objectWillChange.send("n\(n)") } } }
class Base: ObservableObject { @Published var a = 1 }
final class Child: Base { @Published var b = 2 }
final class Bare: ObservableObject {}
final class Target: ObservableObject { @Published var v = 0; @Published var w: Int? = nil }
func subjects() {
    run("passthrough, asked for two") { let s = PassthroughSubject<Int, Oops>(), e = Ear<Int, Oops>("", .max(2)); s.send(0); s.subscribe(e); s.send(1); s.send(2); s.send(3); e.link?.request(.max(1)); s.send(4); s.send(5); s.send(completion: .finished); s.send(6); note("|"); s.subscribe(Ear("late ")) }
    run("current, asked for one") { let s = CurrentValueSubject<Int, Oops>(0), e = Ear<Int, Oops>("", .max(1)); s.subscribe(e); s.send(1); s.send(2); note("|"); e.link?.request(.max(1)); note("|"); e.link?.request(.max(1)); note("|"); s.send(3); note("\(s.value)"); s.send(completion: .failure(.one)); s.send(4); note("\(s.value)"); s.value = 5; note("\(s.value)"); s.subscribe(Ear("late ")) }
    run("read while sent") { let s = CurrentValueSubject<Int, Never>(0); let k = s.sink { note("\($0)/\(s.value)") }; s.value = 1; s.send(2); s.value += 3; _ = k }
    run("sent while sent") { let s = PassthroughSubject<Int, Never>(); let k = s.sink { note("\($0)("); if $0 < 3 { s.send($0 + 1) }; note(")") }; s.send(1); _ = k }
    run("cancelled while sent") { let s = PassthroughSubject<Int, Never>(); var k: AnyCancellable?; k = s.sink { note("\($0)"); if $0 == 2 { k?.cancel() } }; for i in 1...4 { s.send(i) } }
    run("dropped") { let s = PassthroughSubject<Int, Never>(); var k: AnyCancellable? = s.sink { note("\($0)") }; s.send(1); k = nil; s.send(2); _ = k }
    run("the subject goes") { var s: PassthroughSubject<Int, Never>? = .init(); weak var w = s; let k = s!.handleEvents(receiveCancel: { note("cancel") }).sink(receiveCompletion: { note("\($0)") }, receiveValue: { _ in }); s = nil; note("\(w == nil)"); _ = k }
    run("subject below") { let s = PassthroughSubject<Int, Never>(); let k = s.sink { note("\($0)") }, c = [1, 2].publisher.subscribe(s); s.send(3); _ = (k, c) }
    run("through any") { let s = CurrentValueSubject<Int, Never>(4); let k = s.eraseToAnyPublisher().print("p", to: Lines()).sink { _ in }; s.send(5); k.cancel() }
    run("a sink with a store") { var all = Set<AnyCancellable>(); let s = PassthroughSubject<Int, Never>(); s.sink { note("a\($0)") }.store(in: &all); s.sink { note("b\($0)") }.store(in: &all); note("\(all.count)"); s.send(1); all.removeAll(); s.send(2); var list: [AnyCancellable] = []; s.sink { note("c\($0)") }.store(in: &list); s.send(3) }
}
func published() {
    run("before it's set") { let m = Model(); let k = m.$a.sink { note("\($0)/\(m.a)") }, o = m.objectWillChange.sink { note("will(\(m.a))") }; m.a = 2; m.a = 2; m.a += 1; m.b = "y"; m.c = 1; _ = (k, o) }
    run("the same publisher") { let m = Model(); note("\(m.objectWillChange === m.objectWillChange) \(m.objectWillChange)"); let b = Bare(); note("\(b.objectWillChange === b.objectWillChange)"); let k = b.objectWillChange.sink { note("bare") }; b.objectWillChange.send(); _ = k }
    run("with its own") { let m = Heir(); let k = m.objectWillChange.sink { note($0) }; m.n = 1; _ = k }
    run("of a child") { let m = Child(); let k = m.objectWillChange.sink { note("will") }; m.a = 2; m.b = 3; _ = k }
    run("assign to") { let m = Target(); let s = PassthroughSubject<Int, Never>(); s.assign(to: &m.$v); s.map { Optional($0) }.assign(to: &m.$w); s.send(4); note("\(m.v) \(m.w ?? -1)"); let k = m.$v.sink { note("v\($0)") }; s.send(5); _ = k }
    run("the model goes") { var m: Model? = Model(); let k = m!.$a.sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0)") }); m!.a = 2; m = nil; note("gone"); _ = k }
    run("asked for one") { let m = Model(), e = Ear<Int, Never>("", .max(1)); m.$a.subscribe(e); m.a = 2; m.a = 3; note("|"); e.link?.request(.max(1)); note("|"); m.a = 4 }
    run("names") { let m = Model(); note("\(type(of: m.$a)) \(type(of: m.objectWillChange))") }
}

subjects()
published()
final class Keyed: NSObject { @objc dynamic var n = 1 }
var all: Set<AnyCancellable> = []
run("of a key") { let k = Keyed(); k.publisher(for: \.n).sink { note("\($0)") }.store(in: &all); k.n = 2; k.publisher(for: \.n, options: [.new]).sink { note("new\($0)") }.store(in: &all); k.n = 3 }
run("of a progress") { let p = Progress(totalUnitCount: 4); p.publisher(for: \.fractionCompleted).sink { note("\($0)") }.store(in: &all); p.completedUnitCount = 1; p.completedUnitCount = 4 }
