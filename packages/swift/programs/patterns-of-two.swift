// One `~=` for each of two types that are matched against the same kind of pattern
enum Keyword { case prefix, infix }
struct TokenSpec { let k: Keyword
    static func keyword(_ k: Keyword) -> TokenSpec { TokenSpec(k: k) }
    static func ~= (s: TokenSpec, t: Token) -> Bool { t.name == s.k }
    static func ~= (s: TokenSpec, t: Lexeme) -> Bool { t.name == s.k }
}
struct Token { let name: Keyword }
struct Lexeme { let name: Keyword }
func said(_ t: Token) -> Int { switch t { case .keyword(.prefix), .keyword(.infix): return 1; default: return 2 } }
func whole(_ t: Lexeme) -> Int { switch t { case TokenSpec.keyword(.prefix): return 1; default: return 2 } }
func short(_ t: Lexeme) -> Int { switch t { case .keyword(.prefix): return 1; default: return 2 } }
print(said(Token(name: .infix)), whole(Lexeme(name: .infix)), short(Lexeme(name: .prefix)))
