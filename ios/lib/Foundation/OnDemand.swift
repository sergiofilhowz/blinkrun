// What an app asks for when it needs it: resources with tags, which its store keeps until then. Here they are in the app from the start
// (`OnDemandResources.plist` says which tags there are), and asking is over at once; a tag that nobody gave isn't found, as on a phone.

public let NSBundleResourceRequestLoadingPriorityUrgent: Double = .greatestFiniteMagnitude
extension NSNotification.Name { public static let NSBundleResourceRequestLowDiskSpace = NSNotification.Name("NSBundleResourceRequestLowDiskSpaceNotification") }

open class NSBundleResourceRequest: NSObject, ProgressReporting, @unchecked Sendable {
    public let tags: Set<String>, bundle: Bundle, progress = Progress(totalUnitCount: 1)
    open var loadingPriority = 0.5
    nonisolated(unsafe) fileprivate static var there: Set<String> = [], priorities: [String: Double] = [:]
    fileprivate static let lock = NSLock()
    public init(tags: Set<String>, bundle: Bundle) { (self.tags, self.bundle) = (tags, bundle) }
    public convenience init(tags: Set<String>) { self.init(tags: tags, bundle: .main) }
    private var known: Set<String> { Set((bundle.url(forResource: "OnDemandResources", withExtension: "plist").flatMap { NSDictionary(contentsOf: $0) }?["NSBundleResourceRequestTags"] as? [String: Any] ?? [:]).keys) }
    open func beginAccessingResources(completionHandler done: @escaping @Sendable ((any Error)?) -> Void) {
        let isKnown = tags.isSubset(of: known)
        if isKnown { Self.lock.withLock { Self.there.formUnion(tags) } }
        progress.completedUnitCount = 1
        DispatchQueue.global().async { done(isKnown ? nil : CocoaError(CocoaError.Code(rawValue: NSBundleOnDemandResourceInvalidTagError))) }
    }
    public func beginAccessingResources() async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in beginAccessingResources { e in if let e { c.resume(throwing: e) } else { c.resume() } } } }
    /// Whether somebody asked for them before: a phone hasn't them yet when the app is new.
    open func conditionallyBeginAccessingResources(completionHandler done: @escaping @Sendable (Bool) -> Void) { let yes = Self.lock.withLock { tags.isSubset(of: Self.there) }; DispatchQueue.global().async { done(yes) } }
    public func conditionallyBeginAccessingResources() async -> Bool { await withCheckedContinuation { c in conditionallyBeginAccessingResources { c.resume(returning: $0) } } }
    /// What nobody needs may go when the phone is full, which it never is.
    open func endAccessingResources() {}
}
extension Bundle {
    public func setPreservationPriority(_ priority: Double, forTags tags: Set<String>) { NSBundleResourceRequest.lock.withLock { for t in tags { NSBundleResourceRequest.priorities[t] = priority } } }
    public func preservationPriority(forTag tag: String) -> Double { NSBundleResourceRequest.lock.withLock { NSBundleResourceRequest.priorities[tag] ?? 0 } }
}
