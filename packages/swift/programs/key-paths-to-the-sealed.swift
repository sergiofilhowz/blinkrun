// Which class a key path is of whose setter can't be reached from where it stands: who may write doesn't count, whether it can be written does. The Mac's output.
import Foundation
struct Box { private(set) var plain = 1; private(set) var watched = 1 { didSet {} }; private(set) var made: Int { get { plain } set { plain = newValue } }; fileprivate(set) var near = 1; let fixed = 1; var open = 1; private(set) lazy var late = 1; private(set) subscript(i: Int) -> Int { get { plain } set { plain = newValue } }; private(set) var inner = Inner() }
struct Inner { var n = 1; private(set) var m = 1 }
class Kept { private(set) var plain = 1; private(set) var watched = 1 { didSet {} }; private(set) var made: Int { get { plain } set { plain = newValue } }; private(set) final var last = 1; let fixed = 1; var open = 1; var box = Box(); private(set) var sealed = Box(); let same = Box() }
final class Last { private(set) var plain = 1; private(set) var watched = 1 { didSet {} }; var box = Box(); private(set) var sealed = Box(); private(set) weak var weakly: Last? }
@propertyWrapper struct Wrap { var wrappedValue = 1 }
struct Wrapped { @Wrap var a; @Wrap private(set) var b }
func kind<R, V>(_ k: KeyPath<R, V>) -> String { k is ReferenceWritableKeyPath<R, V> ? "reference" : k is WritableKeyPath<R, V> ? "writable" : "read" }
struct Gen<T> { private(set) var plain: T; let fixed: T; var open: T }
func inGeneric<T>(_ t: T) -> [String] { [kind(\Gen<T>.plain), kind(\Gen<T>.fixed), kind(\Gen<T>.open)] }
func go() {
    print("struct", kind(\Box.plain), kind(\Box.watched), kind(\Box.made), kind(\Box.near), kind(\Box.fixed), kind(\Box.open), kind(\Box.[1]), kind(\Box.inner), kind(\Box.inner.n), kind(\Box.inner.m))
    print("class", kind(\Kept.plain), kind(\Kept.watched), kind(\Kept.made), kind(\Kept.last), kind(\Kept.fixed), kind(\Kept.open), kind(\Kept.box.plain), kind(\Kept.box.open), kind(\Kept.sealed), kind(\Kept.sealed.open), kind(\Kept.same), kind(\Kept.same.open))
    print("final", kind(\Last.plain), kind(\Last.watched), kind(\Last.box.open), kind(\Last.sealed.open), kind(\Last.weakly))
    print("wrapped", kind(\Wrapped.a), kind(\Wrapped.b))
    print("generic", inGeneric(1), inGeneric("a"))
    print("others", kind(\[Int].count), kind(\[Int].first), kind(\[Int].[0]), kind(\[String: Int].["a"]), kind(\(Int, Int).0), kind(\Int.self), kind(\Int?.!), kind(\CGPoint.x), kind(\CGRect.width), kind(\URLRequest.httpMethod), kind(\URL.path), kind(\Notification.name), kind(\DateComponents.year), kind(\NSMutableURLRequest.httpMethod), kind(\Range<Int>.lowerBound), kind(\Progress.totalUnitCount), kind(\Progress.fractionCompleted))
    var x = Box(); if let k = (\Box.plain as KeyPath<Box, Int>) as? WritableKeyPath<Box, Int> { x[keyPath: k] = 9 }; print(x.plain)
    let l = Last(); if let k = (\Last.plain as KeyPath<Last, Int>) as? ReferenceWritableKeyPath<Last, Int> { l[keyPath: k] = 9 }; print(l.plain)
    print(type(of: (\Kept.box).appending(path: \.open)), type(of: (\Box.inner).appending(path: \.n)), type(of: (\Box.inner).appending(path: \.m)), type(of: (\Kept.same).appending(path: \.open)))
}
go()
