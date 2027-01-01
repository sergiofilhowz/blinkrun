// `==` where only one side is an optional, and lists whose elements are optionals on one side
let some: Set<String>? = ["a"], open: Set<String?> = ["a"]
let maybe: [Int]? = [1], holes: [Int?] = [1], both: [Int?]? = [1], plain = [1]
print(some == open, open == some, maybe == holes, holes == maybe, maybe != holes)
print(plain == holes, both == maybe, both == plain)

// `.some` and `.none` beside what isn't an optional
print(3.0.isNaN == .some(true), 3.0.isNaN == .none, plain != .none)
let yes: Bool? = true
print(yes == .some(true))
enum Shade: Equatable { case none, some(Int) }
let shade = Shade.none, no: Shade? = nil
print(shade == .none, shade == .some(3), no == .none, no == .some(.none))
struct Flags: OptionSet { let rawValue: Int; static let none: Flags = [] }
print(Flags.none == .none, Flags(rawValue: 1) == .none)
