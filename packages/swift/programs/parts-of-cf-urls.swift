import CoreFoundation
import Foundation
let parts: [(String, CFURLComponentType)] = [("scheme", .scheme), ("net", .netLocation), ("path", .path), ("spec", .resourceSpecifier), ("user", .user), ("password", .password), ("info", .userInfo), ("host", .host), ("port", .port), ("params", .parameterString), ("query", .query), ("fragment", .fragment)]
for text in ["http://u:p@example.com:80/a/b;c?d=1&e#f", "data:,Hello%2C%20World%21", "mailto:a@b.c?x=1", "h://a", "h://a?q", "file:///tmp/x y", "/just/a/path?q#f", "a/b", "HTTP://[::1]:8080/", "x:/y", "h://a:/p", "h://@a/p", "h://u@a", "?q", "#f", "", "x:", "x://", "http://a.b/c?#", "//h/p", "http://a/b#f", "x:///", "http://a#f", "/a;p?x", "//", "x:/?q", "http://a:b@c:1?x#y", "http://a/b@c:d"] {
    guard let url = URL(string: text) else { print(text, "nil"); continue }
    let cf = url as NSURL as CFURL
    let n = CFURLGetBytes(cf, nil, 0)
    var bytes = [UInt8](repeating: 0, count: n)
    print(text, n, CFURLGetBytes(cf, &bytes, n), String(decoding: bytes, as: UTF8.self) == text)
    for (name, part) in parts {
        var whole = CFRange()
        let r = CFURLGetByteRangeForComponent(cf, part, &whole)
        print("  \(name) \(r.location),\(r.length) \(whole.location),\(whole.length)", terminator: "")
    }
    print()
}
let made = Array("h://a/b%20c?d".utf8).withUnsafeBytes { CFURLCreateAbsoluteURLWithBytes(kCFAllocatorDefault, $0.baseAddress, $0.count, CFStringBuiltInEncodings.ASCII.rawValue, nil, false) }
print(made! as URL, CFURLGetBytes(made!, nil, 0), CFURLGetBytes(made!, UnsafeMutablePointer<UInt8>.allocate(capacity: 3), 3))
let rel = URL(string: "x/y", relativeTo: URL(string: "http://h/z/"))!
print(CFURLGetBytes(rel as CFURL, nil, 0), kCFNotFound)
