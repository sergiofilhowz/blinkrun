import Combine
import Foundation
struct P: Codable, Equatable { var a: Int }
func read<D: TopLevelDecoder>(_ d: D, _ i: D.Input) throws -> P { try d.decode(P.self, from: i) }
func write<E: TopLevelEncoder>(_ e: E, _ p: P) throws -> E.Output { try e.encode(p) }
let text = try write(JSONEncoder(), P(a: 3))
print(String(decoding: text, as: UTF8.self), try read(JSONDecoder(), text), try read(PropertyListDecoder(), write(PropertyListEncoder(), P(a: 4))))
var all: Set<AnyCancellable> = []
func end(_ c: Subscribers.Completion<any Error>) { if case .failure(let e) = c { print("failed", e is DecodingError) } else { print("finished") } }
let s = PassthroughSubject<Data, Never>()
s.decode(type: P.self, decoder: JSONDecoder()).sink(receiveCompletion: end) { print($0) }.store(in: &all)
s.send(text); s.send(Data("{}".utf8)); s.send(text); s.send(completion: .finished)
Just(P(a: 5)).encode(encoder: JSONEncoder()).sink(receiveCompletion: end) { print(String(decoding: $0, as: UTF8.self)) }.store(in: &all)
let n = PassthroughSubject<Int, Never>()
n.tryMap { x -> Int in if x > 2 { throw CancellationError() }; return x * 2 }.sink(receiveCompletion: { print($0) }) { print($0) }.store(in: &all)
for i in 1...4 { n.send(i) }
