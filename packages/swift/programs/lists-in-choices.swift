// Sums of lists that a choice gives, and a literal beside what an optional may have.
let yes = true
let no = false
let three = 3

print((yes ? [28] : []) + (no ? [1] : []))
print((yes ? [28] : [3]) + (yes ? [1] : [4]))
print((yes ? [three] : []) + (no ? [three] : []) + (no ? [] : no ? [] : [4]))

func names() -> [String] {
    let all = (yes ? ["x"] : []) + (no ? [] : no ? [] : ["z"])
    return all
}
print(names())

let word: String? = "abcdef"
let none: String? = nil
print(word?.prefix(3) ?? "nil", none?.prefix(3) ?? "nil")
let said: Any = word?.prefix(3) ?? "nil"
print(said, type(of: said))
