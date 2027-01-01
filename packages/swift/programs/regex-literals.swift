// The types of literals of regular expressions: what each group gives, by its place and its name.
let plain = /a+b/
print(type(of: plain))
let one = /(\d+)-(\d+)/
print(type(of: one))
if let m = "x 12-345 y".firstMatch(of: one) {
    print(m.0, m.1, m.2, m.output.1)
    let (whole, a, b) = m.output
    print(whole, a, b)
}
let named = /(?<user>\w+)@(?<host>[a-z.]+)(:(?<port>\d+))?/
print(type(of: named))
for text in ["me@home.net:22", "you@there"] {
    if let m = text.wholeMatch(of: named) { print(m.user, m.host, m.3 ?? "-", m.port ?? "none") }
}
let ways = /(a)|(b)(?:c)?|((d)e)/
print(type(of: ways))
for m in "a bc de".matches(of: ways) { print(m.1 as Any, m.2 as Any, m.3 as Any, m.4 as Any) }
let sets = /[()\]]([(|)]+)\(/
print(type(of: sets), "])|((".firstMatch(of: sets)?.1 ?? "no")
let free = #/(?<y>\d{4})/(?<m>\d\d)/#
print(type(of: free), "on 2024/05".firstMatch(of: free).map { "\($0.y) \($0.m)" } ?? "no")
let many = /(x){0,2}(y)*(z){1,2}((w)?)/
print(type(of: many))
let text = "One. Two! Three"
if let end = text.firstMatch(of: /[.!?](\s|$)/) { print(text[...end.range.lowerBound], text[end.range.upperBound...]) }
print(text.replacing(/[.!]/, with: "-"), text.split(separator: #/[.!] /#), text.contains(/T[a-z]o/))
print(text.replacing(/(\w)(\w+)/) { m in "\(m.2)\(m.1)" })
print(2 * 0.5 * 16.squareRoot())
for (i, x) in ["a", "b", "c"].enumerated().prefix(2) { print(i, x) }
for (i, x) in ["a", "b", "c"].enumerated().dropFirst(1).reversed() { print(i, x) }
