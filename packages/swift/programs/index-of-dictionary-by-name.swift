enum Index<T: Any>: Comparable {
    case array(Int)
    case dictionary(DictionaryIndex<String, T>)
    case null
    static func == (lhs: Index, rhs: Index) -> Bool {
        switch (lhs, rhs) {
        case (.array(let left), .array(let right)): return left == right
        case (.dictionary(let left), .dictionary(let right)): return left == right
        case (.null, .null): return true
        default: return false
        }
    }
    static func < (lhs: Index, rhs: Index) -> Bool {
        switch (lhs, rhs) {
        case (.array(let left), .array(let right)): return left < right
        case (.dictionary(let left), .dictionary(let right)): return left < right
        default: return false
        }
    }
}
let d: [String: Any] = ["a": 1]
let i = Index<Any>.dictionary(d.startIndex), j = Index<Any>.dictionary(d.endIndex)
print(i == j, i == i, i < j, Index<Any>.array(1) < .array(2), i == .null)
