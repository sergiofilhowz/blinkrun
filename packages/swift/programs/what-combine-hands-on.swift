// What Combine's operators hand on, in which order, and how much they ask of who is above them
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
/// Gives what it's told to, whether asked or not, and says what is asked of it.
final class Mouth<Output, Failure: Error>: Publisher, Subscription, CustomStringConvertible {
    var heard: AnySubscriber<Output, Failure>?
    var description: String { "Mouth" }
    func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure { heard = AnySubscriber(subscriber); subscriber.receive(subscription: self) }
    func request(_ d: Subscribers.Demand) { note("asked(\(d))") }
    func cancel() { note("cancelled") }
    func say(_ v: Output) { guard let heard else { note("unheard"); return }; let d = heard.receive(v); note("->\(d)") }
    func end(_ c: Subscribers.Completion<Failure>) { heard?.receive(completion: c) }
}
func run(_ what: String, _ body: () throws -> Void) { notes = []; do { try body() } catch { note("threw \(error)") }; print("\(what): \(notes.joined(separator: " "))") }

/// The operator between a mouth and an ear: what is asked, by how much, with which name.
func through<P: Publisher>(_ what: String, _ values: [Int] = [1, 1, 2, 3, 4, 5], end: Subscribers.Completion<Oops>? = .finished, ask: Subscribers.Demand = .max(2), more: Subscribers.Demand = .none, _ make: (Mouth<Int, Oops>) -> P) {
    run(what) {
        let m = Mouth<Int, Oops>(), e = Ear<P.Output, P.Failure>("", ask, more: more)
        make(m).subscribe(e)
        for v in values { m.say(v) }
        if let end { m.end(end) }
        note("|"); e.link?.request(.max(1)); note("|"); e.link?.cancel()
    }
}

struct Lines: TextOutputStream { mutating func write(_ s: String) { if s != "\n" { note("[\(s)]") } } }

