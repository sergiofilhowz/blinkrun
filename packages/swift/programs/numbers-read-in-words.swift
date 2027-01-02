// Numbers that are read out of words, as NumberFormatter writes them
import Foundation
let f = NumberFormatter()
f.locale = Locale(identifier: "en")
f.numberStyle = .spellOut
for s in ["ten", "zero", "Ten", "twenty-three", "twenty three", "twenty", "one hundred", "one hundred twenty-three", "one hundred and five", "two thousand", "two thousand seventeen", "three million four thousand one", "minus five", "negative five", "one point five", "zero point two five", "12", "1,234", "ten minutes", "minutes", "", " ten", "ten ", "a hundred", "hundred", "nineteen hundred", "one two", "eleven-two", "one billion", "forty-two thousand", "infinity", "first"] {
    print("\(s):", f.number(from: s).map { "\($0)" } ?? "nil")
}
for (l, s) in [("pt_BR", "vinte e três"), ("pt_BR", "dez"), ("es", "veintidós"), ("fr", "quatre-vingt-dix"), ("de", "einundzwanzig")] {
    f.locale = Locale(identifier: l)
    print("\(l) \(s):", f.number(from: s).map { "\($0)" } ?? "nil")
}
