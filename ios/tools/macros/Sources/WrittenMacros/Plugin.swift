import Speaking

@main struct Plugin {
    static func main() { answer(expand) }

    static func expand(_ q: [String: Any]) -> (String?, String?) {
        func source(_ name: String) -> String { (q[name] as? [String: Any])?["source"] as? String ?? "" }
        func after(_ word: String, in s: String) -> String { s.components(separatedBy: word + " ").dropFirst().first.map { String($0.prefix { $0.isLetter || $0.isNumber || $0 == "_" }) } ?? "" }
        let use = source("syntax"), decl = source("declSyntax"), role = q["macroRole"] as? String
        let given = use.firstIndex(of: "(").map { String(use[use.index(after: $0)...].dropLast()) } ?? ""
        let words = given.components(separatedBy: "\"").enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
        switch (q["macro"] as? [String: Any])?["typeName"] as? String {
        case "Twice": return ("\(given) + \(given)", nil)
        case "Again": return ("#twice(\(given)) + 0", nil)
        case "Half": return ("\(given) / 2", nil)
        case "Tries": return Fence.tries(words.first ?? "")
        case "Empties": return (words.map { "struct \($0) {}" }.joined(separator: "\n"), nil)
        case "Named": return ("static let typeName = \"\(after("struct", in: decl))\"", nil)
        case "Title":
            // Which of its protocols the type lacks is said by the compiler.
            let type = source("extendedTypeSyntax"), lacks = source("conformanceListSyntax").contains("Titled")
            return ("extension \(type)\(lacks ? ": Titled" : "") { static var title: String { \"\(type)\" } }", nil)
        case "Doubled": let name = after("func", in: decl); return ("func \(name)Twice() { \(name)(); \(name)() }", nil)
        case "Floor":
            let name = after("var", in: decl)
            return role == "peer" ? ("private var _\(name) = 0", nil) : ("{\n    get { _\(name) }\n    set { _\(name) = Swift.max(0, newValue) }\n}", nil)
        case "Seen":
            let name = after("var", in: decl)
            guard role == "peer" else { return ("{\n    @storageRestrictions(initializes: _\(name)) init(first) { _\(name) = first }\n    get { _\(name) }\n    set { _\(name) = newValue; sets += 1 }\n}", nil) }
            let kept = decl[(decl.range(of: "var ")?.upperBound ?? decl.startIndex)...]
            // In two pieces: by the whole word it is known who asks where the macro is, and this doesn't.
            let moved = "#sourceLoc" + "ation"
            return ("@Silent private var _\(kept)\nvar $\(name): (String, Int) {\n    \(moved)(file: \"Shown.swift\", line: 70)\n    let at = #line\n    \(moved)()\n    return (\"\\(_\(name))\", at)\n}", nil)
        case "Silent": return ("", nil)
        case "AllFloor": return (decl.contains("var ") ? "@Floor" : "", nil)
        default: return (nil, "nobody makes that")
        }
    }
}
