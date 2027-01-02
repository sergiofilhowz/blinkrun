@_exported import AVFAudio
@_exported import Foundation

// Calls of an app that the system shows. Conversations are kept here; the system's page of a call isn't drawn, which is said once.

public struct Handle: Hashable, Codable, Sendable { public enum Kind: Hashable, Codable, Sendable { case generic, phoneNumber, emailAddress }; public let type: Kind, value: String, displayName: String?; public init(type t: Kind, value v: String, displayName d: String? = nil) { (type, value, displayName) = (t, v, d) } }
public final class Conversation: Identifiable, Hashable, @unchecked Sendable {
    public enum State: Hashable, Sendable { case idle, joining, joined, leaving, left }
    public enum EndedReason: Hashable, Sendable { case failed, remoteEnded, unanswered, joinedElsewhere, declinedElsewhere }
    public struct Capabilities: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let pausing = Self(rawValue: 1), playingTones = Self(rawValue: 2), video = Self(rawValue: 4), merging = Self(rawValue: 8), unmerging = Self(rawValue: 16) }
    public struct Update: Sendable { public var localMember: Handle?, members: Set<Handle>?, activeRemoteMembers: Set<Handle>?, capabilities: Capabilities?; public init(localMember l: Handle? = nil, members m: Set<Handle>? = nil, activeRemoteMembers a: Set<Handle>? = nil, capabilities c: Capabilities? = nil) { (localMember, members, activeRemoteMembers, capabilities) = (l, m, a, c) } }
    public enum Event: Sendable { case conversationStartedConnecting(Date), conversationConnected(Date), conversationEnded(Date, EndedReason), conversationUpdated(Update) }
    public let uuid: UUID
    public var id: UUID { uuid }
    public internal(set) var state = State.idle, members: Set<Handle> = [], capabilities: Capabilities = []
    init(_ u: UUID) { uuid = u }
    public static func == (a: Conversation, b: Conversation) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(uuid) }
}
open class ConversationAction: Identifiable, @unchecked Sendable { public enum State: Sendable { case idle, running, complete, failed }; public let uuid = UUID(); public private(set) var state = State.idle; public var id: UUID { uuid }; init() {}; public func fulfill() { state = .complete }; public func fail() { state = .failed } }
public final class StartConversationAction: ConversationAction, @unchecked Sendable { public let conversationUUID: UUID, handles: [Handle], isVideo: Bool; public init(conversationUUID u: UUID, handles h: [Handle], isVideo v: Bool) { (conversationUUID, handles, isVideo) = (u, h, v); super.init() }; public func fulfill(dateConnected: Date) { fulfill() } }
public final class JoinConversationAction: ConversationAction, @unchecked Sendable { public let conversationUUID: UUID; public init(conversationUUID u: UUID) { conversationUUID = u; super.init() }; public func fulfill(dateConnected: Date) { fulfill() } }
public final class EndConversationAction: ConversationAction, @unchecked Sendable { public let conversationUUID: UUID; public init(conversationUUID u: UUID) { conversationUUID = u; super.init() }; public func fulfill(dateEnded: Date) { fulfill() } }
public final class MuteConversationAction: ConversationAction, @unchecked Sendable { public let conversationUUID: UUID, isMuted: Bool; public init(conversationUUID u: UUID, isMuted m: Bool) { (conversationUUID, isMuted) = (u, m); super.init() } }
public final class PauseConversationAction: ConversationAction, @unchecked Sendable { public let conversationUUID: UUID, isPaused: Bool; public init(conversationUUID u: UUID, isPaused m: Bool) { (conversationUUID, isPaused) = (u, m); super.init() } }
public protocol ConversationManagerDelegate: AnyObject {
    func conversationManager(_ m: ConversationManager, conversationChanged c: Conversation)
    func conversationManagerDidBegin(_ m: ConversationManager)
    func conversationManagerDidReset(_ m: ConversationManager)
    func conversationManager(_ m: ConversationManager, perform a: ConversationAction)
    func conversationManager(_ m: ConversationManager, timedOutPerforming a: ConversationAction)
    func conversationManager(_ m: ConversationManager, didActivate s: AVAudioSession)
    func conversationManager(_ m: ConversationManager, didDeactivate s: AVAudioSession)
}
public final class ConversationManager: @unchecked Sendable {
    public struct Configuration: Sendable { public var ringtoneName: String?, iconTemplateImageData: Data?, maximumConversationGroups: Int, maximumConversationsPerConversationGroup: Int, includesConversationInRecents: Bool, supportsVideo: Bool, supportedHandleTypes: Set<Handle.Kind>; public init(ringtoneName r: String?, iconTemplateImageData i: Data?, maximumConversationGroups g: Int, maximumConversationsPerConversationGroup p: Int, includesConversationInRecents c: Bool, supportsVideo v: Bool, supportedHandleTypes h: Set<Handle.Kind>) { (ringtoneName, iconTemplateImageData, maximumConversationGroups, maximumConversationsPerConversationGroup, includesConversationInRecents, supportsVideo, supportedHandleTypes) = (r, i, g, p, c, v, h) } }
    public var configuration: Configuration
    public weak var delegate: (any ConversationManagerDelegate)? { didSet { DispatchQueue.main.async { self.delegate?.conversationManagerDidBegin(self) } } }
    public private(set) var conversations: [Conversation] = [], pendingActions: [ConversationAction] = []
    public init(configuration c: Configuration) { configuration = c }
    private func the(_ u: UUID) -> Conversation { if let c = conversations.first(where: { $0.uuid == u }) { return c }; let c = Conversation(u); conversations.append(c); return c }
    private func set(_ c: Conversation, _ s: Conversation.State) { c.state = s; if s == .left { conversations.removeAll { $0 === c } }; delegate?.conversationManager(self, conversationChanged: c) }
    public func reportNewIncomingConversation(uuid u: UUID, update p: Conversation.Update) async throws { _noted("a call comes in, which the system would show; nothing is drawn"); let c = the(u); c.members = p.members ?? []; c.capabilities = p.capabilities ?? []; set(c, .idle) }
    public func reportConversationEvent(_ e: Conversation.Event, for c: Conversation) { switch e { case .conversationStartedConnecting: set(c, .joining); case .conversationConnected: set(c, .joined); case .conversationEnded: set(c, .left); case .conversationUpdated(let p): c.members = p.members ?? c.members; set(c, c.state) } }
    public func perform(_ all: [ConversationAction]) async throws { for a in all { if let s = a as? StartConversationAction { let c = the(s.conversationUUID); c.members = Set(s.handles); set(c, .joining) }; delegate?.conversationManager(self, perform: a); if let e = a as? EndConversationAction, e.state == .complete { set(the(e.conversationUUID), .left) }; if let j = a as? JoinConversationAction, j.state == .complete { set(the(j.conversationUUID), .joined) } } }
    public func invalidate() { conversations = [] }
}
