// What a class may leave out of a protocol, where many things of it have one name: the arguments say which is meant.
import Foundation
@objc protocol Q {
    @objc optional func f(_ a: Int, one: Int)
    @objc optional func f(_ a: Int, two: Int) -> Int
    @objc optional func f(_ a: Int, many: [Int]) -> Int
    @objc optional func f(_ a: Int, three: String) -> String?
    @objc optional func f(_ a: Int)
}
class A: NSObject, Q { func f(_ a: Int, one: Int) { print("one", a, one) }; func f(_ a: Int, two: Int) -> Int { a + two }; func f(_ a: Int, many: [Int]) -> Int { a + many.count } }
final class Told: NSObject, URLSessionDataDelegate {
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { print("data", data.count) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) { print("complete", error == nil) }
    func urlSession(_ s: URLSession, didBecomeInvalidWithError error: (any Error)?) { print("invalid", error == nil) }
}
final class Asks {
    let q: (any Q)? = A(), r: any Q = A()
    func all() throws {
        q?.f?(1, one: 2); r.f?(1, one: 2)
        print(r.f?(1, two: 2) as Any, q?.f?(1, two: 2) as Any, r.f?(1, three: "a") as Any, r.f?(1) as Any, r.f?(1, many: [0, 1]) as Any, q?.f?(1, many: []) ?? -1)
        let told = { self.q?.f?(1, one: 2) }, gives = { self.r.f?(1, two: 2) }, many = { self.q?.f?(1, many: [0, 1]) }
        told(); print(gives() as Any, many() as Any)
        if let n = q?.f?(2, two: 3), n > 4, let m = r.f?(0, many: [1]) { print(n, m) }
    }
    func session() throws {
        let told = Told(), s = URLSession(configuration: .ephemeral, delegate: told, delegateQueue: nil), task = s.dataTask(with: URL(string: "http://127.0.0.1:1/")!)
        let d: any URLSessionDataDelegate = told
        d.urlSession?(s, dataTask: task, didReceive: Data([1, 2, 3]))
        d.urlSession?(s, task: task, didCompleteWithError: nil)
        (s.delegate as? any URLSessionDataDelegate)?.urlSession?(s, dataTask: task, didReceive: Data())
        s.delegate?.urlSession?(s, didBecomeInvalidWithError: nil)
        print(d.urlSession?(s, taskIsWaitingForConnectivity: task) as Any)
        let invalid = { s.delegate?.urlSession?(s, didBecomeInvalidWithError: URLError(.badURL)) }, complete = { d.urlSession?(s, task: task, didCompleteWithError: nil) }
        invalid(); complete()
        [Data([1]), Data()].forEach { d.urlSession?(s, dataTask: task, didReceive: $0) }
    }
}
try Asks().all(); try Asks().session()
