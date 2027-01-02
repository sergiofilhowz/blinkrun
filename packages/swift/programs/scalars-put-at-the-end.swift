// A text that grows a scalar at a time through its view takes as long as it is long, not as long as its square.
func quoted(_ s: String) -> String {
    var out = "\""
    for c in s.unicodeScalars {
        switch c {
        case "\"": out += "\\\""
        case "\n": out += "\\n"
        default: out.unicodeScalars.append(c)
        }
    }
    return out + "\""
}
print(quoted("a \"word\" é 🇧🇷\nand more"))
let long = String(repeating: "né ", count: 400_000)
let q = quoted(long)
print(q.utf8.count, q.unicodeScalars.count, q.hasSuffix("né \""))
var a = "ab"
let b = a
a.unicodeScalars.append("c")
a.unicodeScalars.insert("x", at: a.startIndex)
a.unicodeScalars.removeLast()
print(a, b)
struct Held { var text = "one"; var all: [String] = ["two", "three"] }
var h = Held()
h.text.unicodeScalars.append("!")
h.all[1].unicodeScalars.append(contentsOf: "é?".unicodeScalars)
print(h.text, h.all)
enum Wrong: Error { case here }
func cut(_ v: inout String.UnicodeScalarView) throws { v.append("z"); throw Wrong.here }
do { try cut(&h.text.unicodeScalars) } catch { print("thrown", h.text) }
