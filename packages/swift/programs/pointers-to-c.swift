// Pointers that C takes as they are, and pointers of different types beside each other
import Darwin

// C doesn't ask which sign the bytes behind a pointer have, nor whether they are of a type.
let b: [UInt8] = [49, 46, 53, 0]
b.withUnsafeBufferPointer { p in
    print(strlen(p.baseAddress!), strtod(p.baseAddress!, nil))
    print(strcmp(p.baseAddress, UnsafeRawPointer(p.baseAddress!)))
}
let m = UnsafeMutablePointer<UInt8>.allocate(capacity: 4)
m.initialize(repeating: 0, count: 4)
m[0] = 50
var end: UnsafeMutablePointer<CChar>?
print(strtod(m, &end), strlen(UnsafeMutableRawPointer(m)))

// Where two pointers of different types are
if let end {
    print(end == m + 1, end != m + 1, m < end, UnsafeRawPointer(end) >= m)
}
print(atof(m), atoi(m), strtol(m, &end, 10))
m.deallocate()
