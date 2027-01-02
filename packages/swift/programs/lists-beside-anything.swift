// A list of one type beside a value that is of a wider one: the `V` of both is the wider
func put<V>(_ list: Array<V>, _ one: V) -> String { "\(V.self) \(list.count)" }
func pair<U, V>(_ u: U, _ v: V, _ f: (U, V) -> String) -> String { f(u, v) }
func names(_ u: [String], _ any: Any, _ some: any Sequence, _ maybe: String?, _ hashed: AnyHashable) {
    print(put(u, any), put(u, some).suffix(1), put(u, maybe), put(u, hashed), put(u, "z"))
    print(pair(u, any) { u, v in put(u, v) }, pair(u, maybe) { put($0, $1) })
}
names(["a", "b"], 1, [2], nil, 3)
