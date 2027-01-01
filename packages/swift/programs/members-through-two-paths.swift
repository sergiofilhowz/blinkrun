// A member found by a key path in what itself finds its members by one
struct Inside { var count: Int?; var text = "a" }
@dynamicMemberLookup struct Middle {
    var inside = Inside(), own = 1
    subscript<V>(dynamicMember m: WritableKeyPath<Inside, V>) -> V { get { inside[keyPath: m] } set { inside[keyPath: m] = newValue } }
}
@dynamicMemberLookup final class Outside {
    var middle = Middle()
    subscript<V>(dynamicMember m: WritableKeyPath<Middle, V>) -> V { get { middle[keyPath: m] } set { middle[keyPath: m] = newValue } }
}
func membersThroughTwoPaths() {
    let e = Outside()
    e.own = 2; e.count = 3
    e.text = "b"
    e.text += "c"
    print("\(e.count as Any) \(e.text) \(e.own)")
    let l = [Outside()]
    l[0].count = 5; l[0].count? += 1
    print("\(l[0].count!) \(l[0].middle.inside)")
    var m = Middle()
    m.count = 1
    m[keyPath: \.count] = 2
    let k: WritableKeyPath<Middle, Int?> = \.count
    m[keyPath: k]? += 3
    print("\(m)")
}
membersThroughTwoPaths()
