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
