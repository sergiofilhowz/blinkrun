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
public typealias Fixed = Int32
public typealias Fract = Int32
public typealias ResType = FourCharCode
public typealias OSErr = Int16
public typealias ScriptCode = Int16
public typealias LangCode = Int16
public typealias RegionCode = Int16
public typealias SInt8 = Int8
public typealias SInt16 = Int16
public typealias SInt32 = Int32
public typealias SInt64 = Int64
public typealias OptionBits = UInt32
public typealias ByteCount = UInt
public typealias ItemCount = UInt
public typealias UniCharCount = UInt
public typealias StringPtr = UnsafeMutablePointer<UInt8>
public typealias ConstStringPtr = UnsafePointer<UInt8>
public let KERN_SUCCESS: kern_return_t = 0, KERN_FAILURE: kern_return_t = 5, KERN_INVALID_ARGUMENT: kern_return_t = 4
public let TASK_VM_INFO: Int32 = 22, MACH_TASK_BASIC_INFO: Int32 = 20
public let noErr: OSStatus = 0
public let mach_task_self_: mach_port_t = 0x103
public func mach_task_self() -> mach_port_t { return mach_task_self_ }

@_foreign public struct mach_timebase_info: Sendable {
    public var numer: UInt32, denom: UInt32
    public init() { (numer, denom) = (0, 0) }
    public init(numer: UInt32, denom: UInt32) { (self.numer, self.denom) = (numer, denom) }
}
public typealias mach_timebase_info_data_t = mach_timebase_info
@discardableResult public func mach_timebase_info(_ out: UnsafeMutablePointer<mach_timebase_info_data_t>!) -> kern_return_t { out.pointee = mach_timebase_info(numer: 1, denom: 1); return KERN_SUCCESS }
public func mach_absolute_time() -> UInt64 { return _now(0) }
public func mach_continuous_time() -> UInt64 { return _now(0) }
public func clock_gettime_nsec_np(_ clock: clockid_t) -> UInt64 { var t = timespec(); clock_gettime(clock, &t); return UInt64(t.tv_sec) * 1_000_000_000 + UInt64(t.tv_nsec) }

