// `Box("…")` is the literal as a box only where the box conforms to what a literal asks for.
struct Box<Inside> {
    var inside: Inside
    init(_ inside: Inside) { self.inside = inside }
}
extension Box where Inside == [String] {
    init(_ first: String, _ others: String...) { self.init([first] + others) }
}
extension Box: ExpressibleByUnicodeScalarLiteral where Inside: ExpressibleByUnicodeScalarLiteral {
    init(unicodeScalarLiteral value: Inside.UnicodeScalarLiteralType) {
        self.init(Inside(unicodeScalarLiteral: value))
    }
}
extension Box: ExpressibleByExtendedGraphemeClusterLiteral
where Inside: ExpressibleByExtendedGraphemeClusterLiteral {
    init(extendedGraphemeClusterLiteral value: Inside.ExtendedGraphemeClusterLiteralType) {
        self.init(Inside(extendedGraphemeClusterLiteral: value))
    }
}
extension Box: ExpressibleByStringLiteral where Inside: ExpressibleByStringLiteral {
    init(stringLiteral value: Inside.StringLiteralType) { self.init(Inside(stringLiteral: value)) }
}
typealias Texts = Box<[String]>

// A closure with two names for the one tuple that it is given
func rows<All: Sequence, Key>(_ all: All, by key: KeyPath<All.Element, Key>, _ row: (All.Element) -> String) -> [String] {
    return all.map { "\($0[keyPath: key]) " + row($0) }
}

func fillBoxes() {
    print(Texts("one").inside)
    print(Texts("one", "two").inside)
    print(Box<String>("three").inside)
    let four: Box<String> = "four"
    print(four.inside)
    let some: [String]? = ["a", "b"]
    print(rows(Array((some ?? []).enumerated()), by: \.offset) { _, text in text + "!" })
}
fillBoxes()
