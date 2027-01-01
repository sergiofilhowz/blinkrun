import Darwin
import Foundation
import SystemConfiguration

func flags(_ r: SCNetworkReachability?) -> String {
    guard let r else { return "nil \(SCError()) \(String(cString: SCErrorString(SCError())))" }
    var f = SCNetworkReachabilityFlags(rawValue: 0xFFFF_FFFF)
    let ok = SCNetworkReachabilityGetFlags(r, &f)
    return "\(ok) \(String(f.rawValue, radix: 16)) \(ok ? "" : "\(SCError()) \(String(cString: SCErrorString(SCError())))")"
}
func four(_ s: String, _ port: UInt16 = 0) -> SCNetworkReachability? {
    var a = sockaddr_in()
    a.sin_family = 2; a.sin_len = 16; a.sin_port = port.bigEndian
    inet_pton(AF_INET, s, &a.sin_addr)
    return withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { SCNetworkReachabilityCreateWithAddress(nil, $0) } }
}
func six(_ s: String) -> SCNetworkReachability? {
    var a = sockaddr_in6()
    a.sin6_family = 30; a.sin6_len = 28
    inet_pton(AF_INET6, s, &a.sin6_addr)
    return withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { SCNetworkReachabilityCreateWithAddress(kCFAllocatorDefault, $0) } }
}
print("zero", flags(four("0.0.0.0")), flags(six("::")))
print("near", flags(four("127.0.0.1")), flags(six("::1")), flags(four("127.0.0.2")))
print("link", flags(four("169.254.0.0")))
print("outside", flags(four("192.0.2.1")), flags(four("192.0.2.1", 80)))
print("localhost", flags(SCNetworkReachabilityCreateWithName(nil, "localhost")))
print("127.0.0.1", flags(SCNetworkReachabilityCreateWithName(nil, "127.0.0.1")), flags(SCNetworkReachabilityCreateWithName(nil, "::1")))
print("empty", flags(SCNetworkReachabilityCreateWithName(nil, "")))
print("invalid", flags(SCNetworkReachabilityCreateWithName(nil, "nobody.invalid")))
var bad = sockaddr()
print("bad", flags(SCNetworkReachabilityCreateWithAddress(nil, &bad)))
print("pair", flags(SCNetworkReachabilityCreateWithAddressPair(nil, nil, nil)))
let r = four("127.0.0.1", 99)!
func shown(_ r: SCNetworkReachability) -> String { "\(r)".replacingOccurrences(of: "0x[0-9a-f]+", with: "0x", options: .regularExpression) }
print(shown(r), CFGetTypeID(r) == SCNetworkReachabilityGetTypeID())
print(shown(SCNetworkReachabilityCreateWithName(nil, "localhost")!))
let sixth = six("::1")!
print(shown(sixth))
final class Box { var n = 0 }
let box = Box()
var c = SCNetworkReachabilityContext(version: 0, info: Unmanaged.passUnretained(box).toOpaque(), retain: nil, release: nil, copyDescription: nil)
print("callback", SCNetworkReachabilitySetCallback(r, { t, f, info in
    let b = Unmanaged<Box>.fromOpaque(info!).takeUnretainedValue()
    b.n += 1
    print("told", String(f.rawValue, radix: 16), b.n, pthread_main_np())
}, &c))
print("scheduled", SCNetworkReachabilityScheduleWithRunLoop(r, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue))
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
print("times", box.n)
print("again", SCNetworkReachabilityScheduleWithRunLoop(r, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue))
print("queue meanwhile", SCNetworkReachabilitySetDispatchQueue(r, .main), SCError(), String(cString: SCErrorString(SCError())))
print("off", SCNetworkReachabilityUnscheduleFromRunLoop(r, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue), SCNetworkReachabilityUnscheduleFromRunLoop(r, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue))
print("off again", SCNetworkReachabilityUnscheduleFromRunLoop(r, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue), SCError())
let q = DispatchQueue(label: "q")
print("queue", SCNetworkReachabilitySetDispatchQueue(r, q))
Thread.sleep(forTimeInterval: 0.3)
print("queue twice", SCNetworkReachabilitySetDispatchQueue(r, q), SCError())
print("none", SCNetworkReachabilitySetDispatchQueue(r, nil), SCNetworkReachabilitySetDispatchQueue(r, nil), SCError())
print("callback nil", SCNetworkReachabilitySetCallback(r, nil, nil))
let byName = SCNetworkReachabilityCreateWithName(nil, "localhost")!
SCNetworkReachabilitySetCallback(byName, { _, f, i in print("by name", String(f.rawValue, radix: 16), i == nil) }, nil)
SCNetworkReachabilitySetDispatchQueue(byName, q)
Thread.sleep(forTimeInterval: 0.5)
for s: Int32 in [0, 1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010, 2001, 2002, 2003, 2004, 2005, 3001, 3002, 3003, 3004, 3005, 4001, 22, 1, 9999] { print(s, String(cString: SCErrorString(s))) }
let e = SCCopyLastError()
print(CFErrorGetDomain(e) as String, CFErrorGetCode(e), kCFErrorDomainSystemConfiguration)
print(kSCStatusOK, kSCStatusFailed, kSCStatusInvalidArgument, kSCStatusAccessError, kSCStatusNoKey, kSCStatusKeyExists, kSCStatusLocked, kSCStatusNeedLock, kSCStatusNoStoreSession, kSCStatusNoStoreServer, kSCStatusNotifierActive, kSCStatusNoPrefsSession, kSCStatusPrefsBusy, kSCStatusNoConfigFile, kSCStatusNoLink, kSCStatusStale, kSCStatusMaxLink, kSCStatusReachabilityUnknown)
let all: [SCNetworkReachabilityFlags] = [.transientConnection, .reachable, .connectionRequired, .connectionOnTraffic, .interventionRequired, .connectionOnDemand, .isLocalAddress, .isDirect, .isWWAN, .connectionAutomatic]
print(all.map { String($0.rawValue, radix: 16) })
print(SCNetworkReachabilityFlags.reachable, [.reachable, .isDirect] as SCNetworkReachabilityFlags)
