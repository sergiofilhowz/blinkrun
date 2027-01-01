struct Any1: CodingKey { var stringValue: String; var intValue: Int?; init?(stringValue: String) { self.stringValue = stringValue }; init?(intValue: Int) { self.intValue = intValue; stringValue = "#\(intValue)" } }
print(5.codingKey, "a".codingKey, "12".codingKey.intValue as Any, 5.codingKey.stringValue, 5.codingKey.intValue as Any)
enum K: String, Hashable, Codable, CodingKeyRepresentable { case a, b }
enum N: Int, Hashable, Codable, CodingKeyRepresentable { case a = 1, b }
print(K.a.codingKey.stringValue, K(codingKey: Any1(stringValue: "b")!) as Any, K(codingKey: Any1(stringValue: "c")!) as Any)
print(N.b.codingKey.stringValue, N(codingKey: Any1(intValue: 1)!) as Any, N(codingKey: Any1(stringValue: "c")!) as Any)
print(Int(codingKey: Any1(intValue: 7)!) as Any, String(codingKey: Any1(intValue: 7)!) as Any, Int(codingKey: Any1(stringValue: "7")!) as Any)
func key<T: CodingKeyRepresentable>(_ t: T) -> String { t.codingKey.description }
print(key(4), key("x"), 3 as Any is CodingKeyRepresentable, 3.5 as Any is CodingKeyRepresentable)
