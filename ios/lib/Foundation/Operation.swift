// Operations and the queues that run them: what an operation waits for is counted when one of those ends.

open class Operation: NSObject, @unchecked Sendable {
    @_foreign("NSOperationQueuePriority") public enum QueuePriority: Int, Sendable { case veryLow = -8, low = -4, normal = 0, high = 4, veryHigh = 8 }
    private var running = false, done = false
    /// What was last told of `isReady` and `isFinished`, which a class of the app's may say itself
    fileprivate var wasFinished = false
    fileprivate weak var queue: OperationQueue?
    private let line = _Line()
    private var waiting: [Weak<Operation>] = []
    public private(set) var dependencies: [Operation] = []
    open var completionBlock: (@Sendable () -> Void)?
    open var queuePriority = QueuePriority.normal
    open var qualityOfService = QualityOfService.default
    open var threadPriority = 0.5
    open var name: String?
    public private(set) var stops = false
    public override init() {}

    open var isCancelled: Bool { stops }
    open var isExecuting: Bool { running }
    open var isFinished: Bool { done }
    open var isConcurrent: Bool { false }
    open var isAsynchronous: Bool { isConcurrent }
    /// One that is cancelled waits for nobody.
    open var isReady: Bool { stops || dependencies.allSatisfy { $0.isFinished } }

    open func start() {
        if !stops {
            turns("isExecuting") { running = true }
            main()
        }
        // Those who wait for it and its queue hear of it first, and then who watches it.
        done = true
        ended()
        if running { turns("isExecuting") { running = false } }
        KeyWatchers.tell(self, "isFinished", false)
    }
    open func main() {}
    open func cancel() {
        if stops { return }
        turns("isReady") { turns("isCancelled") { stops = true } }
        queue?.look()
    }
    private func turns(_ key: String, _ f: () -> Void) {
        KeyWatchers.will(self, key, bySetter: true)
        f()
        KeyWatchers.did(self, key, bySetter: true)
    }
    open func addDependency(_ op: Operation) {
        dependencies.append(op)
        op.waiting.append(Weak(self))
    }
    open func removeDependency(_ op: Operation) {
        dependencies.removeAll { $0 === op }
        op.waiting.removeAll { $0.object === self }
        queue?.look()
    }
    @available(*, noasync, message: "Use completionBlock or a dependent Operation instead") open func waitUntilFinished() { if !isFinished { line.wait() } }

    /// It has ended: who waits for it goes on.
    private func ended() {
        guard !wasFinished else { return }
        wasFinished = true
        line.callAll()
        let block = completionBlock
        completionBlock = nil
        let own = queue
        for one in waiting { if let o = one.object, o.isReady { KeyWatchers.tell(o, "isReady", false) } }
        own?.finished(self)
        for one in waiting { one.object?.queue?.look() }
        waiting = []
        if let block { DispatchQueue.global().async(execute: block) }
    }
    /// A class of the app's that says itself how far it is tells so by these.
    open override func didChangeValue(forKey key: String) {
        super.didChangeValue(forKey: key)
        if key == "isFinished" || key == "finished", isFinished { ended() }
        if key == "isReady" || key == "ready" { queue?.look() }
    }
}
open class BlockOperation: Operation, @unchecked Sendable {
    public private(set) var executionBlocks: [@Sendable () -> Void]
    public convenience init(block: @escaping @Sendable () -> Void) { self.init(); executionBlocks = [block] }
    public override init() { executionBlocks = []; super.init() }
    open func addExecutionBlock(_ block: @escaping @Sendable () -> Void) { executionBlocks.append(block) }
    open override func main() { for one in executionBlocks { one() } }
}

open class OperationQueue: NSObject, ProgressReporting, @unchecked Sendable {
    public static let defaultMaxConcurrentOperationCount = -1
    private static let one = OperationQueue(DispatchQueue.main)
    open class var main: OperationQueue { one }
    private static var within: [Int: OperationQueue] = [:]
    open class var current: OperationQueue? { within[_hostSerial()] ?? (Thread.isMainThread ? one : nil) }

    private var waits: [Operation] = [], runs: [Operation] = []
    private let line = _Line(), target: DispatchQueue?
    open var name: String?
    open var qualityOfService = QualityOfService.default
    open var maxConcurrentOperationCount = -1 { didSet { look() } }
    open var isSuspended = false { didSet { look() } }
    open var underlyingQueue: DispatchQueue?
    public private(set) lazy var progress = Progress(totalUnitCount: 0)
    private init(_ target: DispatchQueue) { self.target = target; super.init(); name = "NSOperationQueue Main Queue"; maxConcurrentOperationCount = 1 }
    public override init() { target = nil }

