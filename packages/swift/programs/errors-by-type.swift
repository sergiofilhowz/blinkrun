import Foundation
enum E: Error, Equatable { case a }
let n = E.a as NSError
let e = n as any Error
print((n as Any) is E, n is E)
let m = NSError(domain: "x", code: 1) as any Error
print(type(of: m))
func g<T: Error>(_ t: T) { print(T.self, type(of: t), type(of: t as any Error)) }
g(n)
let list: [any Error] = [n, E.a]; print(list.map { type(of: $0) })
let opt: (any Error)? = n; print(type(of: opt!))
print(type(of: CocoaError(.fileNoSuchFile) as NSError as any Error), type(of: CocoaError(.fileNoSuchFile) as any Error))
do { throw n } catch { print(type(of: error), error is E, error) }
