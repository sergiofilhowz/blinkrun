// What Apple's kernel has of its own: ports, tasks, clocks and names of its types.

import Native

public typealias mach_port_t = UInt32
public typealias mach_port_name_t = UInt32
public typealias mach_msg_type_number_t = UInt32
public typealias natural_t = UInt32
public typealias integer_t = Int32
public typealias kern_return_t = Int32
public typealias task_t = mach_port_t
public typealias task_flavor_t = UInt32
public typealias task_info_t = UnsafeMutablePointer<integer_t>
public typealias thread_t = mach_port_t
public typealias thread_act_t = mach_port_t
public typealias thread_act_array_t = UnsafeMutablePointer<thread_t>
public typealias vm_address_t = UInt
public typealias vm_size_t = UInt
public typealias mach_vm_address_t = UInt64
public typealias mach_vm_size_t = UInt64
public typealias OSStatus = Int32
public typealias OSType = UInt32
public typealias FourCharCode = UInt32
public let KERN_SUCCESS: kern_return_t = 0, KERN_FAILURE: kern_return_t = 5, KERN_INVALID_ARGUMENT: kern_return_t = 4
public let TASK_VM_INFO: Int32 = 22, MACH_TASK_BASIC_INFO: Int32 = 20
public let noErr: OSStatus = 0
public let mach_task_self_: mach_port_t = 0x103
public func mach_task_self() -> mach_port_t { return mach_task_self_ }

public struct mach_timebase_info_data_t: Sendable {
    public var numer: UInt32, denom: UInt32
    public init() { (numer, denom) = (0, 0) }
    public init(numer: UInt32, denom: UInt32) { (self.numer, self.denom) = (numer, denom) }
}
public typealias mach_timebase_info = mach_timebase_info_data_t
@discardableResult public func mach_timebase_info(_ out: UnsafeMutablePointer<mach_timebase_info_data_t>!) -> kern_return_t { out.pointee = mach_timebase_info_data_t(numer: 1, denom: 1); return KERN_SUCCESS }
public func mach_absolute_time() -> UInt64 { return _now(0) }
public func mach_continuous_time() -> UInt64 { return _now(0) }
public func clock_gettime_nsec_np(_ clock: clockid_t) -> UInt64 { var t = timespec(); clock_gettime(clock, &t); return UInt64(t.tv_sec) * 1_000_000_000 + UInt64(t.tv_nsec) }

