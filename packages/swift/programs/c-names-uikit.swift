import UIKit

// The names of C come with UIKit as they do with Foundation.
var parts = tm(), when: time_t = 86_400
gmtime_r(&when, &parts)
print(parts.tm_mday, strtol("z", nil, 36), ffs(16))
var system = utsname()
uname(&system)
let machine = Mirror(reflecting: system.machine).children.reduce("") { text, one in
    guard let c = one.value as? Int8, c != 0 else { return text }
    return text + String(UnicodeScalar(UInt8(c)))
}
print(machine, system.machine.1, withUnsafePointer(to: &system.sysname) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } })
var limit = rlimit()
print(getrlimit(RLIMIT_STACK, &limit), String(reflecting: type(of: limit)))
var info = kinfo_proc(), ask = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()], size = MemoryLayout<kinfo_proc>.stride
print(sysctl(&ask, UInt32(ask.count), &info, &size, nil, 0), info.kp_proc.p_flag & P_TRACED != 0)
