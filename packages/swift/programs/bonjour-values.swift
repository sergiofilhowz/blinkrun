// What NetService makes of text records and back; nothing is announced. As Apple's, which ends the program where a record has a key without a `=`.
import Foundation
func bytes(_ d: Data?) -> String { d.map { $0.map { String(format: "%02x", $0) }.joined() } ?? "nil" }
func asks(_ n: String) {
    let all: [String: [String: Data]] = ["d1": ["a": Data()], "d2": ["a": Data("b".utf8)], "d3": ["k": Data([1, 2, 255])]]
    if let d = all[n] { let x = NetService.data(fromTXTRecord: d); print("data", bytes(x)); print("dictionary", NetService.dictionary(fromTXTRecord: x).map { "\($0.key)=\(bytes($0.value))" }) }
    let raws: [String: [UInt8]] = ["r0": [], "r1": [0], "r2": [1, 97], "r3": [2, 97, 61], "r4": [3, 97, 61, 98, 3, 97, 61, 99], "r5": [5, 97, 61, 98], "r6": [2, 61, 98]]
    if let r = raws[n] { print(r); print(NetService.dictionary(fromTXTRecord: Data(r)).map { "\($0.key)=\(bytes($0.value))" }.sorted()) }
    if n == "rest" {
        let s = NetService(domain: "local.", type: "_http._tcp.", name: "n", port: 8080)
        print(NetService.errorCode, NetService.errorDomain); let e = NetService.ErrorCode.self; print([e.unknownError, e.collisionError, e.notFoundError, e.activityInProgress, e.badArgumentError, e.cancelledError, e.invalidError, e.timeoutError, e.missingRequiredConfigurationError].map(\.rawValue))
        print(NetService.Options.noAutoRename.rawValue, NetService.Options.listenForConnections.rawValue); let b = NetServiceBrowser(); print(b.includesPeerToPeer, b.delegate == nil); s.includesPeerToPeer = true; print(s.includesPeerToPeer)
    }
}
for n in ["d2", "d3", "r0", "r1", "r3", "r4", "r5", "r6", "rest"] { asks(n) }
let empty = NetService.data(fromTXTRecord: ["a": Data()]); print("nothing", bytes(empty))