    open var operations: [Operation] { runs + waits }
    open var operationCount: Int { runs.count + waits.count }
    open func addOperation(_ op: Operation) {
        precondition(op.queue == nil && !op.isFinished, "*** -[NSOperationQueue addOperation:]: operation is finished or in a queue already")
        op.queue = self
        count(true)
        waits.append(op)
        count(false)
        look()
    }
    public func addOperation(_ block: @escaping @Sendable () -> Void) { addOperation(BlockOperation(block: block)) }
    @available(*, noasync, message: "Use addBarrierBlock or a dependent Operations instead") open func addOperations(_ ops: [Operation], waitUntilFinished wait: Bool) {
        for one in ops { addOperation(one) }
        if wait { for one in ops { one.waitUntilFinished() } }
    }
    open func addBarrierBlock(_ block: @escaping @Sendable () -> Void) {
        let op = Barrier(block: block)
        op.before = operations
        addOperation(op)
    }
    private final class Barrier: BlockOperation, @unchecked Sendable {
        var before: [Operation] = []
        override var isReady: Bool { before.allSatisfy { $0.isFinished } }
    }
    open func cancelAllOperations() { for one in operations { one.cancel() } }
    @available(*, noasync, message: "Use addBarrierBlock or a dependent Operations instead") open func waitUntilAllOperationsAreFinished() { while operationCount > 0 { line.wait() } }

    /// Who watches how many there are hears before and after.
    private func count(_ before: Bool) {
        if KeyWatchers.all.isEmpty { return }
        for k in before ? ["operations", "operationCount"] : ["operationCount", "operations"] { if before { willChangeValue(forKey: k) } else { didChangeValue(forKey: k) } }
    }
    /// Begins all that may.
    fileprivate func look() {
        while !isSuspended, maxConcurrentOperationCount < 0 || runs.count < maxConcurrentOperationCount {
            // A barrier lets nothing past it.
            let end = waits.firstIndex { $0 is Barrier }.map { $0 == 0 ? 1 : $0 } ?? waits.count
            if runs.contains(where: { $0 is Barrier }) { return }
            var best: Int?
            for i in 0..<end where waits[i].isReady || waits[i].isCancelled { if best == nil || waits[i].queuePriority.rawValue > waits[best!].queuePriority.rawValue { best = i } }
            guard let best else { return }
            let op = waits.remove(at: best)
            runs.append(op)
            (underlyingQueue ?? target ?? .global()).async { [self] in
                let me = _stackSerial(), before = OperationQueue.within[me]
                OperationQueue.within[me] = self
                op.start()
                OperationQueue.within[me] = before
            }
        }
    }
    fileprivate func finished(_ op: Operation) {
        count(true)
        runs.removeAll { $0 === op }
        waits.removeAll { $0 === op }
        count(false)
        op.queue = nil
        if operationCount == 0 { line.callAll() }
        look()
    }
}

// MARK: What tells with a queue, and in time

extension NotificationCenter {
    @discardableResult public func addObserver(forName name: Notification.Name?, object: Any?, queue: OperationQueue?, using block: @escaping @Sendable (Notification) -> Void) -> any NSObjectProtocol {
        guard let queue else { return observe(name, object, block) }
        return observe(name, object) { note in
            // Who posts waits until it is told, as on Apple's systems.
            if queue === OperationQueue.main && Thread.isMainThread { return block(note) }
            queue.addOperations([BlockOperation { block(note) }], waitUntilFinished: true)
        }
    }

    public final class Notifications: AsyncSequence, @unchecked Sendable {
        public typealias Element = Notification
        private let center: NotificationCenter, name: Notification.Name, object: AnyObject?
        init(_ c: NotificationCenter, _ n: Notification.Name, _ o: AnyObject?) { (center, name, object) = (c, n, o) }
        /// It hears from the moment it is made, and no longer than it lives.
        public typealias AsyncIterator = Iterator
        public final class Iterator: AsyncIteratorProtocol {
            private var own: AsyncStream<Notification>.AsyncIterator, center: NotificationCenter, token: any NSObjectProtocol
            init(_ n: Notifications) {
                let (stream, to) = AsyncStream<Notification>.makeStream(bufferingPolicy: .bufferingNewest(7))
                (own, center) = (stream.makeAsyncIterator(), n.center)
                token = n.center.observe(n.name, n.object) { to.yield($0) }
            }
            deinit { center.removeObserver(token) }
            public func next() async -> Notification? { await own.next() }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(self) }
    }
    public func notifications(named n: Notification.Name, object: AnyObject? = nil) -> Notifications { Notifications(self, n, object) }
}