func demand() {
    through("none") { $0 }
    through("map") { $0.map { $0 * 2 } }
    through("map path") { $0.map(\.description) }
    through("tryMap") { $0.tryMap { if $0 == 3 { throw Oops.two }; return $0 } }
    through("mapError") { $0.mapError { _ in Oops.two } }
    through("filter") { $0.filter { $0 > 1 } }
    through("tryFilter") { $0.tryFilter { if $0 == 4 { throw Oops.one }; return $0 > 1 } }
    through("compactMap") { $0.compactMap { $0 > 1 ? "\($0)" : nil } }
    through("removeDuplicates") { $0.removeDuplicates() }
    through("removeDuplicates by") { $0.removeDuplicates { $0 / 2 == $1 / 2 } }
    through("scan") { $0.scan(10, +) }
    through("replaceNil") { $0.map { $0 > 1 ? $0 : nil }.replaceNil(with: 9) }
    through("dropFirst") { $0.dropFirst(2) }
    through("dropFirst 0") { $0.dropFirst(0) }
    through("drop while") { $0.drop { $0 < 3 } }
    through("prefix 3") { $0.prefix(3) }
    through("prefix 1") { $0.prefix(1) }
    through("prefix 0") { $0.prefix(0) }
    through("prefix while") { $0.prefix { $0 < 3 } }
    through("first") { $0.first() }
    through("first where") { $0.first { $0 > 2 } }
    through("last") { $0.last() }
    through("last where") { $0.last { $0 < 3 } }
    through("collect") { $0.collect() }
    through("collect 2") { $0.collect(2) }
    through("collect 4, unlimited", ask: .unlimited) { $0.collect(4) }
    through("collect none", []) { $0.collect() }
    through("collect fails", end: .failure(.one)) { $0.collect() }
    through("count") { $0.count() }
    through("reduce") { $0.reduce(100, +) }
    through("max") { $0.max() }
    through("min") { $0.min() }
    through("contains 2") { $0.contains(2) }
    through("contains 9") { $0.contains(9) }
    through("contains where") { $0.contains { $0 > 3 } }
    through("allSatisfy") { $0.allSatisfy { $0 < 3 } }
    through("allSatisfy all") { $0.allSatisfy { $0 < 30 } }
    through("ignoreOutput") { $0.ignoreOutput() }
    through("output at 2") { $0.output(at: 2) }
    through("output in 1..<3") { $0.output(in: 1..<3) }
    through("output in 4...") { $0.output(in: 4...) }
    through("replaceEmpty", []) { $0.replaceEmpty(with: 7) }
    through("replaceEmpty, some", [1]) { $0.replaceEmpty(with: 7) }
    through("replaceError", [1], end: .failure(.one)) { $0.replaceError(with: 7) }
    through("replaceError, full", [1, 2], end: .failure(.one)) { $0.replaceError(with: 7) }
    through("handleEvents") { $0.handleEvents(receiveSubscription: { note("sub(\($0))") }, receiveOutput: { note("out(\($0))") }, receiveCompletion: { note("end(\($0))") }, receiveCancel: { note("cancel") }, receiveRequest: { note("req(\($0))") }) }
    through("buffer keepFull dropOldest", ask: .max(1)) { $0.buffer(size: 2, prefetch: .keepFull, whenFull: .dropOldest) }
    through("buffer keepFull dropNewest", ask: .max(1)) { $0.buffer(size: 2, prefetch: .keepFull, whenFull: .dropNewest) }
    through("buffer byRequest dropNewest", ask: .max(1)) { $0.buffer(size: 2, prefetch: .byRequest, whenFull: .dropNewest) }
    through("buffer error", ask: .max(1)) { $0.buffer(size: 2, prefetch: .byRequest, whenFull: .customError { .two }) }
    through("share", ask: .max(1)) { $0.share() }
    through("prepend") { $0.prepend(7, 8, 9) }
    through("append", [1]) { $0.append(7, 8, 9) }
    through("append publisher", [1]) { $0.append(Just(7).setFailureType(to: Oops.self)) }
    through("merge", [1, 2]) { $0.merge(with: Just(7).setFailureType(to: Oops.self)) }
    through("combineLatest", [1, 2]) { $0.combineLatest(Just(7).setFailureType(to: Oops.self)) }
    through("zip", [1, 2]) { $0.zip([7, 8, 9].publisher.setFailureType(to: Oops.self)) }
    through("flatMap", [1, 2, 3]) { $0.flatMap { [$0, $0 * 10].publisher.setFailureType(to: Oops.self) } }
    through("flatMap max 1", [1, 2, 3]) { $0.flatMap(maxPublishers: .max(1)) { [$0, $0 * 10].publisher.setFailureType(to: Oops.self) } }
    through("switchToLatest", [1, 2, 3]) { $0.map { [$0, $0 * 10].publisher.setFailureType(to: Oops.self) }.switchToLatest() }
    through("catch", [1], end: .failure(.one)) { $0.catch { _ in [7, 8, 9].publisher } }
    through("retry", [1], end: .failure(.one)) { $0.retry(1) }
    through("more", more: .max(1)) { $0.filter { $0 != 1 } }
    through("assertNoFailure") { $0.assertNoFailure() }
    through("subscribe on", []) { $0.subscribe(on: ImmediateScheduler.shared) }
    through("receive on") { $0.receive(on: ImmediateScheduler.shared) }
    through("debounce at once") { $0.debounce(for: 0, scheduler: ImmediateScheduler.shared) }
    through("throttle at once") { $0.throttle(for: 0, scheduler: ImmediateScheduler.shared, latest: true) }
}

