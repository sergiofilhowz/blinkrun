// Core Foundation's ways for one part of a program to hear of another: run loops by what C needs, files that are watched and ports with
// names. There is one program here, so a port of another's is never found.

public typealias _CFKeep = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias _CFLeave = @convention(c) (UnsafeRawPointer?) -> Void
public typealias _CFSay = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
private func kept(_ i: UnsafeMutableRawPointer?, _ keep: _CFKeep?) -> UnsafeMutableRawPointer? { i.flatMap { i in keep.map { UnsafeMutableRawPointer(mutating: $0(i)) } ?? i } }

// MARK: Run loops

public struct CFRunLoopTimerContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public struct CFRunLoopObserverContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public typealias CFRunLoopTimerCallBack = @convention(c) (CFRunLoopTimer?, UnsafeMutableRawPointer?) -> Void
public typealias CFRunLoopObserverCallBack = @convention(c) (CFRunLoopObserver?, CFRunLoopActivity, UnsafeMutableRawPointer?) -> Void
/// What was given to a timer or an observer and goes with it
final class _CFGiven: @unchecked Sendable {
    let context: CFRunLoopTimerContext, order: CFIndex
    private var isLeft = false
    init(_ c: CFRunLoopTimerContext?, _ o: CFIndex) { var c = c ?? CFRunLoopTimerContext(); c.info = kept(c.info, c.retain); (context, order) = (c, o) }
    func leave() { if !isLeft { isLeft = true; if let i = context.info { context.release?(i) } } }
    deinit { leave() }
}
public func CFRunLoopTimerCreate(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ callout: CFRunLoopTimerCallBack!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) -> CFRunLoopTimer! {
    let given = _CFGiven(context?.pointee, order), t = CFRunLoopTimerCreateWithHandler(allocator, fireDate, interval, flags, order) { callout($0, given.context.info) }!
    t.given = given
    return t
}
public func CFRunLoopTimerGetContext(_ timer: CFRunLoopTimer!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) { context.pointee = timer.given?.context ?? CFRunLoopTimerContext() }
public func CFRunLoopTimerGetOrder(_ timer: CFRunLoopTimer!) -> CFIndex { timer.given?.order ?? 0 }
public func CFRunLoopObserverCreate(_ allocator: CFAllocator!, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ callout: CFRunLoopObserverCallBack!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) -> CFRunLoopObserver! {
    let given = _CFGiven((context?.pointee).map { CFRunLoopTimerContext(version: $0.version, info: $0.info, retain: $0.retain, release: $0.release, copyDescription: $0.copyDescription) }, order)
    let o = CFRunLoopObserver(CFRunLoopActivity(rawValue: activities), repeats, order) { callout($0, $1, given.context.info) }
    o.given = given
    return o
}
public func CFRunLoopObserverGetContext(_ observer: CFRunLoopObserver!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) {
    let c = observer.given?.context ?? CFRunLoopTimerContext()
    context.pointee = CFRunLoopObserverContext(version: c.version, info: c.info, retain: c.retain, release: c.release, copyDescription: c.copyDescription)
}
public func CFRunLoopObserverDoesRepeat(_ observer: CFRunLoopObserver!) -> Bool { observer.repeats }
public func CFRunLoopObserverGetActivities(_ observer: CFRunLoopObserver!) -> CFOptionFlags { observer.activities.rawValue }
public func CFRunLoopObserverGetOrder(_ observer: CFRunLoopObserver!) -> CFIndex { observer.order }
public func CFRunLoopObserverIsValid(_ observer: CFRunLoopObserver!) -> Bool { observer.isValid }
public func CFRunLoopIsWaiting(_ rl: CFRunLoop!) -> Bool { rl.own.isResting }
public func CFRunLoopAddCommonMode(_ rl: CFRunLoop!, _ mode: CFRunLoopMode!) { rl.own.addCommon(RunLoop.Mode(mode.rawValue as String)) }
public func CFRunLoopCopyAllModes(_ rl: CFRunLoop!) -> CFArray! { NSArray(array: rl.own.allModes.map(\.rawValue)) }
public func CFRunLoopGetNextTimerFireDate(_ rl: CFRunLoop!, _ mode: CFRunLoopMode!) -> CFAbsoluteTime { rl.own.nextDate(RunLoop.Mode(mode.rawValue as String))?.timeIntervalSinceReferenceDate ?? 0 }

