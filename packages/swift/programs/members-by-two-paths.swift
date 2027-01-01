// A type that looks members up by a `KeyPath` and by one that writes: what can't be written to goes by the first
struct Point { var a = 1; let b = 2; var c: Int { 3 }; var o = Held(); let p = Held() }
final class Held { var x = 1; let y = 2; var z: Int { 4 } }
@dynamicMemberLookup struct Two<T> {
    var v: T
    subscript<U>(dynamicMember k: KeyPath<T, U>) -> U { print("read", terminator: " "); return v[keyPath: k] }
    subscript<U>(dynamicMember k: WritableKeyPath<T, U>) -> U {
        get { print("write", terminator: " "); return v[keyPath: k] }
        set { v[keyPath: k] = newValue }
    }
}
@dynamicMemberLookup struct Objects<T> {
    var v: T
    subscript<U>(dynamicMember k: ReferenceWritableKeyPath<T, U>) -> Objects<U> { print("object", terminator: " "); return Objects<U>(v: v[keyPath: k]) }
    subscript<U>(dynamicMember k: KeyPath<T, U>) -> U { print("read", terminator: " "); return v[keyPath: k] }
}
func membersByTwoPaths() {
    var l = Two(v: Point())
    print(l.a); print(l.b); print(l.c)
    l.a = 5
    print(l.v.a); print(l.o.y, l.p.x)
    let r = Objects(v: Held())
    print(r.x.v); print(r.y); print(r.z)
    var a = Two(v: [1, 2, 3])
    print(a[0], a.count, a[0...1])
    a[0] = 7
    print(a[0])
}
membersByTwoPaths()