/// What the kernel counts of a process's memory. What Linux doesn't tell is 0, which is what a simulator has in most of it.
public struct task_vm_info_data_t: Sendable {
    public var virtual_size: mach_vm_size_t = 0, region_count: integer_t = 0, page_size: integer_t = 0, resident_size: mach_vm_size_t = 0, resident_size_peak: mach_vm_size_t = 0
    public var device: mach_vm_size_t = 0, device_peak: mach_vm_size_t = 0, `internal`: mach_vm_size_t = 0, internal_peak: mach_vm_size_t = 0, external: mach_vm_size_t = 0
    public var external_peak: mach_vm_size_t = 0, reusable: mach_vm_size_t = 0, reusable_peak: mach_vm_size_t = 0, purgeable_volatile_pmap: mach_vm_size_t = 0, purgeable_volatile_resident: mach_vm_size_t = 0
    public var purgeable_volatile_virtual: mach_vm_size_t = 0, compressed: mach_vm_size_t = 0, compressed_peak: mach_vm_size_t = 0, compressed_lifetime: mach_vm_size_t = 0, phys_footprint: mach_vm_size_t = 0
    public var min_address: mach_vm_size_t = 0, max_address: mach_vm_size_t = 0
    public var ledger_phys_footprint_peak: Int64 = 0, ledger_purgeable_nonvolatile: Int64 = 0, ledger_purgeable_novolatile_compressed: Int64 = 0, ledger_purgeable_volatile: Int64 = 0
    public var ledger_purgeable_volatile_compressed: Int64 = 0, ledger_tag_network_nonvolatile: Int64 = 0, ledger_tag_network_nonvolatile_compressed: Int64 = 0, ledger_tag_network_volatile: Int64 = 0
    public var ledger_tag_network_volatile_compressed: Int64 = 0, ledger_tag_media_footprint: Int64 = 0, ledger_tag_media_footprint_compressed: Int64 = 0, ledger_tag_media_nofootprint: Int64 = 0
    public var ledger_tag_media_nofootprint_compressed: Int64 = 0, ledger_tag_graphics_footprint: Int64 = 0, ledger_tag_graphics_footprint_compressed: Int64 = 0, ledger_tag_graphics_nofootprint: Int64 = 0
    public var ledger_tag_graphics_nofootprint_compressed: Int64 = 0, ledger_tag_neural_footprint: Int64 = 0, ledger_tag_neural_footprint_compressed: Int64 = 0, ledger_tag_neural_nofootprint: Int64 = 0
    public var ledger_tag_neural_nofootprint_compressed: Int64 = 0
    public var limit_bytes_remaining: UInt64 = 0, decompressions: integer_t = 0
    // C has these three right after a number of four bytes, where Swift would leave a gap.
    private var swapins: Half = (0, 0), total: Half = (0, 0), peak: Half = (0, 0)
    private typealias Half = (UInt32, UInt32)
    private static func whole(_ h: Half) -> Int64 { return Int64(bitPattern: UInt64(h.0) | UInt64(h.1) << 32) }
    private static func halves(_ n: Int64) -> Half { return (UInt32(truncatingIfNeeded: n), UInt32(truncatingIfNeeded: n >> 32)) }
    public var ledger_swapins: Int64 { get { return Self.whole(swapins) } set { swapins = Self.halves(newValue) } }
    public var ledger_tag_neural_nofootprint_total: Int64 { get { return Self.whole(total) } set { total = Self.halves(newValue) } }
    public var ledger_tag_neural_nofootprint_peak: Int64 { get { return Self.whole(peak) } set { peak = Self.halves(newValue) } }
    public init() {}
}
public typealias task_vm_info = task_vm_info_data_t
public struct time_value: Sendable {
    public var seconds: integer_t, microseconds: integer_t
    public init() { (seconds, microseconds) = (0, 0) }
    public init(seconds: integer_t, microseconds: integer_t) { (self.seconds, self.microseconds) = (seconds, microseconds) }
}
public typealias time_value_t = time_value
public struct mach_task_basic_info: Sendable {
    public var virtual_size: mach_vm_size_t = 0, resident_size: mach_vm_size_t = 0, resident_size_max: mach_vm_size_t = 0
    /// Of the threads that are over
    public var user_time = time_value_t(), system_time = time_value_t()
    public var policy: Int32 = 0, suspend_count: integer_t = 0
    public init() {}
}
public typealias mach_task_basic_info_data_t = mach_task_basic_info
/// How many words of `task_vm_info` there were in each of its versions: who asks has room for one of them.
private let versions = [93, 89, 87, 86, 84, 42, 38, 36]
public func task_info(_ task: task_t, _ flavor: task_flavor_t, _ out: task_info_t!, _ count: UnsafeMutablePointer<mach_msg_type_number_t>!) -> kern_return_t {
    let parts = _native_memory(), all = UInt64(parts[0]), here = UInt64(parts[1]), ofFiles = UInt64(parts[2]), own = here - min(here, ofFiles)
    var used = rusage()
    getrusage(RUSAGE_SELF, &used)
    let most = max(here, UInt64(used.ru_maxrss))
    func give<T>(_ info: T, _ words: Int) -> kern_return_t {
        withUnsafeBytes(of: info) { UnsafeMutableRawPointer(out!).copyMemory(from: $0.baseAddress!, byteCount: words * 4) }
        count.pointee = mach_msg_type_number_t(words)
        return KERN_SUCCESS
    }
    switch Int32(flavor) {
    case TASK_VM_INFO:
        guard let words = versions.first(where: { $0 <= Int(count.pointee) }) else { return KERN_INVALID_ARGUMENT }
        var info = task_vm_info_data_t()
        (info.virtual_size, info.page_size, info.resident_size, info.resident_size_peak) = (all, 16384, here, most)
        (info.internal, info.internal_peak, info.external, info.external_peak) = (own, max(own, most - min(most, ofFiles)), ofFiles, ofFiles)
        (info.phys_footprint, info.ledger_phys_footprint_peak) = (own, Int64(info.internal_peak))
        return give(info, words)
    case MACH_TASK_BASIC_INFO:
        guard count.pointee >= 12 else { return KERN_INVALID_ARGUMENT }
        var info = mach_task_basic_info()
        (info.virtual_size, info.resident_size, info.resident_size_max, info.policy) = (all, here, most, 1)
        return give(info, 12)
    default: unready("task_info(\(flavor))")
    }
}
public func task_threads(_ task: task_t, _ list: UnsafeMutablePointer<thread_act_array_t?>!, _ count: UnsafeMutablePointer<mach_msg_type_number_t>!) -> kern_return_t { unready("task_threads") }
@discardableResult public func mach_port_deallocate(_ task: mach_port_t, _ port: mach_port_t) -> kern_return_t { return KERN_SUCCESS }
@discardableResult public func vm_deallocate(_ task: mach_port_t, _ at: vm_address_t, _ size: vm_size_t) -> kern_return_t { return KERN_SUCCESS }

