// What is numbered is a collection as its base is, whose places are those of the base.
func sorts<S: Sequence>(_ s: S) -> String { "sequence" }
func sorts<S: Collection>(_ s: S) -> String { "collection" }
func sorts<S: BidirectionalCollection>(_ s: S) -> String { "both ways" }
func sorts<S: RandomAccessCollection>(_ s: S) -> String { "anywhere" }

let word = "né🇨🇦!"
let letters = word.enumerated(), numbers = [10, 20, 30, 40].enumerated()
print(sorts(AnyIterator([1].makeIterator()).enumerated()), sorts(letters), sorts(numbers), sorts(Set([1]).enumerated()))
print(letters.count, letters.isEmpty, "".enumerated().isEmpty, letters[letters.startIndex], letters.map { "\($0.offset)\($0.element)" })
let two = letters.index(letters.startIndex, offsetBy: 2)
print(letters[two], word[two.base], letters.distance(from: two, to: letters.endIndex), letters.index(two, offsetBy: 3, limitedBy: letters.endIndex) == nil)
print(letters.dropFirst(2).map(\.offset), letters.prefix(while: { $0.offset < 2 }).count, letters.firstIndex { $0.element == "!" }!.base == word.index(before: word.endIndex))

print(numbers.last!, numbers.reversed().map(\.offset), numbers.suffix(2).first!, numbers[numbers.index(numbers.endIndex, offsetBy: -3)])
print(numbers.index(before: numbers.endIndex) < numbers.endIndex, numbers.indices.map(\.base), numbers.distance(from: numbers.endIndex, to: numbers.startIndex))
for (i, n) in numbers.dropLast() where i > 0 { print(i, n) }
