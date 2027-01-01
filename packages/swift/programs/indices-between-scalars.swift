// Where an index lies in the middle of a scalar or of a pair, or in another text: which views have it
let s = "\u{1D11E}abc", other = "abcd"
for (n, i) in [("utf8", s.utf8.index(after: s.startIndex)), ("utf16", String.Index(utf16Offset: 1, in: s)), ("other", other.index(after: other.startIndex))] {
    print(n, i.samePosition(in: s) == nil, i.samePosition(in: s.unicodeScalars) == nil, i.samePosition(in: s.utf16) == nil, i.samePosition(in: s.utf8) == nil, String.Index(i, within: s) == nil, String.Index(i, within: s.unicodeScalars) == nil)
}
