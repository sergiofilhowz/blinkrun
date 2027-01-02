func line(_ l: Int = #line, _ f: String = #file, _ i: String = #fileID) -> String { "\(f) \(i) \(l)" }
print(#line, #fileID) // `#sourceLocation` says what `#line` and `#file` are from there on.
#sourceLocation(file: "other/Shown.swift", line: 100)
print(#line)
print(line())
struct S {
#sourceLocation(file: "Third.swift", line: 1_000)
    var a = #line
    #sourceLocation()
    var b = #line
}
print(S().a, S().b)
func f(_ n: Int) -> Int {
    #sourceLocation(file: "Third.swift", line: 7)
    switch n {
    case 0: return #line
    #sourceLocation(file: "Third.swift", line: 70)
    default: return #line
    }
    #sourceLocation()
}
print(f(0), f(1), #line)
