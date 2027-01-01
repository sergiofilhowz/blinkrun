// What any kind of text can be made of, scalars as units, ranges of letters beside one
func text<S: StringProtocol>(_ units: [UInt8], _ type: S.Type) -> S { S(decoding: units, as: UTF8.self) }
func text<S: StringProtocol>(c units: [CChar], _ type: S.Type) -> S { S(cString: units) }
func sum<S: StringProtocol>(_ text: S) -> Int {
    text.withCString(encodedAs: UTF16.self) { Int($0[0]) } + text.withCString { Int($0[1]) }
}
print(text([97], String.self), text(c: [98, 0], Substring.self), sum("ab"))
print(String(decodingCString: [99, 0] as [UInt16], as: UTF16.self))
print(Array(UTF8.encode("é")!), Array(UTF16.encode("😀")!), UTF16.decode(UTF16.encode("😀")!))
print(Unicode.ASCII.encode("é") == nil, Array(UTF32.encode("a")!))

extension UnicodeScalar { var isDigit: Bool { return "0"..."9" ~= self } }
print(UnicodeScalar("5").isDigit, UnicodeScalar("a").isDigit)
let c: Character = "5"
let half = 2.5
let part: Substring = "b"
print("0"..."9" ~= c, 1...3 ~= half, 1..<2 ~= half, 2... ~= half, "a"..."c" ~= part, 1...3 ~= 4)
