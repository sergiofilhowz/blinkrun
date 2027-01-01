// What a class may leave out isn't just there, and where `optional` can be said
import Foundation
@objc protocol Q { @objc optional var n: Int { get set }; @objc optional func f() -> Int; func need() -> Int }
class None: NSObject, Q { func need() -> Int { 1 } }
func a(_ q: any Q) -> Int { q.f() } // refused
func b(_ q: any Q) -> Int { q.n } // refused
func c(_ q: any Q) -> Int { q.need?() } // refused
func d(_ q: any Q) { q.n = 3 } // refused
func e(_ q: None) { q.f?() } // refused
func f(_ q: None) -> Int? { q.n } // refused
func g(_ q: any Q) -> Int { q.f!() }
func h(_ q: any Q) -> Int { q.n! }
func i(_ q: any Q) -> Int? { q.f?() }
func j(_ q: any Q) -> Int { q.f?() } // refused
func k(_ q: any Q) -> Int { q.n + 1 } // refused
func l(_ q: any Q) -> Int { (q.f ?? { 1 })() }
protocol P { optional func f() } // refused
@objc protocol R { optional func f() } // refused
struct S { optional var x: Int } // refused
class T: NSObject { @objc optional func f() {} } // refused
func m(_ q: URLSessionTaskDelegate, _ s: URLSession, _ t: URLSessionTask) { q.urlSession(s, task: t, didCompleteWithError: nil) } // refused
func n(_ q: URLSessionTaskDelegate, _ s: URLSession, _ t: URLSessionTask) { q.urlSession?(s, task: t, didCompleteWithError: nil) }