/// What a source is made with that a port of the kernel's wakes. There is no kernel of that kind here: `CFRunLoopSourceCreate` says so.
public struct CFRunLoopSourceContext1 {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!
    public var equal: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean)!, hash: (@convention(c) (UnsafeRawPointer?) -> CFHashCode)!
    public var getPort: (@convention(c) (UnsafeMutableRawPointer?) -> mach_port_t)!, perform: (@convention(c) (UnsafeMutableRawPointer?, CFIndex, CFAllocator?, UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!, equal: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean)!, hash: (@convention(c) (UnsafeRawPointer?) -> CFHashCode)!, getPort: (@convention(c) (UnsafeMutableRawPointer?) -> mach_port_t)!, perform: (@convention(c) (UnsafeMutableRawPointer?, CFIndex, CFAllocator?, UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)!) {
        (self.version, self.info, self.retain, self.release, self.copyDescription, self.equal, self.hash, self.getPort, self.perform) = (version, info, retain, release, copyDescription, equal, hash, getPort, perform)
    }
}

// MARK: Files that are watched

public typealias CFFileDescriptorNativeDescriptor = Int32
public typealias CFFileDescriptorCallBack = @convention(c) (CFFileDescriptor?, CFOptionFlags, UnsafeMutableRawPointer?) -> Void
public var kCFFileDescriptorReadCallBack: CFOptionFlags { 1 }
public var kCFFileDescriptorWriteCallBack: CFOptionFlags { 2 }
public struct CFFileDescriptorContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)!, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> Unmanaged<CFString>?)!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)!, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> Unmanaged<CFString>?)!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public final class CFFileDescriptor: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFFileDescriptorGetTypeID() }
    fileprivate let file: Int32, closes: Bool, told: CFFileDescriptorCallBack?
    fileprivate var context: CFFileDescriptorContext, isValid = true, source: CFRunLoopSource?
    /// What is waited for. Each is told of once, until it's asked for again.
    private var on: CFOptionFlags = 0, isScheduled = 0, watcher = 0
    fileprivate init(_ f: Int32, _ c: Bool, _ b: CFFileDescriptorCallBack?, _ x: CFFileDescriptorContext?) {
        (file, closes, told, context) = (f, c, b, x ?? CFFileDescriptorContext())
        if let i = context.info, let keep = context.retain { context.info = keep(i) }
    }
    fileprivate func made(_ order: Int) -> CFRunLoopSource {
        if let source { return source }
        var c = CFRunLoopSourceContext()
        c.info = Unmanaged.passUnretained(self).toOpaque()
        c.schedule = { i, _, _ in let s = Unmanaged<CFFileDescriptor>.fromOpaque(i!).takeUnretainedValue(); s.isScheduled += 1; s.watch() }
        c.cancel = { i, _, _ in let s = Unmanaged<CFFileDescriptor>.fromOpaque(i!).takeUnretainedValue(); s.isScheduled -= 1; s.watch() }
        c.perform = { i in Unmanaged<CFFileDescriptor>.fromOpaque(i!).takeUnretainedValue().perform() }
        source = CFRunLoopSourceCreate(nil, order, &c)
        return source!
    }
    private var events: UInt16 { (on & 1 != 0 ? 1 : 0) | (on & 2 != 0 ? 4 : 0) }
    fileprivate func ask(_ k: CFOptionFlags, _ yes: Bool) { if yes { on |= k & 3 } else { on &= ~k }; watch() }
    /// A stack of its own waits while there is something to wait for.
    private func watch() {
        if watcher != 0 { _wake(watcher); return }
        guard isValid, isScheduled > 0, events != 0 else { return }
        watcher = _spawn { [self] in
            while isValid, isScheduled > 0, events != 0 { let came = _waitFiles([(file, events)])[0]; if came & 32 != 0 { break }; if came != 0 { source?.fire(); break } }
            watcher = 0
        }
    }
    private func perform() {
        guard isValid, events != 0 else { return }
        let came = _look([(file, events)])[0], kinds: CFOptionFlags = (on & 1 != 0 && came & ~4 != 0 ? 1 : 0) | (on & 2 != 0 && came & 4 != 0 ? 2 : 0)
        on &= ~kinds
        if kinds != 0 { told?(self, kinds, context.info) }
        watch()
    }
    fileprivate func invalidate() {
        guard isValid else { return }
        isValid = false
        if watcher != 0 { _wake(watcher) }
        if let source { CFRunLoopSourceInvalidate(source) }
        source = nil
        if closes { leaveFile(file) }
        if let i = context.info { context.release?(i) }
        context.info = nil
    }
}
public func CFFileDescriptorCreate(_ allocator: CFAllocator!, _ fd: CFFileDescriptorNativeDescriptor, _ closeOnInvalidate: Bool, _ callout: CFFileDescriptorCallBack!, _ context: UnsafePointer<CFFileDescriptorContext>!) -> CFFileDescriptor! { fcntl(fd, F_GETFD) < 0 ? nil : CFFileDescriptor(fd, closeOnInvalidate, callout, context?.pointee) }
public func CFFileDescriptorGetNativeDescriptor(_ f: CFFileDescriptor!) -> CFFileDescriptorNativeDescriptor { f.isValid ? f.file : -1 }
public func CFFileDescriptorIsValid(_ f: CFFileDescriptor!) -> Bool { f.isValid }
public func CFFileDescriptorGetContext(_ f: CFFileDescriptor!, _ context: UnsafeMutablePointer<CFFileDescriptorContext>!) { context.pointee = f.context }
public func CFFileDescriptorInvalidate(_ f: CFFileDescriptor!) { f.invalidate() }
public func CFFileDescriptorEnableCallBacks(_ f: CFFileDescriptor!, _ callBackTypes: CFOptionFlags) { if f.isValid { f.ask(callBackTypes, true) } }
public func CFFileDescriptorDisableCallBacks(_ f: CFFileDescriptor!, _ callBackTypes: CFOptionFlags) { if f.isValid { f.ask(callBackTypes, false) } }
public func CFFileDescriptorCreateRunLoopSource(_ allocator: CFAllocator!, _ f: CFFileDescriptor!, _ order: CFIndex) -> CFRunLoopSource! { f.isValid ? f.made(order) : nil }

