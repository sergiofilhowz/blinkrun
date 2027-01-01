struct K: CodingKey { var stringValue: String; var intValue: Int?; init(_ s: String) { stringValue = s }; init(_ i: Int) { stringValue = "Index \(i)"; intValue = i }; init?(stringValue: String) { self.init(stringValue) }; init?(intValue: Int) { self.init(intValue) } }
struct Under: Error { let n = 3 }
let path: [any CodingKey] = [K("a"), K(3), K("b.c")]
let all: [any Error] = [
    DecodingError.typeMismatch(Int.self, .init(codingPath: path, debugDescription: "what")),
    DecodingError.valueNotFound([String].self, .init(codingPath: [], debugDescription: "")),
    DecodingError.keyNotFound(K("z"), .init(codingPath: [K(0)], debugDescription: "x.", underlyingError: Under())),
    DecodingError.dataCorrupted(.init(codingPath: [K("a"), K("b")], debugDescription: "bad")),
    EncodingError.invalidValue("v", .init(codingPath: path, debugDescription: "no")),
    EncodingError.invalidValue(1.5, .init(codingPath: [K(1), K(2)], debugDescription: "", underlyingError: Under())),
]
for e in all { print(e); print(String(reflecting: e)); print([e]) }
print(K("a"), K(3)); print(String(reflecting: K("a")))
print(DecodingError.Context(codingPath: [], debugDescription: "d"))
