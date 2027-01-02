// An operator that assigns may ask for its right side only where it needs it.
infix operator ?=: AssignmentPrecedence
infix operator ||=: AssignmentPrecedence
extension Optional {
    static func ?= (lhs: inout Optional, rhs: @autoclosure () -> Optional) { if lhs == nil { lhs = rhs() } }
}
func ||= (lhs: inout Bool, rhs: @autoclosure () throws -> Bool) rethrows { if !lhs { lhs = try rhs() } }

struct Page { var title: String?, seen = false }
func word(_ s: String) -> String { print("asked for", s); return s }
struct Fault: Error {}
func fails() throws -> Bool { throw Fault() }


func operatorsThatAssignLater() throws {
    var title: String?
    title ?= "one"
    title ?= word("two")
    var other: String?
    other ?= nil
    other ?= word("three")
    print(title as Any, other as Any)
    var page: Page? = Page(), none: Page?
    page?.title ?= word("four")
    none?.title ?= word("five")
    print(page as Any, none as Any)
    var seen = true
    try seen ||= fails()
    var unseen = false
    do { try unseen ||= fails() } catch { print(error) }
    unseen ||= title == "one"
    print(seen, unseen)
}
try operatorsThatAssignLater()
