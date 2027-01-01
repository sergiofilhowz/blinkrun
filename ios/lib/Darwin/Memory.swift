// Memory and the texts that end in a zero.

public func malloc(_ size: Int) -> UnsafeMutableRawPointer! { return UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16) }
public func calloc(_ count: Int, _ size: Int) -> UnsafeMutableRawPointer! { let p = malloc(count * size)!; return memset(p, 0, count * size) }
public func free(_ p: UnsafeMutableRawPointer!) { if let p { p.deallocate() } }
public func free<T>(_ p: UnsafeMutablePointer<T>!) { if let p { p.deallocate() } }
@discardableResult public func memcpy(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! { if count > 0 { to.copyMemory(from: from, byteCount: count) }; return to }
@discardableResult public func memmove(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! { if count > 0 { to.copyMemory(from: from, byteCount: count) }; return to }
@discardableResult public func memset(_ at: UnsafeMutableRawPointer!, _ byte: Int32, _ count: Int) -> UnsafeMutableRawPointer! { if count > 0 { at.initializeMemory(as: UInt8.self, repeating: UInt8(truncatingIfNeeded: byte), count: count) }; return at }
public func bzero(_ at: UnsafeMutableRawPointer!, _ count: Int) { memset(at, 0, count) }
/// The optimizer of no compiler takes it away here.
@discardableResult public func memset_s(_ at: UnsafeMutableRawPointer!, _ room: Int, _ byte: Int32, _ count: Int) -> Int32 { memset(at, byte, min(room, count)); return 0 }
public func memcmp(_ a: UnsafeRawPointer!, _ b: UnsafeRawPointer!, _ count: Int) -> Int32 {
    let x = a.assumingMemoryBound(to: UInt8.self), y = b.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count where x[i] != y[i] { return Int32(x[i]) - Int32(y[i]) }
    return 0
}
public func memchr(_ at: UnsafeRawPointer!, _ byte: Int32, _ count: Int) -> UnsafeMutableRawPointer! {
    let p = at.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count where p[i] == UInt8(truncatingIfNeeded: byte) { return UnsafeMutableRawPointer(mutating: at + i) }
    return nil
}

public func strlen(_ text: UnsafePointer<CChar>!) -> Int { var n = 0; while text[n] != 0 { n += 1 }; return n }
public func strnlen(_ text: UnsafePointer<CChar>!, _ most: Int) -> Int { var n = 0; while n < most, text[n] != 0 { n += 1 }; return n }
public func strdup(_ text: UnsafePointer<CChar>!) -> UnsafeMutablePointer<CChar>! {
    let n = strlen(text) + 1, to = UnsafeMutablePointer<CChar>.allocate(capacity: n)
    memcpy(to, text, n)
    return to
}
public func strcmp(_ a: UnsafePointer<CChar>!, _ b: UnsafePointer<CChar>!) -> Int32 { return strncmp(a, b, .max) }
public func strncmp(_ a: UnsafePointer<CChar>!, _ b: UnsafePointer<CChar>!, _ most: Int) -> Int32 {
    var i = 0
    while i < most {
        if a[i] != b[i] { return Int32(UInt8(bitPattern: a[i])) - Int32(UInt8(bitPattern: b[i])) }
        if a[i] == 0 { return 0 }
        i += 1
    }
    return 0
}
public func strcasecmp(_ a: UnsafePointer<CChar>!, _ b: UnsafePointer<CChar>!) -> Int32 {
    var i = 0
    while true {
        let x = tolower(Int32(UInt8(bitPattern: a[i]))), y = tolower(Int32(UInt8(bitPattern: b[i])))
        if x != y || x == 0 { return x - y }
        i += 1
    }
}
@discardableResult public func strcpy(_ to: UnsafeMutablePointer<CChar>!, _ from: UnsafePointer<CChar>!) -> UnsafeMutablePointer<CChar>! { memcpy(to, from, strlen(from) + 1); return to }
@discardableResult public func strncpy(_ to: UnsafeMutablePointer<CChar>!, _ from: UnsafePointer<CChar>!, _ room: Int) -> UnsafeMutablePointer<CChar>! {
    let n = strnlen(from, room)
    memcpy(to, from, n)
    memset(to + n, 0, room - n)
    return to
}
@discardableResult public func strlcpy(_ to: UnsafeMutablePointer<CChar>!, _ from: UnsafePointer<CChar>!, _ room: Int) -> Int {
    let n = strlen(from)
    if room > 0 { memcpy(to, from, min(n, room - 1)); to[min(n, room - 1)] = 0 }
    return n
}
public func atoi(_ text: UnsafePointer<CChar>!) -> Int32 { return Int32(truncatingIfNeeded: strtol(text, nil, 10)) }
public func strtol(_ text: UnsafePointer<CChar>!, _ end: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, _ base: Int32) -> Int {
    var i = 0, minus = false, base = Int(base), any = false, x = 0
    while isspace(Int32(text[i])) != 0 { i += 1 }
    if text[i] == 43 || text[i] == 45 { minus = text[i] == 45; i += 1 }
    if (base == 0 || base == 16) && text[i] == 48 && text[i + 1] | 32 == 120 { base = 16; i += 2 } else if base == 0 { base = text[i] == 48 ? 8 : 10 }
    while true {
        let c = Int(UInt8(bitPattern: text[i])), lower = c | 32
        let digit = c >= 48 && c <= 57 ? c - 48 : lower >= 97 && lower <= 122 ? lower - 87 : 99
        if digit >= base { break }
        let (y, a) = x.multipliedReportingOverflow(by: base), (z, b) = minus ? y.subtractingReportingOverflow(digit) : y.addingReportingOverflow(digit)
        if a || b { errno = ERANGE; x = minus ? .min : .max } else { x = z }
        any = true
        i += 1
    }
    if let end { end.pointee = UnsafeMutablePointer(mutating: any ? text + i : text) }
    return x
}

public func isspace(_ c: Int32) -> Int32 { return c == 32 || (c >= 9 && c <= 13) ? 1 : 0 }
public func isdigit(_ c: Int32) -> Int32 { return c >= 48 && c <= 57 ? 1 : 0 }
public func isalpha(_ c: Int32) -> Int32 { return c | 32 >= 97 && c | 32 <= 122 ? 1 : 0 }
public func isalnum(_ c: Int32) -> Int32 { return isdigit(c) | isalpha(c) }
public func isupper(_ c: Int32) -> Int32 { return c >= 65 && c <= 90 ? 1 : 0 }
public func islower(_ c: Int32) -> Int32 { return c >= 97 && c <= 122 ? 1 : 0 }
public func isxdigit(_ c: Int32) -> Int32 { return isdigit(c) != 0 || (c | 32 >= 97 && c | 32 <= 102) ? 1 : 0 }
public func isprint(_ c: Int32) -> Int32 { return c >= 32 && c <= 126 ? 1 : 0 }
public func tolower(_ c: Int32) -> Int32 { return isupper(c) != 0 ? c + 32 : c }
public func toupper(_ c: Int32) -> Int32 { return islower(c) != 0 ? c - 32 : c }

public func arc4random() -> UInt32 { return UInt32.random(in: 0 ... .max) }
public func arc4random_uniform(_ below: UInt32) -> UInt32 { return below < 2 ? 0 : UInt32.random(in: 0..<below) }
public func arc4random_buf(_ at: UnsafeMutableRawPointer!, _ count: Int) { let p = at.assumingMemoryBound(to: UInt8.self); for i in 0..<count { p[i] = UInt8.random(in: 0...255) } }
public func getentropy(_ at: UnsafeMutableRawPointer!, _ count: Int) -> Int32 { arc4random_buf(at, count); return 0 }
