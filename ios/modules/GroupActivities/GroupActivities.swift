@_exported import Combine
@_exported import CoreTransferable
@_exported import Foundation
import UIKit

// Things that friends do together in a call. There is no call here: nobody can be asked, and no session ever comes.

public struct GroupActivityMetadata: Sendable, Codable, Equatable {
    public struct ActivityType: Sendable, Hashable, Codable { let name: String; public static let generic = Self(name: "generic"), watchTogether = Self(name: "watchTogether"), listenTogether = Self(name: "listenTogether"), createTogether = Self(name: "createTogether"), exploreTogether = Self(name: "exploreTogether"), learnTogether = Self(name: "learnTogether"), readTogether = Self(name: "readTogether"), shopTogether = Self(name: "shopTogether"), workoutTogether = Self(name: "workoutTogether") }
    public var title: String?, subtitle: String?, type = ActivityType.generic, fallbackURL: URL?, supportsContinuationOnTV = false, preferredBroadcastOptions = BroadcastOptions.screenSharing
    public var previewImage: CGImage? { get { nil } set {} }
    public struct BroadcastOptions: OptionSet, Sendable, Codable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let screenSharing = Self(rawValue: 1) }
    public init() {}
}
public enum GroupActivityActivationResult: Hashable, Sendable { case activationDisabled, activationPreferred, cancelled }
public protocol GroupActivity: Codable, Sendable {
    static var activityIdentifier: String { get }
    var metadata: GroupActivityMetadata { get async }
}
extension GroupActivity {
    public static var activityIdentifier: String { "\(Bundle.main.bundleIdentifier ?? "").\(Self.self)" }
    public func activate() async throws -> Bool { false }
    public func prepareForActivation() async -> GroupActivityActivationResult { .activationDisabled }
    /// The sessions that others begin: none ever comes.
    public static func sessions() -> GroupSession<Self>.Sessions { .init() }
}
public struct GroupActivityTransferRepresentation<A: GroupActivity> { public init(exporting: @escaping (A) async throws -> A) {} }
@MainActor public final class GroupStateObserver: ObservableObject { @Published public private(set) var isEligibleForGroupSession = false; public init() {} }
public struct Participant: Hashable, Sendable, Identifiable { public let id: UUID }
public enum Participants: Hashable, Sendable { case all, only(Set<Participant>); public static func only(_ p: Participant) -> Self { .only([p]) } }
public struct GroupSessionEvent: Sendable { public enum Action: Sendable { case play, pause, skip }; public let originator: Participant, action: Action, url: URL? }
public final class GroupSession<ActivityType: GroupActivity>: ObservableObject, @unchecked Sendable {
    public enum State { case waiting, joined, invalidated(reason: any Error) }
    @Published public var activity: ActivityType
    @Published public private(set) var state = State.waiting
    @Published public private(set) var activeParticipants: Set<Participant> = []
    public let id = UUID(), localParticipant = Participant(id: UUID()), isLocallyInitiated = false
    init(_ a: ActivityType) { activity = a }
    public func join() {}
    public func leave() {}
    public func end() {}
    public func requestForegroundPresentation() async -> Bool { false }
    public struct Sessions: AsyncSequence, Sendable {
        public typealias Element = GroupSession<ActivityType>
        public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> GroupSession<ActivityType>? { try? await Task.sleep(for: .seconds(86400 * 365)); return nil } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    }
}
public final class GroupSessionMessenger: @unchecked Sendable {
    public enum DeliveryMode: Sendable { case reliable, unreliable }
    public struct MessageContext: Sendable { public let source: Participant }
    public init<A: GroupActivity>(session: GroupSession<A>) {}
    public init<A: GroupActivity>(session: GroupSession<A>, deliveryMode: DeliveryMode) {}
    public func send<M: Codable>(_ m: M, to p: Participants = .all) async throws {}
    public func send<M: Codable>(_ m: M, to p: Participants = .all, completion f: @escaping ((any Error)?) -> Void) { f(nil) }
    public func send(_ d: Data, to p: Participants = .all) async throws {}
    public struct Messages<M: Sendable>: AsyncSequence, Sendable {
        public typealias Element = (M, MessageContext)
        public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> (M, MessageContext)? { try? await Task.sleep(for: .seconds(86400 * 365)); return nil } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    }
    public func messages<M: Codable & Sendable>(of t: M.Type) -> Messages<M> { Messages() }
    public func messages(of t: Data.Type) -> Messages<Data> { Messages() }
}
/// The sheet of the system with whom to do something: it has nobody to show.
open class GroupActivitySharingController: UIViewController {
    public var result: GroupActivitySharingResult { get async { .cancelled } }
    public init<A: GroupActivity>(_ a: A) throws { super.init(nibName: nil, bundle: nil); unready("the sheet of who does something together") }
    public init<A: GroupActivity>(preparationHandler f: @escaping () async throws -> A) { super.init(nibName: nil, bundle: nil); unready("the sheet of who does something together") }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
}
public enum GroupActivitySharingResult: Hashable, Sendable { case success, cancelled }