func plain() {
    run("sequence, one by one") { let e = Ear<Int, Never>("", .max(1), more: .max(1)); [1, 2, 3].publisher.subscribe(e) }
    run("sequence, two") { let e = Ear<Int, Never>("", .max(2)); [1, 2, 3].publisher.subscribe(e); note("|"); e.link?.request(.max(1)); note("|"); e.link?.request(.max(1)) }
    run("sequence, none") { [Int]().publisher.subscribe(Ear("", .none)) }
    run("just, none") { let e = Ear<Int, Never>("", .none); Just(5).subscribe(e); e.link?.request(.max(1)); e.link?.request(.max(1)) }
    run("fail") { Fail<Int, Oops>(error: .one).subscribe(Ear("", .none)) }
    run("empty") { Empty<Int, Oops>().subscribe(Ear("", .none)) }
    run("empty that stays") { Empty<Int, Oops>(completeImmediately: false).subscribe(Ear()) }
    run("optional") { Optional(3).publisher.subscribe(Ear("", .max(1))); Int?.none.publisher.subscribe(Ear("", .none)) }
    run("result") { Result<Int, Oops>.success(3).publisher.subscribe(Ear("", .max(1))); Result<Int, Oops>.failure(.two).publisher.subscribe(Ear("", .none)) }
    run("deferred") { var n = 0; let d = Deferred { n += 1; return Just(n) }; d.subscribe(Ear()); d.subscribe(Ear()) }
    run("record") { Record<Int, Oops>(output: [1, 2], completion: .failure(.one)).subscribe(Ear()); Record<Int, Oops> { $0.receive(4); $0.receive(completion: .finished) }.subscribe(Ear("", .max(1))) }
    run("future") {
        var give: ((Result<Int, Oops>) -> Void)?
        let f = Future<Int, Oops> { note("made"); give = $0 }
        let a = Ear<Int, Oops>("a"), b = Ear<Int, Oops>("b", .none)
        f.subscribe(a); f.subscribe(b); give?(.success(4)); give?(.success(5)); note("|"); b.link?.request(.max(1)); f.subscribe(Ear("c"))
    }
    run("sinks") {
        let c = [1, 2].publisher.sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0)") }); _ = c
        final class Box { var v = 0 { didSet { note("v=\(v)") } } }
        let box = Box(); _ = [3, 4].publisher.assign(to: \.v, on: box)
        let s = Subscribers.Sink<Int, Never>(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0)") }); Just(9).subscribe(s); note("\(s) \(s.combineIdentifier == s.combineIdentifier)")
    }
    run("demands") {
        let a = Subscribers.Demand.max(3), b = Subscribers.Demand.unlimited
        note("\(a) \(b) \(a + 2) \(a - 1) \(a * 2) \(b - 5) \(a < b) \(b == .unlimited) \(a > 2) \(String(describing: b.max)) \(String(describing: a.max)) \(Subscribers.Demand.none) \(a == 3) \(b > 1000)")
        note(String(reflecting: a))
    }
    run("completions") { note("\(Subscribers.Completion<Oops>.finished) \(Subscribers.Completion<Oops>.failure(.one)) \(Subscribers.Completion<Oops>.failure(.one) == .failure(.one))") }
    run("names") {
        note("\(Just(1)) \(Fail<Int, Oops>(error: .one)) \(Empty<Int, Never>()) \([1, 2].publisher) \([1, 2].publisher.map { $0 }) \(Just(1).eraseToAnyPublisher()) \(PassthroughSubject<Int, Never>()) \(CurrentValueSubject<Int, Never>(1)) \(AnySubscriber<Int, Never>()) \(Optional(1).publisher)")
    }
    run("types") {
        note("\(type(of: Just(1).map { $0 })) \(type(of: [1].publisher.map { $0 })) \(type(of: Just(1).tryMap { $0 })) \(type(of: [1, 2].publisher.filter { $0 > 1 })) \(type(of: Just(1).setFailureType(to: Oops.self))) \(type(of: [1].publisher.collect())) \(type(of: [1].publisher.prefix(1))) \(type(of: [1].publisher.first()))")
    }
}

