struct K: CodingKey { var stringValue: String; var intValue: Int?; init(_ s: String) { stringValue = s }; init?(stringValue: String) { self.init(stringValue) }; init?(intValue: Int) { nil } }
for s in ["a`b", "a\\b", "a\nb", "", " ", "a[0]", "á", "a\"b", "a.b`c\\d", "[", "1", "a-b", "😀"] { print(DecodingError.dataCorrupted(.init(codingPath: [K("x"), K(s), K("y")], debugDescription: ""))) }
