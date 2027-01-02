@_exported import Foundation

// Work for later, when nobody looks. A simulator has no such time and says so to who asks for some.

open class BGTaskRequest: NSObject, NSCopying, @unchecked Sendable { public let identifier: String; open var earliestBeginDate: Date?; fileprivate init(own: String) { identifier = own }; open func copy(with: NSZone? = nil) -> Any { self } }
open class BGAppRefreshTaskRequest: BGTaskRequest, @unchecked Sendable { public init(identifier: String) { super.init(own: identifier) } }
open class BGProcessingTaskRequest: BGTaskRequest, @unchecked Sendable { open var requiresNetworkConnectivity = false, requiresExternalPower = false; public init(identifier: String) { super.init(own: identifier) } }
open class BGHealthResearchTaskRequest: BGProcessingTaskRequest, @unchecked Sendable { open var protectionTypeOfRequiredData: NSString = "" }
open class BGContinuedProcessingTaskRequest: BGTaskRequest, @unchecked Sendable { @_foreign public enum SubmissionStrategy: Int, Sendable { case fail, queue }; @_foreign public struct Resources: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let gpu = Self(rawValue: 1) }; open var title: String, subtitle: String, strategy = SubmissionStrategy.queue, requiredResources: Resources = []; public init(identifier: String, title: String, subtitle: String) { (self.title, self.subtitle) = (title, subtitle); super.init(own: identifier) } }
open class BGTask: NSObject, @unchecked Sendable { public let identifier: String; open var expirationHandler: (() -> Void)?; fileprivate init(_ i: String) { identifier = i }; open func setTaskCompleted(success: Bool) {} }
open class BGAppRefreshTask: BGTask, @unchecked Sendable {}
open class BGProcessingTask: BGTask, @unchecked Sendable {}
open class BGHealthResearchTask: BGProcessingTask, @unchecked Sendable {}
open class BGContinuedProcessingTask: BGTask, ProgressReporting, @unchecked Sendable { public let progress = Progress(totalUnitCount: 0); open private(set) var title = "", subtitle = ""; open func updateTitle(_ t: String, subtitle s: String) { (title, subtitle) = (t, s) } }
open class BGTaskScheduler: NSObject, @unchecked Sendable {
    public struct Error: _BridgedStoredNSError, @unchecked Sendable {
        public let _nsError: NSError
        public init(_nsError e: NSError) { _nsError = e }
        @_foreign("BGTaskSchedulerErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = BGTaskScheduler.Error; case unavailable = 1, tooManyPendingTaskRequests, notPermitted, immediateRunIneligible }
        public static var errorDomain: String { "BGTaskSchedulerErrorDomain" }
        public static let unavailable = Code.unavailable, tooManyPendingTaskRequests = Code.tooManyPendingTaskRequests, notPermitted = Code.notPermitted, immediateRunIneligible = Code.immediateRunIneligible
    }
    public static let shared = BGTaskScheduler(), errorDomain = "BGTaskSchedulerErrorDomain"
    open class var supportedResources: BGContinuedProcessingTaskRequest.Resources { [] }
    private var known: Set<String> = []
    private static var permitted: [String] { Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String] ?? [] }
    private func isPermitted(_ i: String) -> Bool { Self.permitted.contains { $0 == i || $0.hasSuffix("*") && i.hasPrefix($0.dropLast()) } }
    @discardableResult open func register(forTaskWithIdentifier i: String, using: DispatchQueue?, launchHandler: @escaping (BGTask) -> Void) -> Bool {
        guard isPermitted(i) else { return false }
        precondition(known.insert(i).inserted, "Launch handler for task with identifier \(i) has already been registered")
        return true
    }
    /// Who asks for work that nobody would do is stopped, before anything else is looked at. SwiftUI's own way to say who does it counts too.
    open func submit(_ r: BGTaskRequest) throws {
        guard known.contains(r.identifier) || _BackgroundWork.named.contains(r.identifier) else { _raise(.internalInconsistencyException, "No launch handler registered for task with identifier \(r.identifier)") }
        throw Error(isPermitted(r.identifier) ? .unavailable : .notPermitted)
    }
    open func submitTaskRequest(_ r: BGTaskRequest, completionHandler f: @escaping @Sendable ((any Swift.Error)?) -> Void) { do { try submit(r); f(nil) } catch { DispatchQueue.global().async { f(error) } } }
    open func submitTaskRequest(_ r: BGTaskRequest) async throws { try submit(r) }
    open func cancel(taskRequestWithIdentifier: String) {}
    open func cancelAllTaskRequests() {}
    open func getPendingTaskRequests(completionHandler f: @escaping ([BGTaskRequest]) -> Void) { DispatchQueue.global().async { f([]) } }
    open func pendingTaskRequests() async -> [BGTaskRequest] { [] }
}
