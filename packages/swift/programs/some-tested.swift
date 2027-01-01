// A value that is tested for nil and is written as a member of no named type: `.some(…)`.
let version = "3.54.1"
guard let splits = .some(version.split(separator: ".", maxSplits: 3)), splits.count == 3, let major = Int(splits[0]) else { fatalError() }
print(splits, major)
if let n = .some(3), n > 2 { print(n) }
func f() -> Any? { "3.1.0" }
func g() -> Int {
    guard let version = f() as? String,
          let splits = .some(version.split(separator: ".", maxSplits: 3)), splits.count == 3,
          let major = Int(splits[0]), let minor = Int(splits[1]), let point = Int(splits[2]) else {
        return 0
    }
    return major * 100 + minor * 10 + point
}
print(g())
