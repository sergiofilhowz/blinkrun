import Foundation
import CoreGraphics
print(String(reflecting: CGRect.self), String(reflecting: NSAttributedString.Key.self), String(reflecting: NSObject.self), String(reflecting: NSRange.self), String(reflecting: ComparisonResult.self), String(reflecting: CGPoint.self), String(reflecting: NSString.CompareOptions.self), String(reflecting: FileAttributeKey.self), String(reflecting: Notification.Name.self), String(reflecting: FileManager.self), String(reflecting: URL.self), String(reflecting: FileManager.SearchPathDirectory.self))
print(CGRect.self, NSAttributedString.Key.self, NSRange.self, ComparisonResult.self, FileAttributeKey.self, Notification.Name.self, FileManager.SearchPathDirectory.self, NSString.CompareOptions.self)
print(NSAttributedString.Key("a"), FileAttributeKey.size, Notification.Name("x"), ComparisonResult.orderedSame, NSRange(location: 1, length: 2), FileManager.SearchPathDirectory.cachesDirectory)
debugPrint(NSAttributedString.Key("a"), FileAttributeKey.size, Notification.Name("x"), ComparisonResult.orderedSame, NSRange(location: 1, length: 2), CGRect.zero, CGPoint.zero, FileManager.SearchPathDirectory.cachesDirectory)
print([CGRect.zero], [CGSize(width: 1, height: 2)], [NSRange(location: 1, length: 2)], [ComparisonResult.orderedSame])
print([try? FileManager.default.attributesOfItem(atPath: "/")[.type]] as Any)
