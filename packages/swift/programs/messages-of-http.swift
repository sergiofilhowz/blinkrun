// Messages of HTTP by CFNetwork: written from their parts, and read as their bytes come
import Foundation
func messagesOfHTTP() {
    func shown(_ m: CFHTTPMessage) -> String { CFHTTPMessageCopySerializedMessage(m).map { String(decoding: $0.takeRetainedValue() as Data, as: UTF8.self).replacingOccurrences(of: "\r\n", with: "|") } ?? "-" }
    func all(_ m: CFHTTPMessage) -> String { CFHTTPMessageCopyAllHeaderFields(m).map { ($0.takeRetainedValue() as NSDictionary).map { "\($0.key)=\($0.value)" }.sorted().joined(separator: ";") } ?? "none" }
    for text in ["http://a.b/c%20d?e=f#g", "https://a.b:81", "ws://u:p@a.b/x/"] {
        let m = CFHTTPMessageCreateRequest(kCFAllocatorDefault, "GET" as CFString, URL(string: text)! as CFURL, kCFHTTPVersion1_1).takeRetainedValue()
        print(shown(m), CFHTTPMessageCopyRequestURL(m)?.takeRetainedValue() as Any, CFHTTPMessageIsRequest(m), CFHTTPMessageIsHeaderComplete(m))
    }
    let m = CFHTTPMessageCreateRequest(kCFAllocatorDefault, "POST" as CFString, URL(string: "http://a.b/c")! as CFURL, kCFHTTPVersion1_0).takeRetainedValue()
    for (k, v) in [("X-Two", "2"), ("host", "a.b"), ("Accept", "x"), ("x-two", "3"), ("gone", "1")] { CFHTTPMessageSetHeaderFieldValue(m, k as CFString, v as CFString) }
    CFHTTPMessageSetHeaderFieldValue(m, "Gone" as CFString, nil)
    CFHTTPMessageSetBody(m, Data("body".utf8) as CFData)
    print(shown(m)); print(all(m))
    print(CFHTTPMessageCopyHeaderFieldValue(m, "HOST" as CFString)?.takeRetainedValue() as Any, CFHTTPMessageCopyHeaderFieldValue(m, "no" as CFString) == nil)
    print(CFHTTPMessageCopyRequestMethod(m)?.takeRetainedValue() as Any, CFHTTPMessageCopyVersion(m).takeRetainedValue(), CFHTTPMessageGetResponseStatusCode(m))
    for code in [101, 200, 404, 413, 418, 999] {
        let r = CFHTTPMessageCreateResponse(kCFAllocatorDefault, code, nil, kCFHTTPVersion1_1).takeRetainedValue()
        print(shown(r), CFHTTPMessageCopyResponseStatusLine(r)?.takeRetainedValue() as Any)
    }
    print(shown(CFHTTPMessageCreateResponse(kCFAllocatorDefault, 200, "Fine" as CFString, kCFHTTPVersion1_1).takeRetainedValue()))
    func read(_ isRequest: Bool, _ parts: [String]) {
        let m = CFHTTPMessageCreateEmpty(kCFAllocatorDefault, isRequest).takeRetainedValue()
        for p in parts { let b = Array(p.utf8); print(CFHTTPMessageAppendBytes(m, b, b.count), CFHTTPMessageIsHeaderComplete(m)) }
        print(" ", all(m), CFHTTPMessageGetResponseStatusCode(m), CFHTTPMessageCopyRequestMethod(m)?.takeRetainedValue() as Any, CFHTTPMessageCopyBody(m).map { String(decoding: $0.takeRetainedValue() as Data, as: UTF8.self).replacingOccurrences(of: "\r\n", with: "|") } ?? "no body")
    }
    read(false, ["HTTP/1.1 101 Switch", "ing Protocols\r\nUpgrade: websocket\r\nA:b\r\na: c\r\n", "\r\nrest", " more"])
    read(true, ["GET /x HTTP/1.1\r\nHost: a.b\r\n\r\n"])
    read(false, ["HTTP/1.1 200 OK\nA: b\n\nbody"])
    read(false, ["nothing of it\r\n\r\n"])
    read(true, ["GET\r\n\r\n"])
    let e = CFErrorCreate(kCFAllocatorDefault, "D" as CFString, 7, nil)!
    print(CFErrorGetCode(e), CFErrorGetDomain(e) as Any)
}
messagesOfHTTP()