/// How much memory an app may still have, on a phone with room to spare.
public func os_proc_available_memory() -> Int { return 2 << 30 }
public func malloc_size(_ p: UnsafeRawPointer!) -> Int { return _native_block_size(Int(bitPattern: p)) }
public func malloc_good_size(_ size: Int) -> Int { return (size + 15) & ~15 }
/// What the heap can give back to the system it has given back by itself: nothing more, it says.
@discardableResult public func malloc_zone_pressure_relief(_ zone: OpaquePointer?, _ goal: Int) -> Int { return 0 }

// MARK: Which processes there are

public let CTL_KERN: Int32 = 1, CTL_HW: Int32 = 6, KERN_PROC: Int32 = 14, KERN_PROC_ALL: Int32 = 0
public struct extern_proc: Sendable { public var p_pid: pid_t = 0; public init() {} }
public struct eproc: Sendable { public var e_ppid: pid_t = 0; public init() {} }
public struct kinfo_proc: Sendable { public var kp_proc = extern_proc(), kp_eproc = eproc(); public init() {} }
/// The one question it answers: which processes there are, and what each came from.
public func sysctl(_ name: UnsafeMutablePointer<Int32>!, _ count: UInt32, _ out: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<Int>!, _ new: UnsafeMutableRawPointer!, _ newSize: Int) -> Int32 {
    guard count == 4, name[0] == CTL_KERN, name[1] == KERN_PROC, name[2] == KERN_PROC_ALL else { return done(-ENOENT) }
    var all: [kinfo_proc] = []
    for name in _native_list("/proc") {
        // The name, in brackets, may have anything in it: what follows its last bracket is the state and where it came from.
        guard let pid = pid_t(name), let line = _native_text("/proc/\(name)/stat"), let after = line.split(separator: ")").last?.split(separator: " "), after.count > 1, let from = pid_t(after[1]) else { continue }
        var k = kinfo_proc()
        (k.kp_proc.p_pid, k.kp_eproc.e_ppid) = (pid, from)
        all.append(k)
    }
    let bytes = all.count * MemoryLayout<kinfo_proc>.stride
    guard let out else { size.pointee = bytes; return 0 }
    guard size.pointee >= bytes else { return done(-ENOMEM) }
    all.withUnsafeBytes { out.copyMemory(from: $0.baseAddress!, byteCount: bytes) }
    size.pointee = bytes
    return 0
}
public func sysctlbyname(_ name: String, _ out: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<Int>!, _ new: UnsafeMutableRawPointer!, _ newSize: Int) -> Int32 {
    func text(_ s: String) -> Int32 {
        let bytes = Array(s.utf8) + [0]
        if let out { guard size.pointee >= bytes.count else { return done(-ENOMEM) }; out.copyMemory(from: bytes, byteCount: bytes.count) }
        size.pointee = bytes.count
        return 0
    }
    func number(_ n: Int, _ width: Int) -> Int32 {
        if let out { if width == 4 { out.storeBytes(of: Int32(n), as: Int32.self) } else { out.storeBytes(of: n, as: Int.self) } }
        size.pointee = width
        return 0
    }
    switch name {
    case "hw.machine": return text("arm64")
    case "hw.model", "hw.product": return text("iPhone18,1")
    case "hw.ncpu", "hw.activecpu", "hw.logicalcpu", "hw.logicalcpu_max", "hw.physicalcpu", "hw.physicalcpu_max": return number(6, 4)
    case "hw.memsize": return number(8 << 30, 8)
    case "hw.pagesize", "hw.pagesize32": return number(16384, 8)
    case "hw.cachelinesize": return number(128, 8)
    case "hw.tbfrequency": return number(24_000_000, 8)
    case "hw.byteorder": return number(1234, 4)
    case "hw.cputype": return number(16_777_228, 4)
    case "hw.cpusubtype": return number(2, 4)
    case "hw.cpu64bit_capable", "hw.packages", "hw.epoch", "hw.optional.arm64", "hw.optional.neon", "hw.optional.floatingpoint", "sysctl.proc_native": return number(1, 4)
    case "hw.vectorunit", "sysctl.proc_translated": return number(0, 4)
    case "vm.pagesize": return number(16384, 4)
    case "kern.ostype": return text("Darwin")
    case "kern.osrelease": return text("27.2.0")
    case "kern.osrevision": return number(199_506, 4)
    case "kern.version": return text("Darwin Kernel Version 27.2.0")
    case "kern.osversion": return text("24C100")
    case "kern.osproductversion": return text("27.2")
    case "kern.hostname": return text("iPhone")
    case "kern.argmax": return number(1 << 20, 4)
    case "kern.posix1version": return number(200_112, 4)
    case "kern.ngroups": return number(16, 4)
    case "kern.job_control", "kern.saved_ids": return number(1, 4)
    case "kern.boottime":
        var boot = timeval()
        boot.tv_sec = Int(_now(1) / 1_000_000_000) - Int(_now(0) / 1_000_000_000)
        if let out { guard size.pointee >= 16 else { return done(-ENOMEM) }; out.storeBytes(of: boot, as: timeval.self) }
        size.pointee = 16
        return 0
    // What an iPhone answers and isn't known here
    case "hw.physmem", "hw.usermem", "hw.l1dcachesize", "hw.l1icachesize", "hw.l2cachesize", "hw.cpufamily", "hw.cpusubfamily", "hw.target", "hw.targettype", "hw.nperflevels",
         "hw.perflevel0.physicalcpu", "hw.perflevel1.physicalcpu", "hw.perflevel0.logicalcpu", "hw.perflevel1.logicalcpu", "kern.maxproc", "kern.maxfiles", "kern.maxfilesperproc",
         "kern.maxprocperuid", "kern.ipc.somaxconn", "kern.ipc.maxsockbuf", "kern.uuid", "kern.bootsessionuuid", "kern.waketime", "kern.sleeptime", "kern.proc.pid", "kern.proc.all",
         "machdep.cpu.brand_string", "machdep.cpu.core_count", "vm.swapusage", "vm.loadavg", "vm.page_free_count", "kern.memorystatus_vm_pressure_level",
         "kern.monotonicclock_usecs": unready("sysctl `\(name)`")
    default: return done(-ENOENT)
    }
}