// MARK: Ports with names

public var kCFMessagePortSuccess: Int32 { 0 }
public var kCFMessagePortSendTimeout: Int32 { -1 }
public var kCFMessagePortReceiveTimeout: Int32 { -2 }
public var kCFMessagePortIsInvalid: Int32 { -3 }
public var kCFMessagePortTransportError: Int32 { -4 }
public var kCFMessagePortBecameInvalidError: Int32 { -5 }
public struct CFMessagePortContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public typealias CFMessagePortCallBack = @convention(c) (CFMessagePort?, Int32, CFData?, UnsafeMutableRawPointer?) -> Unmanaged<CFData>?
public typealias CFMessagePortInvalidationCallBack = @convention(c) (CFMessagePort?, UnsafeMutableRawPointer?) -> Void
public final class CFMessagePort: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFMessagePortGetTypeID() }
    fileprivate var name: String?, context: CFMessagePortContext, isValid = true, gone: CFMessagePortInvalidationCallBack?
    fileprivate let told: CFMessagePortCallBack?, isRemote: Bool
    fileprivate var source: CFRunLoopSource?, queue: DispatchQueue?
    fileprivate struct Letter { let id: Int32, data: Data?, answer: ((CFData?) -> Void)? }
    private var letters: [Letter] = []
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var homes: [String: CFMessagePort] = [:], far: [String: CFMessagePort] = [:]

    private init(_ n: String?, _ b: CFMessagePortCallBack?, _ c: CFMessagePortContext?, isRemote r: Bool) {
        (name, told, context, isRemote) = (n, b, c ?? CFMessagePortContext(), r)
        context.info = kept(context.info, context.retain)
    }
    /// A name that somebody has already gives who has it.
    fileprivate static func local(_ n: String?, _ b: CFMessagePortCallBack?, _ c: CFMessagePortContext?) -> (CFMessagePort, isNew: Bool) {
        lock.withLock {
            if let n, let old = homes[n] { return (old, false) }
            let p = CFMessagePort(n, b, c, isRemote: false)
            if let n { homes[n] = p }
            return (p, true)
        }
    }
    fileprivate static func remote(_ n: String) -> CFMessagePort? {
        lock.withLock {
            if let old = far[n] { return old }
            if homes[n] == nil { return nil }
            let p = CFMessagePort(n, nil, nil, isRemote: true)
            far[n] = p
            return p
        }
    }
    fileprivate var partner: CFMessagePort? { Self.lock.withLock { name.flatMap { Self.homes[$0] } } }
    fileprivate func rename(_ n: String) -> Bool {
        Self.lock.withLock {
            if Self.homes[n] != nil { return false }
            if let name { Self.homes[name] = nil }
            name = n
            Self.homes[n] = self
            return true
        }
    }
    fileprivate func made(_ order: Int) -> CFRunLoopSource {
        if let source { return source }
        var c = CFRunLoopSourceContext()
        c.info = Unmanaged.passUnretained(self).toOpaque()
        c.perform = { i in Unmanaged<CFMessagePort>.fromOpaque(i!).takeUnretainedValue().perform() }
        source = CFRunLoopSourceCreate(nil, order, &c)
        if Self.lock.withLock({ !letters.isEmpty }) { source!.fire() }
        return source!
    }
    fileprivate func take(_ l: Letter) { Self.lock.withLock { letters.append(l) }; if let queue { queue.async { [self] in perform() } } else { source?.fire() } }
    /// One letter at a time, as the loop goes round
    private func perform() {
        guard let (l, more) = Self.lock.withLock({ letters.isEmpty ? nil : (letters.removeFirst(), !letters.isEmpty) }), isValid else { return }
        let answer = told?(self, l.id, l.data as CFData?, context.info)?.takeRetainedValue()
        l.answer?(answer)
        if more { source?.fire() }
    }
    fileprivate func invalidate() {
        guard isValid else { return }
        isValid = false
        Self.lock.withLock { if let name { if isRemote { Self.far[name] = nil } else { Self.homes[name] = nil } } }
        if let source { CFRunLoopSourceInvalidate(source) }
        source = nil
        gone?(self, context.info)
        if let i = context.info { context.release?(i) }
        context.info = nil
        // Who spoke to it learns that it's gone.
        if !isRemote, let name { Self.lock.withLock { Self.far[name] }?.invalidate() }
    }
}
public func CFMessagePortCreateLocal(_ allocator: CFAllocator!, _ name: CFString!, _ callout: CFMessagePortCallBack!, _ context: UnsafeMutablePointer<CFMessagePortContext>!, _ shouldFreeInfo: UnsafeMutablePointer<DarwinBoolean>!) -> CFMessagePort! {
    let (p, isNew) = CFMessagePort.local(name as String?, callout, context?.pointee)
    shouldFreeInfo?.pointee = DarwinBoolean(!isNew)
    return p
}
public func CFMessagePortCreateRemote(_ allocator: CFAllocator!, _ name: CFString!) -> CFMessagePort! { CFMessagePort.remote(name as String) }
public func CFMessagePortIsRemote(_ ms: CFMessagePort!) -> Bool { ms.isRemote }
public func CFMessagePortGetName(_ ms: CFMessagePort!) -> CFString! { ms.name as CFString? }
public func CFMessagePortSetName(_ ms: CFMessagePort!, _ newName: CFString!) -> Bool { !ms.isRemote && ms.rename(newName as String) }
public func CFMessagePortGetContext(_ ms: CFMessagePort!, _ context: UnsafeMutablePointer<CFMessagePortContext>!) { context.pointee = ms.context }
public func CFMessagePortInvalidate(_ ms: CFMessagePort!) { ms.invalidate() }
public func CFMessagePortIsValid(_ ms: CFMessagePort!) -> Bool { ms.isValid }
public func CFMessagePortGetInvalidationCallBack(_ ms: CFMessagePort!) -> CFMessagePortInvalidationCallBack! { ms.gone }
public func CFMessagePortSetInvalidationCallBack(_ ms: CFMessagePort!, _ callout: CFMessagePortInvalidationCallBack!) { ms.gone = callout; if !ms.isValid { callout?(ms, ms.context.info) } }
public func CFMessagePortCreateRunLoopSource(_ allocator: CFAllocator!, _ local: CFMessagePort!, _ order: CFIndex) -> CFRunLoopSource! { local.isValid && !local.isRemote ? local.made(order) : nil }
public func CFMessagePortSetDispatchQueue(_ ms: CFMessagePort!, _ queue: DispatchQueue!) { ms.queue = queue }
/// Without a mode to wait in no answer is waited for. While it waits, its loop turns in that mode.
public func CFMessagePortSendRequest(_ remote: CFMessagePort!, _ msgid: Int32, _ data: CFData!, _ sendTimeout: CFTimeInterval, _ rcvTimeout: CFTimeInterval, _ replyMode: CFString!, _ returnData: UnsafeMutablePointer<Unmanaged<CFData>?>!) -> Int32 {
    guard remote.isValid, let home = remote.partner else { return kCFMessagePortIsInvalid }
    guard let replyMode else { home.take(.init(id: msgid, data: data as Data?, answer: nil)); return kCFMessagePortSuccess }
    var came: CFData?, isBack = false, c = CFRunLoopSourceContext()
    c.perform = { _ in }
    let here = CFRunLoop.of(.current), bell = CFRunLoopSourceCreate(nil, 0, &c)!, mode = CFRunLoopMode(replyMode)
    CFRunLoopAddSource(here, bell, mode)
    defer { CFRunLoopSourceInvalidate(bell) }
    home.take(.init(id: msgid, data: data as Data?) { (came, isBack) = ($0, true); bell.fire() })
    let end = CFAbsoluteTimeGetCurrent() + rcvTimeout
    while !isBack {
        let left = end - CFAbsoluteTimeGetCurrent()
        if left <= 0 { return kCFMessagePortReceiveTimeout }
        _ = RunLoop.current.turn(RunLoop.Mode(replyMode as String), _uptime(after: left), oneSource: true)
        if !isBack, !remote.isValid { return kCFMessagePortBecameInvalidError }
    }
    if let came { returnData?.pointee = .passRetained(came) }
    return kCFMessagePortSuccess
}

