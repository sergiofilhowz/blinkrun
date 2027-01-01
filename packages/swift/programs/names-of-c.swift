// A property goes before a type of C that is called as it is.
import Foundation

struct Entry { var extends: String?; var error = "none" }
struct Holder {
    let entry: Entry?, stat: [Int]?, tm = 5
    func say() -> String {
        if let parent = entry?.extends { return "from \(parent), \(stat?.count ?? 0), \([tm].first!), \((tm).description)" }
        return entry?.error ?? "no entry"
    }
}
print(Holder(entry: Entry(extends: "a"), stat: [1, 2]).say())
print(Holder(entry: Entry(), stat: nil).say(), Holder(entry: nil, stat: nil).say())
func sized(entry: Entry?) -> Int { [entry].count + (entry?.error.count ?? 0) }
print(sized(entry: nil), sized(entry: Entry()))
print(MemoryLayout<stat>.size > 0, [stat]().count, stat().st_size)
