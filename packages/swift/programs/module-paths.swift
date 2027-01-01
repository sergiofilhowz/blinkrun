// A module at the start of a key path, and paths with an operator between them
import Darwin
import Foundation
print(\Darwin.timeval.tv_sec == \timeval.tv_sec)
print(timeval(tv_sec: 3, tv_usec: 4)[keyPath: \Darwin.timeval.tv_sec])
let p: KeyPath<sockaddr_in, in_port_t> = \Darwin.sockaddr_in.sin_port
print([timeval(tv_sec: 3, tv_usec: 4)].map(\Darwin.timeval.tv_usec), [timespec(tv_sec: 1, tv_nsec: 2)].map(\timespec.tv_nsec), sockaddr_in()[keyPath: p])
print([1, 2].map(\Swift.Int.description), \Swift.String.count == \String.count, \String.count != \String.utf8.count)
struct lower { struct inner { var x = 1 }; var at = inner() }
print(lower()[keyPath: \lower.at.x], [lower.inner(x: 5)].map(\lower.inner.x), \Foundation.URL.path == \URL.path)
var t = timeval(); t[keyPath: \Darwin.timeval.tv_sec] = 9; print(t.tv_sec)