// Ports of the kernel's: of those there are none here.
public struct CFMachPortContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: _CFKeep!, release: _CFLeave!, copyDescription: _CFSay!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public typealias CFMachPortCallBack = @convention(c) (CFMachPort?, UnsafeMutableRawPointer?, CFIndex, UnsafeMutableRawPointer?) -> Void
public typealias CFMachPortInvalidationCallBack = @convention(c) (CFMachPort?, UnsafeMutableRawPointer?) -> Void
public final class CFMachPort: _CFKind, @unchecked Sendable { private init() {}; public var _cfType: CFTypeID { CFMachPortGetTypeID() } }
private func noKernel() -> Never { unready("a port of the kernel's (CFMachPort)") }
public func CFMachPortCreate(_ allocator: CFAllocator!, _ callout: CFMachPortCallBack!, _ context: UnsafeMutablePointer<CFMachPortContext>!, _ shouldFreeInfo: UnsafeMutablePointer<DarwinBoolean>!) -> CFMachPort! { noKernel() }
public func CFMachPortCreateWithPort(_ allocator: CFAllocator!, _ portNum: mach_port_t, _ callout: CFMachPortCallBack!, _ context: UnsafeMutablePointer<CFMachPortContext>!, _ shouldFreeInfo: UnsafeMutablePointer<DarwinBoolean>!) -> CFMachPort! { noKernel() }
public func CFMachPortGetPort(_ port: CFMachPort!) -> mach_port_t { noKernel() }
public func CFMachPortGetContext(_ port: CFMachPort!, _ context: UnsafeMutablePointer<CFMachPortContext>!) { noKernel() }
public func CFMachPortInvalidate(_ port: CFMachPort!) { noKernel() }
public func CFMachPortIsValid(_ port: CFMachPort!) -> Bool { noKernel() }
public func CFMachPortGetInvalidationCallBack(_ port: CFMachPort!) -> CFMachPortInvalidationCallBack! { noKernel() }
public func CFMachPortSetInvalidationCallBack(_ port: CFMachPort!, _ callout: CFMachPortInvalidationCallBack!) { noKernel() }
public func CFMachPortCreateRunLoopSource(_ allocator: CFAllocator!, _ port: CFMachPort!, _ order: CFIndex) -> CFRunLoopSource! { noKernel() }

