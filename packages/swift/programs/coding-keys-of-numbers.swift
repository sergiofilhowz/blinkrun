import Foundation
// Keys of numbers have the names of their cases too, which is what JSON writes.
struct Place: Codable {
    enum CodingKeys: Int, CodingKey { case name = 3, size, near }
    var name: String, size: Int?, near: [Int]
}
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
let d = try e.encode(Place(name: "a", size: nil, near: [1, 2]))
print(String(decoding: d, as: UTF8.self), try JSONDecoder().decode(Place.self, from: d))
for k in [Place.CodingKeys.name, .size, .near] { print(k.stringValue, k.intValue ?? -1, k.rawValue, k) }
print(Place.CodingKeys(stringValue: "size") as Any, Place.CodingKeys(intValue: 5) as Any, Place.CodingKeys(stringValue: "4") as Any, Place.CodingKeys(intValue: 9) as Any)
for bad in [#"{"near":[1]}"#, #"{"name":"b","near":["x"]}"#, #"{"name":1,"near":[]}"#] {
    do { print(try JSONDecoder().decode(Place.self, from: Data(bad.utf8))) } catch { print(error) }
}