func failing() {
    through("tryMap fails", end: .failure(.one)) { $0.tryMap { $0 } }
    through("tryScan") { $0.tryScan(0) { if $1 == 2 { throw Oops.two }; return $0 + $1 } }
    through("tryCompactMap") { $0.tryCompactMap { if $0 == 3 { throw Oops.two }; return $0 > 1 ? $0 : nil } }
    through("tryRemoveDuplicates") { $0.tryRemoveDuplicates { if $1 == 3 { throw Oops.two }; return $0 == $1 } }
    through("tryReduce") { $0.tryReduce(0) { if $1 == 3 { throw Oops.two }; return $0 + $1 } }
    through("tryDrop") { $0.tryDrop { if $0 == 3 { throw Oops.two }; return $0 < 2 } }
    through("tryPrefix") { $0.tryPrefix { if $0 == 3 { throw Oops.two }; return $0 < 9 } }
    through("tryFirst") { $0.tryFirst { if $0 == 3 { throw Oops.two }; return $0 > 9 } }
    through("tryLast") { $0.tryLast { if $0 == 3 { throw Oops.two }; return $0 > 9 } }
    through("tryContains") { $0.tryContains { if $0 == 3 { throw Oops.two }; return $0 > 9 } }
    through("tryAllSatisfy") { $0.tryAllSatisfy { if $0 == 3 { throw Oops.two }; return $0 < 9 } }
    through("tryCatch", [1], end: .failure(.one)) { $0.tryCatch { (e) -> Just<Int> in throw e } }
    through("first of none", []) { $0.first() }
    through("last of none", []) { $0.last() }
    through("max of none", []) { $0.max() }
    through("count, fails", end: .failure(.two)) { $0.count() }
    run("retries") {
        var n = 0
        let d = Deferred { () -> AnyPublisher<Int, Oops> in n += 1; note("try\(n)"); return n < 3 ? [n, n].publisher.setFailureType(to: Oops.self).append(Fail<Int, Oops>(error: .one)).eraseToAnyPublisher() : Just(33).setFailureType(to: Oops.self).eraseToAnyPublisher() }
        d.retry(1).subscribe(Ear()); n = 0; d.retry(5).subscribe(Ear())
    }
    run("encode and decode") {
        struct One: Codable { var a: Int }
        let c = Just(One(a: 4)).encode(encoder: JSONEncoder()).map { String(decoding: $0, as: UTF8.self) }.sink(receiveCompletion: { note("\($0)") }, receiveValue: { note($0) })
        let d = Just(Data("{\"a\":5}".utf8)).decode(type: One.self, decoder: JSONDecoder()).sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0.a)") })
        let e = Just(Data("{".utf8)).decode(type: One.self, decoder: JSONDecoder()).sink(receiveCompletion: { if case .failure(let e) = $0 { note("\(type(of: e))") } }, receiveValue: { _ in })
        _ = (c, d, e)
    }
}