// MARK: The register of sockets by their names, a program of NeXT's that no phone runs: nobody answers.

public func CFSocketRegisterValue(_ nameServerSignature: UnsafePointer<CFSocketSignature>!, _ timeout: CFTimeInterval, _ name: CFString!, _ value: CFPropertyList!) -> CFSocketError { .error }
public func CFSocketCopyRegisteredValue(_ nameServerSignature: UnsafePointer<CFSocketSignature>!, _ timeout: CFTimeInterval, _ name: CFString!, _ value: UnsafeMutablePointer<Unmanaged<CFPropertyList>?>!, _ nameServerAddress: UnsafeMutablePointer<Unmanaged<CFData>?>!) -> CFSocketError { .error }
public func CFSocketRegisterSocketSignature(_ nameServerSignature: UnsafePointer<CFSocketSignature>!, _ timeout: CFTimeInterval, _ name: CFString!, _ signature: UnsafePointer<CFSocketSignature>!) -> CFSocketError { .error }
public func CFSocketCopyRegisteredSocketSignature(_ nameServerSignature: UnsafePointer<CFSocketSignature>!, _ timeout: CFTimeInterval, _ name: CFString!, _ signature: UnsafeMutablePointer<CFSocketSignature>!, _ nameServerAddress: UnsafeMutablePointer<Unmanaged<CFData>?>!) -> CFSocketError { .error }
public func CFSocketUnregister(_ nameServerSignature: UnsafePointer<CFSocketSignature>!, _ timeout: CFTimeInterval, _ name: CFString!) -> CFSocketError { .error }
nonisolated(unsafe) private var registerPort: UInt16 = 2454
public func CFSocketGetDefaultNameRegistryPortNumber() -> UInt16 { registerPort }
public func CFSocketSetDefaultNameRegistryPortNumber(_ port: UInt16) { registerPort = port }

// MARK: Questions to the user from outside of an app, which an iPhone's apps can name but not ask

public final class CFUserNotification: @unchecked Sendable { private init() {} }
public typealias CFUserNotificationCallBack = @convention(c) (CFUserNotification?, CFOptionFlags) -> Void
