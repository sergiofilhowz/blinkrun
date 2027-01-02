// Messages of HTTP as CFNetwork has them: written from their parts, or read from bytes as those come.

public final class CFHTTPMessage: @unchecked Sendable {
    fileprivate let isRequest: Bool
    fileprivate var line = "", fields: [(name: String, value: String)] = [], body: Data?
    fileprivate var url: URL?
    /// What came and isn't a whole header yet
    fileprivate var bytes = Data(), isWhole: Bool
    fileprivate init(isRequest: Bool, isWhole: Bool) { (self.isRequest, self.isWhole) = (isRequest, isWhole) }

    fileprivate func part(_ i: Int) -> String? {
        let all = line.split(separator: " ", maxSplits: 2).map(String.init)
        return i < all.count ? all[i] : nil
    }
    fileprivate func place(_ name: String) -> Int? { fields.firstIndex { $0.name.lowercased() == name.lowercased() } }
    fileprivate func read(_ more: Data) -> Bool {
        if isWhole { body = (body ?? Data()) + more; return true }
        bytes.append(more)
        // A line ends with "\n", and may have "\r" before it.
        var end = bytes.startIndex, lines: [String] = [], isEnded = false
        while !isEnded, let stop = bytes[end...].firstIndex(of: 10) {
            let one = bytes[end..<stop]
            lines.append(String(decoding: one.last == 13 ? one.dropLast() : one, as: UTF8.self))
            end = stop + 1
            isEnded = lines.last == ""
        }
        guard isEnded else { return true }
        lines.removeLast()
        line = lines.first ?? ""
        guard isRequest ? part(2)?.hasPrefix("HTTP/") == true : line.hasPrefix("HTTP/") else {
            // An answer without a header is its body alone.
            if !isRequest { body = bytes }
            (line, isWhole, bytes) = ("", true, Data())
            return true
        }
        for one in lines.dropFirst() {
            if let first = one.first, first == " " || first == "\t", !fields.isEmpty {
                fields[fields.count - 1].value += " " + one.trimmingCharacters(in: .whitespaces)
                continue
            }
            guard let colon = one.firstIndex(of: ":") else { return false }
            let name = String(one[..<colon]), value = one[one.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if let i = place(name) { fields[i] = (HeaderName.plain(name), fields[i].value + ", " + value) } else { fields.append((HeaderName.plain(name), value)) }
        }
        isWhole = true
        if end < bytes.endIndex { body = Data(bytes[end...]) }
        bytes = Data()
        return true
    }
}

private let phrases = [
    100: "Continue", 101: "Switching Protocols", 200: "OK", 201: "Created", 202: "Accepted", 203: "Non-Authoritative Information", 204: "No Content",
    205: "Reset Content", 206: "Partial Content", 300: "Multiple Choices", 301: "Moved Permanently", 302: "Found", 303: "See Other", 304: "Not Modified",
    305: "Use Proxy", 307: "Temporary Redirect", 400: "Bad Request", 401: "Unauthorized", 402: "Payment Required", 403: "Forbidden", 404: "Not Found",
    405: "Method Not Allowed", 406: "Not Acceptable", 407: "Proxy Authentication Required", 408: "Request Timeout", 409: "Conflict", 410: "Gone",
    411: "Length Required", 412: "Precondition Failed", 413: "Request Entity Too Large", 414: "Request-URI Too Long", 415: "Unsupported Media Type",
    416: "Requested Range Not Satisfiable", 417: "Expectation Failed", 500: "Internal Server Error", 501: "Not Implemented", 502: "Bad Gateway",
    503: "Service Unavailable", 504: "Gateway Timeout", 505: "HTTP Version Not Supported",
]

public func CFHTTPMessageCreateRequest(_ a: CFAllocator?, _ method: CFString, _ url: CFURL, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let made = CFHTTPMessage(isRequest: true, isWhole: true), parts = URLComponents(url: url as URL, resolvingAgainstBaseURL: true)
    let path = parts?.percentEncodedPath ?? "", query = parts?.percentEncodedQuery
    made.line = "\(method) \(path.isEmpty ? "/" : path)\(query.map { "?" + $0 } ?? "") \(version)"
    made.url = url as URL
    return .passRetained(made)
}
public func CFHTTPMessageCreateResponse(_ a: CFAllocator?, _ code: CFIndex, _ said: CFString?, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let made = CFHTTPMessage(isRequest: false, isWhole: true)
    made.line = "\(version) \(code) \(said.map { $0 as String } ?? phrases[code] ?? phrases[code / 100 * 100] ?? phrases[500]!)"
    return .passRetained(made)
}
public func CFHTTPMessageCreateEmpty(_ a: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(isRequest: isRequest, isWhole: false)) }
public func CFHTTPMessageCreateCopy(_ a: CFAllocator?, _ m: CFHTTPMessage) -> Unmanaged<CFHTTPMessage> {
    let made = CFHTTPMessage(isRequest: m.isRequest, isWhole: m.isWhole)
    (made.line, made.fields, made.body, made.url, made.bytes) = (m.line, m.fields, m.body, m.url, m.bytes)
    return .passRetained(made)
}
public func CFHTTPMessageIsRequest(_ m: CFHTTPMessage) -> Bool { m.isRequest }
public func CFHTTPMessageIsHeaderComplete(_ m: CFHTTPMessage) -> Bool { m.isWhole }
public func CFHTTPMessageAppendBytes(_ m: CFHTTPMessage, _ bytes: UnsafePointer<UInt8>, _ count: CFIndex) -> Bool { m.read(Data(bytes: bytes, count: count)) }
public func CFHTTPMessageSetBody(_ m: CFHTTPMessage, _ body: CFData) { m.body = body as Data }
public func CFHTTPMessageCopyBody(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.body.map { .passRetained($0 as CFData) } }
public func CFHTTPMessageSetHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString, _ value: CFString?) {
    let i = m.place(name as String)
    guard let value else { if let i { m.fields.remove(at: i) }; return }
    let one = (name: HeaderName.plain(name as String), value: value as String)
    if let i { m.fields[i] = one } else if one.name == "Host" { m.fields.insert(one, at: 0) } else { m.fields.append(one) }
}
public func CFHTTPMessageCopyHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString) -> Unmanaged<CFString>? { m.place(name as String).map { .passRetained(m.fields[$0].value as CFString) } }
public func CFHTTPMessageCopyAllHeaderFields(_ m: CFHTTPMessage) -> Unmanaged<CFDictionary>? {
    guard m.isWhole else { return nil }
    return .passRetained(Dictionary(m.fields.map { ($0.name, $0.value) }) { $1 } as CFDictionary)
}
public func CFHTTPMessageCopyVersion(_ m: CFHTTPMessage) -> Unmanaged<CFString> { .passRetained((m.part(m.isRequest ? 2 : 0) ?? "HTTP/1.1") as CFString) }
public func CFHTTPMessageCopyRequestMethod(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? m.part(0).map { .passRetained($0 as CFString) } : nil }
public func CFHTTPMessageCopyRequestURL(_ m: CFHTTPMessage) -> Unmanaged<CFURL>? {
    guard m.isRequest else { return nil }
    return (m.url ?? m.part(1).flatMap { URL(string: $0) }).map { .passRetained($0 as CFURL) }
}
public func CFHTTPMessageGetResponseStatusCode(_ m: CFHTTPMessage) -> CFIndex { m.isRequest || (m.isWhole && m.line.isEmpty) ? 200 : m.part(1).flatMap { Int($0) } ?? 0 }
public func CFHTTPMessageCopyResponseStatusLine(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest || m.line.isEmpty ? nil : .passRetained(m.line as CFString) }
public func CFHTTPMessageCopySerializedMessage(_ m: CFHTTPMessage) -> Unmanaged<CFData>? {
    guard !m.line.isEmpty else { return nil }
    let text = m.line + "\r\n" + m.fields.map { "\($0.name): \($0.value)\r\n" }.joined() + "\r\n"
    return .passRetained((Data(text.utf8) + (m.body ?? Data())) as CFData)
}
