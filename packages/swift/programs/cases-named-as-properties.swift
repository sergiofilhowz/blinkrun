enum K: String, CodingKey { case rawValue = "r", other }
enum L: String { case rawValue, b }
enum M: Int { case hashValue, rawValue }
enum N: CodingKey { case stringValue, intValue }
print(K.rawValue.stringValue, K(stringValue: "r") as Any, K.other.rawValue, L.rawValue.rawValue, M.rawValue.rawValue, L(rawValue: "rawValue") as Any, M.hashValue.hashValue == M.hashValue.hashValue)
print(N.stringValue.stringValue, N(stringValue: "intValue") as Any)
