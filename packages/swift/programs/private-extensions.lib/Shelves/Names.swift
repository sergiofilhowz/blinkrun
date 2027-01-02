func named(_ all: [String]) -> String { all.joined(separator: " and ") }
let size = 7
extension Shelf { public func all() -> String { named(books) + ", \(size)" } }
