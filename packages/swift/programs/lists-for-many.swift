// What a function of any number of `Any` is given by a list of `Any` alone
import Foundation
func kinds(_ a: [Any]) -> String { "\(a.count)" + a.map { " \(type(of: $0))" }.joined(separator: ",") }
func oneOf(_ a: Any...) -> String { kinds(a) }
func twoOf(_ a: Any..., sep: String = "-") -> String { kinds(a) }
func after(_ n: Int, _ a: Any...) -> String { kinds(a) }
func labelled(x a: Any...) -> String { kinds(a) }
func anyT<T>(_ a: T...) -> String { "\(a.count) \(T.self)" }
func maybeOf(_ a: Any?...) -> String { kinds(a.map { $0 as Any }) }
func objectsOf(_ a: AnyObject...) -> String { "\(a.count)" }
func hashed(_ a: AnyHashable...) -> String { "\(a.count)" }
struct Takes {
    let said: String
    init(_ a: Any...) { said = kinds(a) }
    subscript(_ a: Any...) -> String { kinds(a) }
    func call(_ a: Any...) -> String { kinds(a) }
    static func of(_ a: Any...) -> String { kinds(a) }
}
func listsForMany() {
    let d: [Any] = [1, "a"], e: [Any] = [], i = [1, 2], n: [Any?] = [1, nil], dd: [[Any]] = [[1], [2]], o: [Any]? = [1, 2], h: [AnyHashable] = [1, 2], ob: [AnyObject] = [NSObject(), NSObject()]
    let f: (Any...) -> String = oneOf
    print("one \(oneOf(d)) | \(oneOf(e)) | \(oneOf([1, "a"])) | \(oneOf(i)) | \(oneOf(n)) | \(oneOf(dd)) | \(oneOf((d))) | \(oneOf(d as Any)) | \(oneOf(o as Any)) | \(oneOf([1, "a"] as [Any])) | \(oneOf(d + d)) | \(oneOf(d, d)) | \(oneOf([d]))")
    print("two \(twoOf(d)) | \(twoOf(d, sep: "")) | after \(after(1, d)) | labelled \(labelled(x: d)) | closure \(f(d))")
    print("made \(Takes(d).said) | \(Takes()[d]) | \(Takes().call(d)) | \(Takes.of(d))")
    print("T \(anyT(d)) | \(anyT(i)) | maybe \(maybeOf(n)) | \(maybeOf(d)) | \(maybeOf([1, nil])) | objects \(objectsOf(ob as AnyObject)) | hashed \(hashed(h)) | \(hashed(i))")
    var s = ""
    Swift.print(d, to: &s); Swift.print(d, d, to: &s); Swift.debugPrint(d, to: &s); Swift.print(e, to: &s)
    print(s + String(format: "%d %d", arguments: [1, 2]))
    let all: [Any] = [oneOf].map { $0(d) }
    print("\(all)")
}
listsForMany()
