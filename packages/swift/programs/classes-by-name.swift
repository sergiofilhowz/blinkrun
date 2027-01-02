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
// Those of Foundation go by the names that Objective-C has for them, and not by Swift's.
let known = ["NSProgress", "NSOperation", "NSOperationQueue", "NSBundle", "NSUserDefaults", "NSTimer", "NSThread", "NSFileManager", "NSFileHandle", "NSProcessInfo", "NSNotificationCenter", "NSRunLoop", "NSURLSession", "NSScanner", "NSPipe", "NSPort", "NSFormatter", "NSDateFormatter", "NSNumberFormatter", "NSJSONSerialization", "NSXMLParser", "NSHTTPCookie", "NSURLProtocol", "NSUndoManager", "NSUnitLength", "NSURL"]
print(known.filter { NSClassFromString($0).map(NSStringFromClass) != $0 }, NSClassFromString("Progress") == nil, NSClassFromString("NSNothing") == nil, NSClassFromString("Foundation.Bundle") == nil, NSClassFromString("Foundation.JSONDecoder") == JSONDecoder.self, NSClassFromString("JSONDecoder") == nil, NSClassFromString("NSProgress") == Progress.self)
