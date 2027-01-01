import Foundation
let a: [NSString] = ["a", "b"].map(NSString.init); print(a)
let b = NSMutableDictionary(objects: ["E", "I"], forKeys: ["C", "B"].map(NSString.init)); print(b.count, b["C"]!)
let c = ["x"].map(NSString.init); print(type(of: c))
func z(_ x: [any NSCopying]) { print(x) }; z(["q"].map(NSString.init)); z(["q"].map(NSMutableString.init))
let y = "s".data(using: .utf8).map(NSData.init(data: )); print(y!.length)
