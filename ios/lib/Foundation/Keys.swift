// What an object has at a key, however its class calls it, and what of NSObject's own few ask for.

func _capital(_ key: String) -> String { key.prefix(1).uppercased() + key.dropFirst() }
nonisolated(unsafe) var _versions: [ObjectIdentifier: Int] = [:]

extension NSObject {
    /// What reads the key: a variable of this name, or what else Apple's guide to key-value coding lists, in its order.
    final func _reader(_ key: String) -> ((AnyObject, Any?, Any?) -> Any?)? {
        if let f = _message(self, key, 1) { return f }
        let name = _capital(key)
        // `isFinished` comes before a `finished()`, which may be a class's of ours that no app sees.
        if let f = _message(self, "get" + name, 0) ?? _message(self, "is" + name, 1) ?? (key.utf8.contains(58) ? nil : _message(self, key, 0)) { return f }
        for one in ["is" + name, "_get" + name, "_" + key] { if let f = _message(self, one, 1) ?? _message(self, one, 0) { return f } }
        return nil
    }
    /// What writes it: a variable, or a method `setKey:`, `_setKey:` or `setIsKey:`
    final func _writer(_ key: String) -> ((AnyObject, Any?, Any?) -> Any?)? {
        if let f = _message(self, key, 2) { return f }
        let name = _capital(key)
        return _message(self, "set\(name):", 0) ?? _message(self, "_set\(name):", 0) ?? _message(self, "is" + name, 2) ?? _message(self, "setIs\(name):", 0)
    }
    /// A list or a set that the object has only by methods that count it and hand out what is in it
    final func _counted(_ key: String) -> Any? {
        let name = _capital(key)
        guard _message(self, "countOf" + name, 0) != nil else { return nil }
        if _message(self, "objectIn\(name)AtIndex:", 0) != nil || _message(self, key + "AtIndexes:", 0) != nil { return CountedArray(self, key) }
        if _message(self, "enumeratorOf" + name, 0) != nil, _message(self, "memberOf\(name):", 0) != nil { return CountedSet(self, key) }
        return nil
    }
    /// Whether what is there can't be nothing: a number or a structure, and no object
    final func _isNumber(_ key: String) -> Bool {
        guard let now = _reader(key)?(self, nil, nil), !(type(of: now) is AnyClass) else { return false }
        return now as AnyObject is NSValue
    }
}
/// A list that is asked of the object each time somebody looks at it
final class CountedArray: NSArray, @unchecked Sendable {
    private let of: NSObject, name: String, key: String
    init(_ of: NSObject, _ key: String) { (self.of, self.key, name) = (of, key, _capital(key)); super.init() }
    required init?(coder: NSCoder) { nil }
    required init(arrayLiteral all: Any...) { fatalError() }
    override var count: Int { _message(of, "countOf" + name, 0)?(of, nil, nil) as? Int ?? 0 }
    override func object(at i: Int) -> Any {
        if let one = _message(of, "objectIn\(name)AtIndex:", 0) { return one(of, i, nil) ?? NSNull() }
        return ((_message(of, key + "AtIndexes:", 0)?(of, IndexSet(integer: i), nil)) as? [Any])?.first ?? NSNull()
    }
}
final class CountedSet: NSSet, @unchecked Sendable {
    private let of: NSObject, name: String
    init(_ of: NSObject, _ key: String) { (self.of, name) = (of, _capital(key)); super.init() }
    required init?(coder: NSCoder) { nil }
    required init(arrayLiteral all: Any...) { fatalError() }
    override var count: Int { _message(of, "countOf" + name, 0)?(of, nil, nil) as? Int ?? 0 }
    override func member(_ x: Any) -> Any? { _message(of, "memberOf\(name):", 0)?(of, x, nil) }
    override func objectEnumerator() -> NSEnumerator { _message(of, "enumeratorOf" + name, 0)?(of, nil, nil) as? NSEnumerator ?? NSArray().objectEnumerator() }
}
/// Recovers as an error of Swift's says it does
final class _Recovery: NSObject {
    private let error: any RecoverableError
    init(_ e: any RecoverableError) { error = e }
    override func attemptRecovery(fromError _: any Error, optionIndex i: Int) -> Bool { error.attemptRecovery(optionIndex: i) }
    override func attemptRecovery(fromError _: any Error, optionIndex i: Int, delegate: Any?, didRecoverSelector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
        error.attemptRecovery(optionIndex: i) { done in if let delegate, let didRecoverSelector { didRecoverSelector.send(to: delegate as AnyObject, done, contextInfo) } }
    }
}
extension Selector: CustomReflectable { public var customMirror: Mirror { Mirror(reflecting: name) } }

extension NSObject {
    public func performSelector(onMainThread selector: Selector, with a: Any?, waitUntilDone wait: Bool) { performSelector(onMainThread: selector, with: a, waitUntilDone: wait, modes: nil) }
    public func performSelector(onMainThread selector: Selector, with a: Any?, waitUntilDone wait: Bool, modes: [String]?) { perform(selector, on: .main, with: a, waitUntilDone: wait, modes: modes) }
    public func perform(_ selector: Selector, on thread: Thread, with a: Any?, waitUntilDone wait: Bool) { perform(selector, on: thread, with: a, waitUntilDone: wait, modes: nil) }
    /// The thread does it when its run loop turns in one of the modes. One that runs no loop never does.
    public func perform(_ selector: Selector, on thread: Thread, with a: Any?, waitUntilDone wait: Bool, modes: [String]?) {
        if modes?.isEmpty == true { return }
        if wait, thread === Thread.current { selector.send(to: self, a); return }
        let done = wait ? DispatchSemaphore(value: 0) : nil
        RunLoop.of(thread).perform(inModes: modes?.map { RunLoop.Mode($0) } ?? [.common]) { [self] in selector.send(to: self, a); done?.signal() }
        done?.wait()
    }
}
