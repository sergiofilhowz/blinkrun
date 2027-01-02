// `#Predicate` with an `if` whose ends say `return`, or don't
import Foundation
struct Land { var name = "" }
func found(_ p: Predicate<Land>) -> [Bool] { ["xAbc", "abc", ""].map { (try? p.evaluate(Land(name: $0))) ?? false } }
for search in ["ab", ""] {
    print(found(#Predicate { land in
        if search.isEmpty { return true } else { return land.name.localizedStandardContains(search) }
    }))
    print(found(#Predicate<Land> { land in
        if search.isEmpty {
            return true
        } else if land.name.isEmpty {
            return false
        } else {
            return land.name.contains(search)
        }
    }))
    print(found(#Predicate { land in if search.isEmpty { false } else { land.name.starts(with: search) } }))
}
// What is given to it may be nothing, and is asked only then.
func among(_ names: [String]?, _ text: String?) -> [[Bool]] {
    [found(#Predicate { land in names?.contains(land.name) == true }), found(#Predicate { land in text?.contains(land.name) ?? true })]
}
print(among(["abc"], "xabcx"), among(nil, nil))