func many() {
    typealias S = PassthroughSubject<Int, Oops>
    run("combineLatest") { let a = S(), b = S(), e = Ear<(Int, Int), Oops>(); a.combineLatest(b).subscribe(e); a.send(1); a.send(2); b.send(10); a.send(3); b.send(20); a.send(completion: .finished); b.send(30); b.send(completion: .finished) }
    run("combineLatest with a map") { let a = S(), b = S(), c = S(); let k = a.combineLatest(b, c) { $0 + $1 + $2 }.sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0)") }); a.send(1); b.send(2); c.send(3); b.send(5); c.send(completion: .failure(.two)); a.send(9); _ = k }
    run("combineLatest, one ends with none") { let a = S(), b = S(); let k = a.combineLatest(b).sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0)") }); a.send(1); b.send(completion: .finished); a.send(2); note("|"); a.send(completion: .finished); _ = k }
    run("zip") { let a = S(), b = S(), e = Ear<(Int, Int), Oops>(); a.zip(b).subscribe(e); a.send(1); a.send(2); b.send(10); b.send(20); a.send(3); a.send(completion: .finished); note("|"); b.send(30); note("|"); b.send(40); b.send(completion: .finished) }
    run("zip, ends when nothing waits") { let a = S(), b = S(), e = Ear<(Int, Int), Oops>(); a.zip(b).subscribe(e); a.send(1); b.send(10); a.send(completion: .finished); note("|"); b.send(20) }
    run("merge") { let a = S(), b = S(), c = S(), e = Ear<Int, Oops>(); a.merge(with: b, c).subscribe(e); a.send(1); b.send(2); a.send(completion: .finished); c.send(3); b.send(completion: .finished); c.send(completion: .finished); c.send(4) }
    run("merge many") { let a = S(), b = S(), e = Ear<Int, Oops>(); Publishers.MergeMany(a, b).subscribe(e); a.send(1); b.send(2); b.send(completion: .failure(.one)); a.send(3) }
    run("merge, asked for one") { let a = S(), b = S(), e = Ear<Int, Oops>("", .max(1)); a.merge(with: b).subscribe(e); a.send(1); b.send(2); note("|"); e.link?.request(.max(1)); a.send(3); b.send(4) }
    run("flatMap") { let a = PassthroughSubject<S, Oops>(), x = S(), y = S(), e = Ear<Int, Oops>(); a.flatMap { $0 }.subscribe(e); a.send(x); x.send(1); a.send(y); x.send(2); y.send(3); a.send(completion: .finished); x.send(completion: .finished); y.send(4); y.send(completion: .finished) }
    run("flatMap fails inside") { let a = PassthroughSubject<S, Oops>(), x = S(), e = Ear<Int, Oops>(); a.flatMap { $0 }.subscribe(e); a.send(x); x.send(completion: .failure(.two)); a.send(S()) }
    run("switchToLatest") { let a = PassthroughSubject<S, Oops>(), x = S(), y = S(), e = Ear<Int, Oops>(); a.switchToLatest().subscribe(e); a.send(x); x.send(1); a.send(y); x.send(2); y.send(3); a.send(completion: .finished); note("|"); y.send(completion: .finished) }
    run("drop until") { let a = S(), b = S(), e = Ear<Int, Oops>(); a.drop(untilOutputFrom: b).subscribe(e); a.send(1); b.send(0); a.send(2); b.send(completion: .finished); a.send(3); a.send(completion: .finished) }
    run("drop until, never") { let a = S(), b = S(), e = Ear<Int, Oops>(); a.drop(untilOutputFrom: b).subscribe(e); a.send(1); b.send(completion: .finished); note("|"); a.send(2) }
    run("catch") { let a = S(), e = Ear<Int, Never>(); a.catch { e in note("caught(\(e))"); return [8, 9].publisher }.subscribe(e); a.send(1); a.send(completion: .failure(.one)); a.send(2) }
    run("share") {
        let d = Deferred { () -> AnyPublisher<Int, Oops> in note("made"); return S().prepend(1).eraseToAnyPublisher() }, s = d.share()
        let a = Ear<Int, Oops>("a"), b = Ear<Int, Oops>("b"); s.subscribe(a); s.subscribe(b); a.cancel(); b.cancel(); note("|"); s.subscribe(Ear("c"))
    }
    run("multicast") {
        let m = [1, 2].publisher.multicast { PassthroughSubject<Int, Never>() }
        m.subscribe(Ear("a")); m.subscribe(Ear("b")); note("|"); let c = m.connect(); note("|"); m.subscribe(Ear("c")); _ = c
    }
    run("makeConnectable") { let j = [1, 2].publisher.makeConnectable(); j.subscribe(Ear("a")); note("|"); let c = j.connect(); let k = [5].publisher.makeConnectable().autoconnect().sink { note("\($0)") }; _ = (c, k) }
    run("measure") { let a = S(); let k = a.measureInterval(using: ImmediateScheduler.shared).sink(receiveCompletion: { note("\($0)") }, receiveValue: { note("\($0.magnitude)") }); a.send(1); a.send(2); a.send(completion: .finished); _ = k }
}

func printed() {
    run("print") { let k = [1, 2].publisher.print("p", to: Lines()).sink { _ in }; _ = k }
    run("print without a name") { let e = Ear<Int, Oops>("", .max(1), more: .max(1)); let s = PassthroughSubject<Int, Oops>(); s.print(to: Lines()).subscribe(e); s.send(1); s.send(completion: .failure(.one)) }
    run("print, cancelled") { let s = PassthroughSubject<Int, Oops>(), e = Ear<Int, Oops>("", .max(3)); s.print("x", to: Lines()).subscribe(e); s.send(1); e.link?.request(.max(2)); e.link?.cancel(); e.link?.cancel(); s.send(2) }
    run("print above and below") { let s = PassthroughSubject<Int, Never>(); let k = s.print("u", to: Lines()).map { $0 * 2 }.filter { $0 > 2 }.print("d", to: Lines()).first().sink { _ in }; s.send(1); s.send(2); s.send(3); _ = k }
}

demand()
plain()
failing()
many()
printed()
