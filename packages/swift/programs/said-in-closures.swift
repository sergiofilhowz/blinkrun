// What a closure changes in place is of the type it says; ranges between members without a name for their type
let s: Substring = "ab\nc"
let p = s.reduce(into: (0, 0)) { (position: inout (line: Int, column: Int), character: Character) in
    if character.isNewline { position.line += 1; position.column = 0 } else { position.column += 1 } }
print(p.line, p.column)
extension UTF8.CodeUnit { var isHex: Bool { (.init(ascii: "0") ... .init(ascii: "9")).contains(self) || (.init(ascii: "a") ... .init(ascii: "f")).contains(self) } }
print(("a" as Character).utf8.first!.isHex, ("g" as Character).utf8.first!.isHex)
func filled() { let some: _! = [1, 2].first; print(some as Any) }
filled()
