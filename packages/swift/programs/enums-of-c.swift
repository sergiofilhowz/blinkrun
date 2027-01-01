// An enum of C is the number that it is there, also where no case has that number.
import Foundation
import CoreGraphics

typealias Style = ByteCountFormatter.CountStyle
print(Style(rawValue: 99) as Any, MemoryLayout<Style>.size, MemoryLayout<CGLineCap>.size)
func name(_ style: Style) -> String {
    switch style {
    case .file: return "file"
    case .memory: return "memory"
    case .decimal: return "decimal"
    case .binary: return "binary"
    @unknown default: return "\(style.rawValue)"
    }
}
print(name(.decimal), name(Style(rawValue: 3)!), name(Style(rawValue: 99)!))
let style = Style.decimal, none: Style? = nil, some: Style? = .file
print(style == .decimal, style != .file, [style: 1][.decimal] as Any, none as Any, some == .file, some?.rawValue as Any)
print(unsafeBitCast(style, to: Int.self), withUnsafePointer(to: style) { $0.withMemoryRebound(to: Int.self, capacity: 1) { $0.pointee } })
dump(style)
print(Mirror(reflecting: style).children.count, Mirror(reflecting: style).displayStyle as Any)
let any: Any = CGLineCap.round
print((any as! CGLineCap).rawValue, any is Style, CGImageByteOrderInfo.order32Big.rawValue)
print(Formatter.Context.beginningOfSentence, Formatter.Context.dynamic.rawValue, PropertyListSerialization.PropertyListFormat.binary.rawValue)
