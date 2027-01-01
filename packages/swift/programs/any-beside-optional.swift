// What `??` gives where any value, or none, may go
func anyOrNone() {
    let none: Bool? = nil, some: Int? = 3
    var d: [String: Any?] = [:]
    d["a"] = none ?? true
    d["b"] = some ?? 4
    let x: Any? = none ?? "x", y: Any = some ?? "y", z: Any?? = none ?? false
    print(d["a"] as Any, d["b"] as Any, x as Any, y, z as Any)
}
anyOrNone()
