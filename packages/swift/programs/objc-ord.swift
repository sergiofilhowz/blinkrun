import Foundation
let w = ["é", "q", "e", "f", "E", "Z", "a", "ß", "s", "t", "ñ", "n", "o", "ç", "c", "d", "1", "10", "2", "_", "-", "É", "日", "z", "ø", "{"]
print(w.sorted { $0.compare($1) == .orderedAscending }.joined(separator: " "))
print(w.sorted { $0.localizedCompare($1) == .orderedAscending }.joined(separator: " "))
print(Dictionary(uniqueKeysWithValues: w.map { ($0, 1) }) as NSDictionary)