/// What the kernel counts of a process's memory. What Linux doesn't tell is 0, which is what a simulator has in most of it.
@_foreign @_layout(372, 4) public struct task_vm_info: Sendable {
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
public typealias task_vm_info_data_t = task_vm_info
@_foreign public struct time_value: Sendable {
    public var seconds: integer_t, microseconds: integer_t
    public init() { (seconds, microseconds) = (0, 0) }
    public init(seconds: integer_t, microseconds: integer_t) { (self.seconds, self.microseconds) = (seconds, microseconds) }
}
public typealias time_value_t = time_value
@_foreign @_layout(48, 4) public struct mach_task_basic_info: Sendable {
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
@discardableResult public func vm_deallocate(_ task: mach_port_t, _ at: vm_address_t, _ size: vm_size_t) -> kern_return_t { return KERN_SUCCESS }

/// How much memory an app may still have, on a phone with room to spare.
public func os_proc_available_memory() -> Int { return 2 << 30 }
public func malloc_size(_ p: UnsafeRawPointer!) -> Int { return _native_block_size(Int(bitPattern: p)) }
public func malloc_good_size(_ size: Int) -> Int { return (size + 15) & ~15 }

// MARK: Libraries

public let RTLD_LAZY: Int32 = 1, RTLD_NOW: Int32 = 2, RTLD_LOCAL: Int32 = 4, RTLD_GLOBAL: Int32 = 8
/// Whether what a screen reader reads is drawn up though none asks for it. Here it always is; a test that has Apple's libAccessibility do it is told so.
private var drawnUp: Int32 = 1
private let accessibility = UnsafeMutableRawPointer(bitPattern: 0xA110), wholeProgram = UnsafeMutableRawPointer(bitPattern: 0xA111)
/// The functions of IOKit's that make what a finger or a key says, in a program that has UIKit: a name's, or nil
public var _hardware: ((String) -> UnsafeMutableRawPointer?)?
private let hardware = UnsafeMutableRawPointer(bitPattern: 0xA112)
/// Libraries of Apple's aren't here, and nil says so, but for the ones above and for the program itself.
public func dlopen(_ path: UnsafePointer<CChar>!, _ mode: Int32) -> UnsafeMutableRawPointer! {
    guard let path else { return wholeProgram }
    let name = String(cString: path)
    if _hardware != nil, name.hasSuffix("/IOKit.framework/IOKit") || name.hasSuffix("/BackBoardServices.framework/BackBoardServices") { return hardware }
    return name.hasSuffix("/libAccessibility.dylib") ? accessibility : nil
}
// Who would have a say in where tasks run puts a function in one of these. Only that for the pool's work is ever called.
private var hooks: [String: UnsafeMutableRawPointer] = [:]
private func hook(_ name: String) -> UnsafeMutableRawPointer {
    if name == "swift_task_enqueueGlobal_hook" { return UnsafeMutableRawPointer(bitPattern: _poolHook())! }
    if let it = hooks[name] { return it }
    let made = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 8)
    memset(made, 0, 16)
    hooks[name] = made
    if name == "malloc_logger" { _native_tell_blocks(Int(bitPattern: made)) }
    return made
}
/// Whether a test of Swift Testing runs now. In one of XCTest its functions have nothing to say, and aren't found.
public var _isInTesting: () -> Bool = { false }
public func dlsym(_ from: UnsafeMutableRawPointer!, _ symbol: UnsafePointer<CChar>!) -> UnsafeMutableRawPointer! {
    let name = String(cString: symbol)
    let whole = from == wholeProgram || from == UnsafeMutableRawPointer(bitPattern: -2)
    if whole, name == "malloc_logger" || name.hasPrefix("swift_task_enqueue") && name.hasSuffix("_hook") { return hook(name) }
    if whole, name.hasPrefix("$s") {
        let at = _symbol(name)
        if at == 1, name.hasPrefix("$s7Testing"), !_isInTesting() { return nil }
        if at == 1 { unready("dlsym of \(name)") }
        return UnsafeMutableRawPointer(bitPattern: at)
    }
    if whole {
        let at = _symbol(name)
        if at == 1 { unready("dlsym of \(name)") }
        return UnsafeMutableRawPointer(bitPattern: at)
    }
    if let from, from == hardware { return _hardware?(name) }
    guard let from, from == accessibility else { return nil }
    let get: @convention(c) () -> Int32 = { drawnUp }, put: @convention(c) (Int32) -> Void = { drawnUp = $0 }
    return name == "_AXSAutomationEnabled" ? unsafeBitCast(get, to: UnsafeMutableRawPointer.self) : name == "_AXSSetAutomationEnabled" ? unsafeBitCast(put, to: UnsafeMutableRawPointer.self) : nil
}
/// The program is the only one that is loaded.
public func _dyld_image_count() -> UInt32 { return 1 }
public func _dyld_get_image_name(_ i: UInt32) -> UnsafePointer<CChar>! { return i == 0 ? UnsafePointer(CommandLine.unsafeArgv[0]) : nil }
public func _dyld_get_image_header(_ i: UInt32) -> UnsafePointer<mach_header>! { return i == 0 ? unready("_dyld_get_image_header") : nil }
public func _dyld_get_image_vmaddr_slide(_ i: UInt32) -> Int { return i == 0 ? unready("_dyld_get_image_vmaddr_slide") : 0 }
public struct mach_header {
    public var magic: UInt32, cputype: Int32, cpusubtype: Int32, filetype: UInt32, ncmds: UInt32, sizeofcmds: UInt32, flags: UInt32
    public init() { (magic, cputype, cpusubtype, filetype, ncmds, sizeofcmds, flags) = (0, 0, 0, 0, 0, 0, 0) }
    public init(magic: UInt32, cputype: Int32, cpusubtype: Int32, filetype: UInt32, ncmds: UInt32, sizeofcmds: UInt32, flags: UInt32) { (self.magic, self.cputype, self.cpusubtype, self.filetype, self.ncmds, self.sizeofcmds, self.flags) = (magic, cputype, cpusubtype, filetype, ncmds, sizeofcmds, flags) }
}
@discardableResult public func dlclose(_ library: UnsafeMutableRawPointer!) -> Int32 { return 0 }
