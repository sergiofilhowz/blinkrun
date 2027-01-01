// A literal that begins with an empty line: its blanks and what is said after a # aren't looked for
let number = #/
    [+-]?   # a sign (or none
    (?:
        0x[0-9a-fA-F]+
      | 0o[0-7]+
      | (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
    )
    /#
print(["2", "-12", "+3.0e-4", ".5", "4.", "0o755", "0xCAFE", "x", "1 2"].map { $0.wholeMatch(of: number) != nil })
let parts = #/
    (?<name> \w+ ) \s* = \s*   # one (not two) before
    (?: "(?<text> [^"]* )" | (?<bare> \S+ ) )
/#
for line in ["a = \"b c\"", "size=12"] {
    guard let m = line.firstMatch(of: parts) else { print("nothing"); continue }
    print(m.name, m.text ?? "no text", m.bare ?? "nothing bare")
}
let blank = #/a\ b[#]c/#
print("a b#c".contains(blank))
let kept = #/ a b/#
print("x a b".contains(kept), "ab".contains(kept))
