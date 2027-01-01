// What a `case` may say beside the type of the value, by a `~=` of the program; cases that are named as words of the language
enum Keyword {
    case `self`, `Self`, `init`, other
    init?(_ s: String) {
        switch s {
        case "self": self = .self
        case "Self": self = .Self
        case "init": self = .`init`
        default: return nil
        }
    }
}
struct Token { var word: Keyword?; var text = "" }
enum Spec {
    case keyword(Keyword), identifier, any
    static func ~= (spec: Spec, token: Token) -> Bool {
        switch spec {
        case .keyword(let k): return token.word == k
        case .identifier: return token.word == nil
        case .any: return true
        }
    }
}
extension UInt8? {
    static func ~= (s: Unicode.Scalar, i: Self) -> Bool { i == UInt8(ascii: s) }
}
func say(_ t: Token) -> String {
    switch t {
    case .keyword(.self), .keyword(.Self): return "self"
    case .keyword(.`init`): return "init"
    case .identifier: return "name"
    default: return "rest"
    }
}
func sign(_ b: UInt8?) -> String {
    switch b {
    case "*": return "star"
    case "/", "\\": return "slash"
    case nil: return "end"
    case 10: return "line"
    default: return "other"
    }
}
func plain(_ b: UInt8) -> String {
    switch b {
    case "*": return "star"
    case 7: return "bell"
    default: return "other"
    }
}
func patterns() {
    print([Keyword.`self`, .Self, .`init`, nil, .other].map { say(Token(word: $0)) })
    print([42, 47, nil, 10, 65].map(sign), [42, 7, 1].map(plain))
    print(Keyword("self")!, Keyword("Self") as Any, Keyword.`self`, Keyword.self)
    if case .identifier = Token() { print("a name") }
}
patterns()
