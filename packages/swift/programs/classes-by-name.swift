import Foundation
class Plain {}
final class Below: NSObject { class In {} ; override var description: String { "below" } }
@objc(Other) class Renamed: NSObject {}
struct Value {}
class Of<T> {}
enum Space { class Deep: Plain {} }
for name in ["main.Plain", "main.Below", "Below", "Other", "main.Renamed", "main.Value", "main.Of", "main.Missing", "Missing", "NSObject", "NSString", "NSMutableArray", "main.Space", ""] {
    print(name, NSClassFromString(name) as Any)
}
print((NSClassFromString("main.Below") as? NSObject.Type)?.init() as Any)
print(NSStringFromClass(NSClassFromString("NSObject")!))
