public struct Shelf { public var books: [String]; public init(books: [String]) { self.books = books } }
private extension Shelf { func named(_ n: [Int]) -> String { "the shelf's own \(n)" } }
fileprivate extension Shelf { var size: Int { -1 } }
extension Shelf { public func own() -> String { named([1]) + " \(size)" } }
