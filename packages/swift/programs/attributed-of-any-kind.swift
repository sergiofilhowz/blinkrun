// A part of whatever text with attributes it is, a whole one or a part itself
import Foundation
func whole(_ s: some AttributedStringProtocol) -> AttributedString { AttributedString(s[s.startIndex..<s.endIndex]) }
func rest(_ s: some AttributedStringProtocol, _ n: Int) -> String { String(s[s.index(s.startIndex, offsetByCharacters: n)...].characters) }
func first(_ s: some AttributedStringProtocol, _ n: Int) -> String { String(s[..<s.index(s.startIndex, offsetByCharacters: n)].characters) }
var t = AttributedString("one two three"); t[t.range(of: "two")!].link = URL(string: "a:b")
let part = t[t.range(of: "two three")!]
print(whole(t) == t, String(whole(part).characters), whole(part).runs.count, rest(part, 4), first(part, 3), first(t, 3), part[part.startIndex...].runs.count)
