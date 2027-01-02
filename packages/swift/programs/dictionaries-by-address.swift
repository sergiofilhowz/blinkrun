// What is in an array and a dictionary of Core Foundation, asked for by address
import Foundation
func dictionariesByAddress() {
    let d = ["one": "first", "two": 2, "three": [3]] as [String: Any] as CFDictionary, n = CFDictionaryGetCount(d)
    var found: [String] = []
    withExtendedLifetime(d) {
        withUnsafeTemporaryAllocation(of: UnsafeRawPointer?.self, capacity: n) { keys in
            withUnsafeTemporaryAllocation(of: UnsafeRawPointer?.self, capacity: n) { values in
                CFDictionaryGetKeysAndValues(d, keys.baseAddress, values.baseAddress)
                keys.withMemoryRebound(to: NSString.self) { keys in
                    values.withMemoryRebound(to: NSObject.self) { values in
                        for i in 0..<n { found.append("\(keys[i]) \(values[i] is NSString) \(values[i] is NSNumber) \(values[i] is NSArray)") }
                    }
                }
                let key = Unmanaged<NSString>.fromOpaque(keys[0]!).takeUnretainedValue()
                print(CFDictionaryGetValue(d, Unmanaged.passUnretained(key).toOpaque()) == values[0], CFDictionaryContainsKey(d, Unmanaged.passUnretained(key).toOpaque()))
            }
        }
        let none = "four" as NSString
        var out: UnsafeRawPointer?
        print(CFDictionaryGetValueIfPresent(d, Unmanaged.passUnretained(none).toOpaque(), &out), out == nil)
    }
    print(found.sorted())
    let a = ["a", 1] as [Any] as CFArray
    withExtendedLifetime(a) { print(Unmanaged<NSString>.fromOpaque(CFArrayGetValueAtIndex(a, 0)).takeUnretainedValue(), Unmanaged<NSNumber>.fromOpaque(CFArrayGetValueAtIndex(a, 1)).takeUnretainedValue()) }
}
dictionariesByAddress()