// MARK: Libraries

public let RTLD_LAZY: Int32 = 1, RTLD_NOW: Int32 = 2, RTLD_LOCAL: Int32 = 4, RTLD_GLOBAL: Int32 = 8
/// Whether what a screen reader reads is drawn up though none asks for it. Here it always is; a test that has Apple's libAccessibility do it is told so.
private var drawnUp: Int32 = 1
private let accessibility = UnsafeMutableRawPointer(bitPattern: 0xA110), wholeProgram = UnsafeMutableRawPointer(bitPattern: 0xA111)
/// Libraries of Apple's aren't here, and nil says so, but for the one above and for the program itself.
public func dlopen(_ path: String?, _ mode: Int32) -> UnsafeMutableRawPointer! {
    guard let path else { return wholeProgram }
    return path.hasSuffix("/libAccessibility.dylib") ? accessibility : nil
}
// Who would have a say in where tasks run puts a function in one of these. All of them run here in one thread, in the order in
// which they can go on, which is what such a function is for: it is kept, and never called.
private var hooks: [String: UnsafeMutableRawPointer] = [:]
private func hook(_ name: String) -> UnsafeMutableRawPointer {
    if let it = hooks[name] { return it }
    let made = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 8)
    memset(made, 0, 16)
    hooks[name] = made
    if name == "swift_task_enqueueGlobal_hook" { _setPoolHook(made) }
    if name == "malloc_logger" { _native_tell_blocks(Int(bitPattern: made)) }
    return made
}
public func dlsym(_ from: UnsafeMutableRawPointer!, _ name: String) -> UnsafeMutableRawPointer! {
    let whole = from == wholeProgram || from == UnsafeMutableRawPointer(bitPattern: -2)
    if whole, name == "malloc_logger" || name.hasPrefix("swift_task_enqueue") && name.hasSuffix("_hook") { return hook(name) }
    guard let from, from == accessibility else { return nil }
    let get: @convention(c) () -> Int32 = { drawnUp }, put: @convention(c) (Int32) -> Void = { drawnUp = $0 }
    return name == "_AXSAutomationEnabled" ? unsafeBitCast(get, to: UnsafeMutableRawPointer.self) : name == "_AXSSetAutomationEnabled" ? unsafeBitCast(put, to: UnsafeMutableRawPointer.self) : nil
}
@discardableResult public func dlclose(_ library: UnsafeMutableRawPointer!) -> Int32 { return 0 }
