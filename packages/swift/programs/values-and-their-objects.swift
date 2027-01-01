// Values that say which class is theirs, and what C has of a queue: both as GRDB asks for them.
import Foundation

func pair<T: ReferenceConvertible>(_ x: T) -> String {
    let o = x as! T.ReferenceType
    return "\(T.ReferenceType.self) \(o as? T == x) \(x.description == "\(x)") \(x.hashValue == (o as! T).hashValue)"
}
print(pair(UUID()))
print(pair(URL(string: "http://a/b")!))
print(pair(Date(timeIntervalSince1970: 1e9)))
print(pair(Data([1, 2])))
print(pair(IndexSet([1, 2])))
print(pair(DateComponents(year: 2026, month: 2)))

var bytes = [UInt8](repeating: 0, count: 16)
let one = NSUUID(uuidString: "00112233-4455-6677-8899-AABBCCDDEEFF")!
one.getBytes(&bytes)
print(bytes, NSUUID(uuidBytes: bytes) == one)
print(bytes.withUnsafeBufferPointer { NSUUID(uuidBytes: $0.baseAddress) }.uuidString)

let queue = DispatchQueue(label: "one.two", qos: .utility)
print(String(cString: __dispatch_queue_get_label(queue)), String(cString: __dispatch_queue_get_label(nil)))
queue.sync { print(String(cString: __dispatch_queue_get_label(nil))) }
print(DispatchQoS.QoSClass.utility.rawValue == QOS_CLASS_UTILITY, DispatchQoS.QoSClass(rawValue: QOS_CLASS_BACKGROUND)!)
print(Int(DispatchQoS.userInitiated.qosClass.rawValue.rawValue))

let parts = NSDateComponents()
parts.year = 2026
parts.nanosecond = 5
print(parts.month == NSDateComponentUndefined, parts.nanosecond, (parts as DateComponents).year!)
parts.year = NSDateComponentUndefined
print((parts as DateComponents).year as Any)
