import Foundation

/// The compiler writes a length of eight bytes and a question in JSON, and reads the answer in the same way. An expansion is a text, or
/// why there is none.
public func answer(_ expand: ([String: Any]) -> (String?, String?)) {
    while let ask = read() {
        if ask["getCapability"] != nil { write(["getCapabilityResult": ["capability": ["protocolVersion": 7]]]); continue }
        guard let q = (ask["expandFreestandingMacro"] ?? ask["expandAttachedMacro"]) as? [String: Any] else { return }
        let (text, wrong) = expand(q)
        var out: [String: Any] = ["diagnostics": wrong.map { [["message": $0, "severity": "error", "position": ["fileName": "", "offset": 0], "highlights": [], "notes": [], "fixIts": []] as [String: Any]] } ?? []]
        if let text { out["expandedSource"] = text }
        write(["expandMacroResult": out])
    }
}
private func bytes(_ count: Int) -> Data? {
    var all = Data()
    while all.count < count {
        let more = FileHandle.standardInput.readData(ofLength: count - all.count)
        if more.isEmpty { return nil }
        all += more
    }
    return all
}
private func read() -> [String: Any]? {
    guard let head = bytes(8), let body = bytes(head.reversed().reduce(0) { $0 << 8 | Int($1) }) else { return nil }
    return try? JSONSerialization.jsonObject(with: body) as? [String: Any]
}
private func write(_ answer: [String: Any]) {
    let body = try! JSONSerialization.data(withJSONObject: answer)
    FileHandle.standardOutput.write(Data((0..<8).map { UInt8(truncatingIfNeeded: body.count >> (8 * $0)) }) + body)
}
