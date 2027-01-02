// `@_nonoverride`: a member of its own that hides the one above, of another type.
class Shelf {
    var top: Int?
    var label: String? { "shelf" }
    func give() -> Int? { top }
}
class Full: Shelf {
    @_nonoverride var top: Int { get { super.top ?? 0 } set { super.top = newValue } }
    @_nonoverride var label: String { "full " + (super.label ?? "") }
}
class Fuller: Full {
    override var top: Int { get { super.top + 1 } set { super.top = newValue * 10 } }
}
let f = Full()
print(f.top + 1, (f as Shelf).top as Any, f.label.count)
f.top += 5
print(f.top, (f as Shelf).top as Any, f.give() as Any, (f as Shelf).label as Any)
let g = Fuller()
g.top += 2
print(g.top, (g as Full).top, (g as Shelf).top as Any)
f.top += 3
print(f.top)
