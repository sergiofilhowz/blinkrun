import Foundation

// The names of Darwin's C library that Glibc has under others, or not at all.

public typealias mach_port_t = UInt32
public typealias mach_msg_type_number_t = UInt32
public typealias natural_t = UInt32
public typealias integer_t = Int32
public typealias kern_return_t = Int32
public typealias task_flavor_t = UInt32
public typealias task_info_t = UnsafeMutablePointer<integer_t>
public typealias thread_t = mach_port_t
public typealias thread_act_array_t = UnsafeMutablePointer<thread_t>
public typealias vm_address_t = UInt
public typealias vm_size_t = UInt
public typealias OSStatus = Int32
public typealias OSType = UInt32
public typealias FourCharCode = UInt32
public let KERN_SUCCESS: kern_return_t = 0
public let TASK_VM_INFO = 22
public let RENAME_EXCL = 4
public let noErr: OSStatus = 0
public let NSOSStatusErrorDomain = "NSOSStatusErrorDomain"
public let mach_task_self_: mach_port_t = 0

public struct mach_timebase_info_data_t: Sendable {
    public var numer: UInt32, denom: UInt32
    public init() { (numer, denom) = (0, 0) }
}
@discardableResult public func mach_timebase_info(_ out: UnsafeMutablePointer<mach_timebase_info_data_t>) -> kern_return_t {
    (out.pointee.numer, out.pointee.denom) = (1, 1)
    return KERN_SUCCESS
}
public func mach_absolute_time() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

/// The part of the real structure that says how much memory the process has.
public struct task_vm_info_data_t: Sendable {
    public var virtual_size: UInt64 = 0, region_count: Int32 = 0, page_size: Int32 = 0, resident_size: UInt64 = 0, resident_size_peak: UInt64 = 0, phys_footprint: UInt64 = 0
    public init() {}
}
public func task_info(_ task: mach_port_t, _ flavor: task_flavor_t, _ out: task_info_t?, _ count: UnsafeMutablePointer<mach_msg_type_number_t>) -> kern_return_t {
    guard flavor == task_flavor_t(TASK_VM_INFO), let out else { unready("task_info(\(flavor))") }
    guard let parts = (try? String(contentsOfFile: "/proc/self/statm", encoding: .utf8))?.split(separator: " ").compactMap({ UInt64($0) }), parts.count > 2 else { return 5 }
    let page = UInt64(sysconf(Int32(_SC_PAGESIZE)))
    var info = task_vm_info_data_t()
    (info.virtual_size, info.page_size, info.resident_size, info.phys_footprint) = (parts[0] * page, Int32(page), parts[1] * page, (parts[1] - parts[2]) * page)
    UnsafeMutableRawPointer(out).storeBytes(of: info, as: task_vm_info_data_t.self)
    return KERN_SUCCESS
}
public func task_threads(_ task: mach_port_t, _ list: UnsafeMutablePointer<thread_act_array_t?>, _ count: UnsafeMutablePointer<mach_msg_type_number_t>) -> kern_return_t { unready() }
@discardableResult public func mach_port_deallocate(_ task: mach_port_t, _ port: mach_port_t) -> kern_return_t { KERN_SUCCESS }
@discardableResult public func vm_deallocate(_ task: mach_port_t, _ at: vm_address_t, _ size: vm_size_t) -> kern_return_t { KERN_SUCCESS }

public func pthread_main_np() -> Int32 { Thread.isMainThread ? 1 : 0 }
public func pthread_get_stacksize_np(_ thread: pthread_t) -> Int {
    var attr = pthread_attr_t(), size = 0
    pthread_getattr_np(thread, &attr)
    pthread_attr_getstacksize(&attr, &size)
    pthread_attr_destroy(&attr)
    return size
}
/// A function of Glibc that Swift doesn't see.
private func hidden<F>(_ name: String, as: F.Type) -> F { unsafeBitCast(dlsym(nil, name), to: F.self) }
private let pthread_getattr_np = hidden("pthread_getattr_np", as: (@convention(c) (pthread_t, UnsafeMutablePointer<pthread_attr_t>) -> Int32).self)
private let renameat2 = hidden("renameat2", as: (@convention(c) (Int32, UnsafePointer<CChar>, Int32, UnsafePointer<CChar>, UInt32) -> Int32).self)

/// Renames only where nothing stands yet (`RENAME_EXCL`), as Linux's own call does.
public func renamex_np(_ from: UnsafePointer<CChar>, _ to: UnsafePointer<CChar>, _ flags: UInt32) -> Int32 {
    guard flags == UInt32(RENAME_EXCL) else { unready("renamex_np with flags \(flags)") }
    return renameat2(AT_FDCWD, from, AT_FDCWD, to, 1)
}

extension stat {
    public var st_mtimespec: timespec { st_mtim }
    public var st_atimespec: timespec { st_atim }
    public var st_ctimespec: timespec { st_ctim }
}

public func NSClassFromString(named name: String) -> AnyClass? { nil }
