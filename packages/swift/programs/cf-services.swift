// Core Foundation's services of the local net: a search, a service that is offered, asked for and watched, each told in a run loop; and who waits instead
import CFNetwork
import Foundation

final class Ear { var said: [String] = [] }
let ear = Ear()
func say(_ i: UnsafeMutableRawPointer?, _ s: String) { Unmanaged<Ear>.fromOpaque(i!).takeUnretainedValue().said.append(s) }
func step(_ n: Int, _ act: () -> Void) {
    act()
    let until = Date() + 4
    while ear.said.count < n, Date() < until { RunLoop.current.run(mode: .default, before: Date() + 0.01) }
    print("--"); ear.said.sorted().forEach { print($0) }
    ear.said = []
}
func words(_ s: CFNetService) -> String { "\(CFNetServiceGetName(s).takeUnretainedValue()) \(CFNetServiceGetType(s).takeUnretainedValue()) \(CFNetServiceGetDomain(s).takeUnretainedValue())" }
func text(_ d: CFData?) -> String {
    guard let d, let all = CFNetServiceCreateDictionaryWithTXTData(nil, d)?.takeRetainedValue() as? [String: Any] else { return "nil" }
    return all.sorted { $0.key < $1.key }.map { "\($0.key)=\(($0.value as? Data).map { String(decoding: $0, as: UTF8.self) } ?? "nothing")" }.joined(separator: ",")
}
func made(_ d: [String: Any]) -> CFData { CFNetServiceCreateTXTDataWithDictionary(nil, d as CFDictionary)!.takeRetainedValue() }
var context = CFNetServiceClientContext(version: 0, info: Unmanaged.passUnretained(ear).toOpaque(), retain: nil, release: nil, copyDescription: nil)
let loop = CFRunLoopGetCurrent()!, mode = CFRunLoopMode.defaultMode.rawValue

let browser = CFNetServiceBrowserCreate(nil, { _, f, what, e, i in
    let f = CFNetServiceBrowserFlags(rawValue: f)
    let s = what.map { f.contains(.isDomain) ? "domain \($0)" : words($0 as! CFNetService) } ?? "nothing"
    say(i, "browser \(f.contains(.remove) ? "lost" : "found") \(s) \(e!.pointee.domain) \(e!.pointee.error)")
}, &context).takeRetainedValue()
CFNetServiceBrowserScheduleWithRunLoop(browser, loop, mode)
var e = CFStreamError()
step(1) { print(CFNetServiceBrowserSearchForDomains(browser, false, &e), CFNetServiceBrowserSearchForDomains(browser, false, &e), e.domain, e.error) }
step(1) { CFNetServiceBrowserStopSearch(browser, nil) }
print(CFNetServiceBrowserSearchForServices(browser, "" as CFString, "nothing" as CFString, &e), e.error)
print(CFNetServiceBrowserSearchForServices(browser, "" as CFString, "_game._tcp" as CFString, &e), e.error)

let table = CFNetServiceCreate(nil, "" as CFString, "_game._tcp" as CFString, "Table" as CFString, 4242).takeRetainedValue()
print(CFNetServiceSetTXTData(table, made(["level": "3", "raw": Data("x".utf8)])), text(CFNetServiceGetTXTData(table)?.takeUnretainedValue()))
let told: CFNetServiceClientCallBack = { s, e, i in say(i, "service \(words(s)) \(e!.pointee.domain) \(e!.pointee.error)") }
print(CFNetServiceSetClient(table, told, &context))
CFNetServiceScheduleWithRunLoop(table, loop, mode)
step(2) { print(CFNetServiceRegisterWithOptions(table, 0, &e), CFNetServiceRegisterWithOptions(table, 0, &e), e.error) }
let twin = CFNetServiceCreate(nil, "local." as CFString, "_game._tcp" as CFString, "Table" as CFString, 1).takeRetainedValue()
_ = CFNetServiceSetClient(twin, told, &context)
CFNetServiceScheduleWithRunLoop(twin, loop, mode)
step(1) { print(CFNetServiceRegisterWithOptions(twin, CFNetServiceRegisterFlags.noAutoRename.rawValue, &e)) }

let asked = CFNetServiceCreateCopy(nil, CFNetServiceCreate(nil, "local." as CFString, "_game._tcp." as CFString, "Table" as CFString, 0).takeRetainedValue()).takeRetainedValue()
print(CFNetServiceGetPortNumber(asked), CFNetServiceGetAddressing(asked) == nil, CFNetServiceGetTXTData(asked) == nil, CFNetServiceGetTargetHost(asked) == nil)
// Nobody is told: it waits, and has it when it returns.
print(CFNetServiceResolveWithTimeout(asked, 2, &e), e.error, CFNetServiceGetPortNumber(asked), CFArrayGetCount(CFNetServiceGetAddressing(asked)!.takeUnretainedValue()), text(CFNetServiceGetTXTData(asked)?.takeUnretainedValue()))
let nobody = CFNetServiceCreate(nil, "local." as CFString, "_game._tcp" as CFString, "Nobody" as CFString, 0).takeRetainedValue()
print(CFNetServiceResolveWithTimeout(nobody, 0.05, &e), e.domain, e.error)
_ = CFNetServiceSetClient(nobody, told, &context)
CFNetServiceScheduleWithRunLoop(nobody, loop, mode)
step(1) { print(CFNetServiceResolveWithTimeout(nobody, 0.05, &e)) }

let monitor = CFNetServiceMonitorCreate(nil, asked, { m, s, t, d, e, i in say(i, "monitor \(t == .TXT) \(text(d)) \(e!.pointee.error)") }, &context).takeRetainedValue()
CFNetServiceMonitorScheduleWithRunLoop(monitor, loop, mode)
step(1) { print(CFNetServiceMonitorStart(monitor, .TXT, &e)) }
step(1) { _ = CFNetServiceSetTXTData(table, made(["level": "4"])) }
step(1) { var why = CFStreamError(domain: -1, error: 7); CFNetServiceMonitorStop(monitor, &why) }
step(1) { CFNetServiceCancel(table) }
step(0) { CFNetServiceBrowserInvalidate(browser) }

// One that waits is ended by another thread, with what that one says.
let waiting = CFNetServiceBrowserCreate(nil, { _, _, what, _, i in say(i, "waiting \(what == nil)") }, &context).takeRetainedValue()
Thread.detachNewThread { Thread.sleep(forTimeInterval: 0.05); var why = CFStreamError(domain: -1, error: 9); CFNetServiceBrowserStopSearch(waiting, &why) }
step(0) { print(CFNetServiceBrowserSearchForServices(waiting, "local." as CFString, "_game._tcp" as CFString, &e), e.domain, e.error) }
print(CFGetTypeID(table) == CFNetServiceGetTypeID(), CFCopyTypeIDDescription(CFGetTypeID(browser)) as String)
print(CFNetworkErrors.cfurlErrorTimedOut.rawValue, CFNetworkErrors(rawValue: -1003) == .cfurlErrorCannotFindHost, CFNetServicesError.timeout.rawValue)
