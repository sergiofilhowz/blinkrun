// The words that Security and Network have for each number of an error: of TLS, certificates, the keychain and DNS; the output is the Mac's
import Foundation
import Network
import Security
func asks() async throws {
    for n in stride(from: -9800, through: -9890, by: -1) { print("tls \(NWError.tls(OSStatus(n))) | \((NWError.tls(OSStatus(n)) as NSError).localizedDescription)") }
    var all: [Int] = Array((-9890)...(-9800)) + Array((-67072)...(-66985)) + Array((-67904)...(-67585)); all += Array((-25340)...(-25240)) + Array((-26290)...(-26265)) + Array((-34030)...(-34010))
    for n in all { print("\(n)|\(SecCopyErrorMessageString(OSStatus(n), nil) as String? ?? "nil")") }
    for n in [-65536, -65537, -65538, -65539, -65540, -65541, -65542, -65543, -65544, -65545, -65546, -65547, -65548, -65549, -65550, -65551, -65552, -65553, -65554, -65555, -65556, -65557, -65558, -65559, -65560, -65561, -65562, -65563, -65564, -65565, -65566, -65567, -65568, -65569, -65570, -65571] { print("dns \(NWError.dns(DNSServiceErrorType(n)))") }
}
try await asks()
