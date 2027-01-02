@_exported import Foundation
@_exported import GameplayKit
@_exported import UIKit

// Game Center. Nobody is signed in on a fresh simulator, and an app is told so: nothing of its scores is kept, and nobody is there to play with.

public let GKErrorDomain = "GKErrorDomain"
public struct GKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { GKErrorDomain }
    @_foreign("GKErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol {
        public typealias _ErrorType = GKError
        case unknown = 1, cancelled, communicationsFailure, userDenied, invalidCredentials, notAuthenticated, authenticationInProgress, invalidPlayer, scoreNotSet, parentalControlsBlocked, playerStatusExceedsMaximumLength, playerStatusInvalid, matchRequestInvalid, underage, gameUnrecognized, notSupported, invalidParameter, unexpectedConnection
        case challengeInvalid = 19, turnBasedMatchDataTooLarge, turnBasedTooManySessions, turnBasedInvalidParticipant, turnBasedInvalidTurn, turnBasedInvalidState, invitationsDisabled, playerPhotoFailure, ubiquityContainerUnavailable, matchNotConnected, gameSessionRequestInvalid, restrictedToAutomatch, apiNotAvailable, notAuthorized, connectionTimeout, apiObsolete, friendListDescriptionMissing = 100, friendListRestricted, friendListDenied, friendRequestNotAvailable
    }
}
/// What every question gets, for who isn't signed in
private func refusal() -> GKError { GKError(.notAuthenticated, userInfo: [NSLocalizedDescriptionKey: "The requested operation could not be completed because local player has not been authenticated."]) }
/// Scores and achievements are asked for all the same, and nobody answers.
private func silence() -> GKError { GKError(.communicationsFailure, userInfo: [NSLocalizedDescriptionKey: "The requested operation could not be completed due to an error communicating with the server."]) }
private func friendless() -> GKError { GKError(.friendListRestricted, userInfo: [NSLocalizedDescriptionKey: "The request to access Game Center friend list has been restricted"]) }
private func refuse(_ f: (((any Error)?) -> Void)?, _ e: GKError = refusal()) { guard let f else { return }; DispatchQueue.main.async { f(e) } }
private func refuse<T>(_ f: ((T?, (any Error)?) -> Void)?, _ e: GKError = refusal()) { guard let f else { return }; DispatchQueue.main.async { f(nil, e) } }

// MARK: Players

extension Notification.Name { public static let GKPlayerAuthenticationDidChangeNotificationName = Self("GKPlayerAuthenticationDidChangeNotificationName"), GKPlayerDidChangeNotificationName = Self("GKPlayerDidChangeNotificationName") }
@_foreign public enum GKFriendsAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
open class GKBasePlayer: NSObject, @unchecked Sendable { open var playerID: String? { nil }; open var displayName: String? { nil }; override init() {} }
open class GKPlayer: GKBasePlayer, @unchecked Sendable {
    @_foreign("GKPhotoSize") public enum PhotoSize: Int, Sendable { case small, normal }
    private let guest: String?
    init(guest: String?) { self.guest = guest; super.init() }
    open class func anonymousGuestPlayer(withIdentifier i: String) -> GKPlayer { GKPlayer(guest: i) }
    open var gamePlayerID: String { guest ?? "" }
    open var teamPlayerID: String { guest ?? "" }
    open var alias: String { "" }
    open override var displayName: String { "" }
    open var guestIdentifier: String? { guest }
    open var isInvitable: Bool { false }
    open func scopedIDsArePersistent() -> Bool { false }
    open func loadPhoto(for s: PhotoSize, withCompletionHandler f: ((UIImage?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func loadPhoto(for s: PhotoSize) async throws -> UIImage { throw refusal() }
}
open class GKLocalPlayer: GKPlayer, @unchecked Sendable {
    private static let one = GKLocalPlayer(guest: nil)
    open class var local: GKLocalPlayer { one }
    // Who nobody is has a name and numbers too.
    open override var alias: String { "Unknown" }
    open override var gamePlayerID: String { "924F935E6F0A4D590E9E6BF29374E16CC810B3641854639F0E4D61E8D1A221BF" }
    open override var teamPlayerID: String { "60FD99BD22F4A34ABBC97B5D5B75242FC3B3EF085D578A420DAAB4D0A79F945B" }
    /// Somebody who would sign in is asked to by the system, and what it says is that nobody did.
    open var authenticateHandler: ((UIViewController?, (any Error)?) -> Void)? { didSet { guard let f = authenticateHandler else { return }; _noted("GameKit: nobody is signed in to Game Center here"); refuse(Optional({ (e: (any Error)?) in f(nil, e) })) } }
    open var isAuthenticated: Bool { false }
    open var isUnderage: Bool { false }
    open var isMultiplayerGamingRestricted: Bool { true }
    open var isPersonalizedCommunicationRestricted: Bool { true }
    open var isPresentingFriendRequestViewController: Bool { false }
    private var ears: [any GKLocalPlayerListener] = []
    open func register(_ l: any GKLocalPlayerListener) { if !ears.contains(where: { $0 === l }) { ears.append(l) } }
    open func unregisterListener(_ l: any GKLocalPlayerListener) { ears.removeAll { $0 === l } }
    open func unregisterAllListeners() { ears = [] }
    open func loadFriends(_ f: @escaping ([GKPlayer]?, (any Error)?) -> Void) { refuse(f, friendless()) }
    open func loadFriends() async throws -> [GKPlayer] { throw friendless() }
    open func loadRecentPlayers() async throws -> [GKPlayer] { throw refusal() }
    open func loadChallengableFriends() async throws -> [GKPlayer] { throw refusal() }
    open func loadFriendsAuthorizationStatus(_ f: @escaping (GKFriendsAuthorizationStatus, (any Error)?) -> Void) { DispatchQueue.main.async { f(.notDetermined, friendless()) } }
    open func loadFriendsAuthorizationStatus() async throws -> GKFriendsAuthorizationStatus { throw friendless() }
    open func setDefaultLeaderboardIdentifier(_ i: String, completionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f) }
    open func loadDefaultLeaderboardIdentifier(completionHandler f: ((String?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func fetchItems(forIdentityVerificationSignature f: ((URL?, Data?, Data?, UInt64, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(nil, nil, nil, 0, refusal()) } }
    open func fetchItemsForIdentityVerificationSignature() async throws -> (URL, Data, Data, UInt64) { throw refusal() }
    @MainActor open func presentFriendRequestCreator(from c: UIViewController) throws { throw refusal() }
    open func fetchSavedGames() async throws -> [GKSavedGame] { throw refusal() }
    open func fetchSavedGames(completionHandler f: (([GKSavedGame]?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func saveGameData(_ d: Data, withName n: String, completionHandler f: ((GKSavedGame?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func saveGameData(_ d: Data, withName n: String) async throws -> GKSavedGame { throw refusal() }
    open func deleteSavedGames(withName n: String, completionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f) }
    open func deleteSavedGames(withName n: String) async throws { throw refusal() }
}
open class GKSavedGame: NSObject, @unchecked Sendable { open var name: String? { nil }; open var deviceName: String? { nil }; open var modificationDate: Date? { nil }; open func loadData() async throws -> Data { throw refusal() }; override init() {} }
public protocol GKChallengeListener: NSObjectProtocol {}
public protocol GKInviteEventListener: NSObjectProtocol { func player(_ p: GKPlayer, didAccept i: GKInvite); func player(_ p: GKPlayer, didRequestMatchWithRecipients r: [GKPlayer]) }
public protocol GKTurnBasedEventListener: NSObjectProtocol {
    func player(_ p: GKPlayer, didRequestMatchWithOtherPlayers o: [GKPlayer])
    func player(_ p: GKPlayer, receivedTurnEventFor m: GKTurnBasedMatch, didBecomeActive a: Bool)
    func player(_ p: GKPlayer, matchEnded m: GKTurnBasedMatch)
    func player(_ p: GKPlayer, wantsToQuitMatch m: GKTurnBasedMatch)
}
public protocol GKSavedGameListener: NSObjectProtocol { func player(_ p: GKPlayer, didModifySavedGame g: GKSavedGame); func player(_ p: GKPlayer, hasConflictingSavedGames g: [GKSavedGame]) }
public protocol GKGameActivityListener: NSObjectProtocol {}
extension GKInviteEventListener { public func player(_ p: GKPlayer, didAccept i: GKInvite) {}; public func player(_ p: GKPlayer, didRequestMatchWithRecipients r: [GKPlayer]) {} }
extension GKTurnBasedEventListener { public func player(_ p: GKPlayer, didRequestMatchWithOtherPlayers o: [GKPlayer]) {}; public func player(_ p: GKPlayer, receivedTurnEventFor m: GKTurnBasedMatch, didBecomeActive a: Bool) {}; public func player(_ p: GKPlayer, matchEnded m: GKTurnBasedMatch) {}; public func player(_ p: GKPlayer, wantsToQuitMatch m: GKTurnBasedMatch) {} }
extension GKSavedGameListener { public func player(_ p: GKPlayer, didModifySavedGame g: GKSavedGame) {}; public func player(_ p: GKPlayer, hasConflictingSavedGames g: [GKSavedGame]) {} }
public protocol GKLocalPlayerListener: GKChallengeListener, GKInviteEventListener, GKTurnBasedEventListener, GKSavedGameListener, GKGameActivityListener {}

// MARK: Scores and deeds

/// A score is taken without a word, to be sent once there is somebody and a server.
private func sent(_ f: (((any Error)?) -> Void)?) { _noted("GameKit: nobody is signed in to Game Center here, so a score is kept nowhere"); if let f { DispatchQueue.main.async { f(nil) } } }
open class GKLeaderboard: NSObject, @unchecked Sendable {
    @_foreign("GKLeaderboardTimeScope") public enum TimeScope: Int, Sendable { case today, week, allTime }
    @_foreign("GKLeaderboardPlayerScope") public enum PlayerScope: Int, Sendable { case global, friendsOnly }
    @_foreign("GKLeaderboardType") public enum LeaderboardType: Int, Sendable { case classic, recurring }
    open class Entry: NSObject, @unchecked Sendable { open var player: GKPlayer { GKPlayer(guest: nil) }; open var rank: Int { 0 }; open var score: Int { 0 }; open var formattedScore: String { "" }; open var context: Int { 0 }; open var date: Date { Date(timeIntervalSinceReferenceDate: 0) }; override init() {} }
    override init() {}
    open var title: String? { nil }
    open var groupIdentifier: String? { nil }
    open var baseLeaderboardID: String { "" }
    open var type: LeaderboardType { .classic }
    open var startDate: Date? { nil }
    open var nextStartDate: Date? { nil }
    open var duration: TimeInterval { 0 }
    open var leaderboardDescription: String { "" }
    open var isHidden: Bool { false }
    open class func loadLeaderboards(IDs i: [String]?, completionHandler f: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { refuse(f, silence()) }
    open class func loadLeaderboards(IDs i: [String]?) async throws -> [GKLeaderboard] { throw silence() }
    open class func submitScore(_ s: Int, context c: Int, player p: GKPlayer, leaderboardIDs i: [String], completionHandler f: @escaping ((any Error)?) -> Void) { sent(f) }
    open class func submitScore(_ s: Int, context c: Int, player p: GKPlayer, leaderboardIDs i: [String]) async throws { sent(nil) }
    open func submitScore(_ s: Int, context c: Int, player p: GKPlayer, completionHandler f: @escaping ((any Error)?) -> Void) { sent(f) }
    open func submitScore(_ s: Int, context c: Int, player p: GKPlayer) async throws { sent(nil) }
    open func loadEntries(for p: PlayerScope, timeScope t: TimeScope, range r: NSRange, completionHandler f: @escaping (Entry?, [Entry]?, Int, (any Error)?) -> Void) { DispatchQueue.main.async { f(nil, nil, 0, silence()) } }
    open func loadEntries(for p: PlayerScope, timeScope t: TimeScope, range r: NSRange) async throws -> (Entry?, [Entry], Int) { throw silence() }
    open func loadEntries(for p: [GKPlayer], timeScope t: TimeScope, completionHandler f: @escaping (Entry?, [Entry]?, (any Error)?) -> Void) { DispatchQueue.main.async { f(nil, nil, silence()) } }
    open func loadEntries(for p: [GKPlayer], timeScope t: TimeScope) async throws -> (Entry?, [Entry]) { throw silence() }
    open func loadPreviousOccurrence() async throws -> GKLeaderboard? { throw silence() }
    open func loadImage() async throws -> UIImage { throw silence() }
}
open class GKLeaderboardSet: NSObject, @unchecked Sendable { open var title: String { "" }; open var groupIdentifier: String? { nil }; open var identifier: String?; public override init() {}; open class func loadLeaderboardSets() async throws -> [GKLeaderboardSet] { throw silence() }; open func loadLeaderboards(handler f: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { refuse(f, silence()) } }
open class GKScore: NSObject, @unchecked Sendable {
    open var leaderboardIdentifier: String, value: Int64 = 0, context: UInt64 = 0, shouldSetDefaultLeaderboard = false
    public let date = Date(), player: GKPlayer
    public init(leaderboardIdentifier i: String, player p: GKPlayer) { (leaderboardIdentifier, player) = (i, p) }
    public convenience init(leaderboardIdentifier i: String) { self.init(leaderboardIdentifier: i, player: GKLocalPlayer.local) }
    open var rank: Int { 0 }
    open var formattedValue: String? { nil }
    open class func report(_ s: [GKScore], withCompletionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f) }
    open class func report(_ s: [GKScore]) async throws { throw refusal() }
}
open class GKAchievement: NSObject, NSSecureCoding, @unchecked Sendable {
    open class var supportsSecureCoding: Bool { true }
    open var identifier: String, percentComplete = 0.0, showsCompletionBanner = true
    public let player: GKPlayer, lastReportedDate = Date()
    public init(identifier i: String, player p: GKPlayer) { (identifier, player) = (i, p) }
    public convenience init(identifier i: String) { self.init(identifier: i, player: GKLocalPlayer.local) }
    public convenience override init() { self.init(identifier: "") }
    public required init?(coder c: NSCoder) { (identifier, player) = (c.decodeObject(of: NSString.self, forKey: "identifier") as String? ?? "", GKLocalPlayer.local); super.init(); percentComplete = c.decodeDouble(forKey: "percentComplete") }
    open func encode(with c: NSCoder) { c.encode(identifier as NSString, forKey: "identifier"); c.encode(percentComplete, forKey: "percentComplete") }
    open var isCompleted: Bool { percentComplete >= 100 }
    open class func loadAchievements(completionHandler f: (([GKAchievement]?, (any Error)?) -> Void)? = nil) { refuse(f, silence()) }
    open class func loadAchievements() async throws -> [GKAchievement] { throw silence() }
    open class func resetAchievements(completionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f, silence()) }
    open class func resetAchievements() async throws { throw silence() }
    open class func report(_ a: [GKAchievement], withCompletionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f, silence()) }
    open class func report(_ a: [GKAchievement]) async throws { throw silence() }
}
open class GKAchievementDescription: NSObject, @unchecked Sendable {
    open var identifier: String { "" }; open var groupIdentifier: String? { nil }; open var title: String { "" }; open var achievedDescription: String { "" }; open var unachievedDescription: String { "" }; open var maximumPoints: Int { 0 }; open var isHidden: Bool { false }; open var isReplayable: Bool { false }
    override init() {}
    open class func loadAchievementDescriptions(completionHandler f: (([GKAchievementDescription]?, (any Error)?) -> Void)? = nil) { refuse(f, silence()) }
    open class func loadAchievementDescriptions() async throws -> [GKAchievementDescription] { throw silence() }
}

// MARK: Playing with others

@_foreign public enum GKMatchType: UInt, Sendable { case peerToPeer, hosted, turnBased }
@_foreign public enum GKInviteRecipientResponse: Int, Sendable { case accepted, declined, failed, incompatible, unableToConnect, noAnswer }
@_foreign public enum GKPlayerConnectionState: Int, Sendable { case unknown, connected, disconnected }
open class GKMatchRequest: NSObject, @unchecked Sendable {
    open var minPlayers = 2, maxPlayers = 2, playerGroup = 1, playerAttributes: UInt32 = 0xFFFF_FFFF, recipients: [GKPlayer]?, inviteMessage: String?, defaultNumberOfPlayers = 0, restrictToAutomatch = false, queueName: String?, properties: [String: Any]?, recipientResponseHandler: ((GKPlayer, GKInviteRecipientResponse) -> Void)?
    public override init() {}
    open class func maxPlayersAllowedForMatch(of t: GKMatchType) -> Int { 16 }
}
open class GKInvite: NSObject, @unchecked Sendable { open var sender: GKPlayer { GKPlayer(guest: nil) }; open var isHosted: Bool { false }; open var playerGroup: Int { 0 }; open var playerAttributes: UInt32 { 0 }; override init() {} }
@objc public protocol GKMatchDelegate: NSObjectProtocol {
    @objc optional func match(_ m: GKMatch, didReceive d: Data, fromRemotePlayer p: GKPlayer)
    @objc optional func match(_ m: GKMatch, didReceive d: Data, forRecipient r: GKPlayer, fromRemotePlayer p: GKPlayer)
    @objc optional func match(_ m: GKMatch, player p: GKPlayer, didChange s: GKPlayerConnectionState)
    @objc optional func match(_ m: GKMatch, didFailWithError e: (any Error)?)
    @objc optional func match(_ m: GKMatch, shouldReinviteDisconnectedPlayer p: GKPlayer) -> Bool
}
/// One without anybody in it: what an app sends is sent to nobody.
open class GKMatch: NSObject, @unchecked Sendable {
    @_foreign("GKMatchSendDataMode") public enum SendDataMode: Int, Sendable { case reliable, unreliable }
    public override init() {}
    open weak var delegate: (any GKMatchDelegate)?
    open var players: [GKPlayer] { [] }
    open var expectedPlayerCount: Int { 0 }
    open func send(_ d: Data, to p: [GKPlayer], dataMode m: SendDataMode) throws { if p.isEmpty { throw GKError(.invalidParameter) }; throw GKError(.matchNotConnected) }
    open func sendData(toAllPlayers d: Data, with m: SendDataMode) throws { throw GKError(.matchNotConnected) }
    open func disconnect() {}
    open func chooseBestHostingPlayer(completionHandler f: @escaping (GKPlayer?) -> Void) { DispatchQueue.main.async { f(nil) } }
    open func rematch(completionHandler f: ((GKMatch?, (any Error)?) -> Void)? = nil) { refuse(f) }
}
open class GKMatchmaker: NSObject, @unchecked Sendable {
    private static let one = GKMatchmaker()
    override init() {}
    open class func shared() -> GKMatchmaker { one }
    open func match(for i: GKInvite, completionHandler f: ((GKMatch?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func findMatch(for r: GKMatchRequest, withCompletionHandler f: ((GKMatch?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open func findMatch(for r: GKMatchRequest) async throws -> GKMatch { throw refusal() }
    open func addPlayers(to m: GKMatch, matchRequest r: GKMatchRequest, completionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f) }
    open func cancel() {}
    open func cancelPendingInvite(to p: GKPlayer) {}
    open func finishMatchmaking(for m: GKMatch) {}
    open func queryActivity(completionHandler f: ((Int, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(0, refusal()) } }
    open func queryActivity() async throws -> Int { throw refusal() }
    open func startBrowsingForNearbyPlayers(handler f: ((GKPlayer, Bool) -> Void)? = nil) {}
    open func stopBrowsingForNearbyPlayers() {}
}
open class GKTurnBasedParticipant: NSObject, @unchecked Sendable {
    @_foreign("GKTurnBasedParticipantStatus") public enum Status: Int, Sendable { case unknown, invited, declined, matching, active, done }
    open var player: GKPlayer? { nil }; open var lastTurnDate: Date? { nil }; open var timeoutDate: Date? { nil }; open var status: Status { .unknown }; open var matchOutcome = GKTurnBasedMatch.Outcome.none
    override init() {}
}
open class GKTurnBasedMatch: NSObject, @unchecked Sendable {
    @_foreign("GKTurnBasedMatchStatus") public enum Status: Int, Sendable { case unknown, open, ended, matching }
    @_foreign("GKTurnBasedMatchOutcome") public enum Outcome: Int, Sendable { case none, quit, won, lost, tied, timeExpired, first, second, third, fourth }
    override init() {}
    open var matchID: String { "" }; open var creationDate: Date { Date(timeIntervalSinceReferenceDate: 0) }; open var participants: [GKTurnBasedParticipant] { [] }; open var status: Status { .unknown }; open var currentParticipant: GKTurnBasedParticipant? { nil }; open var matchData: Data? { nil }; open var message: String?; open var matchDataMaximumSize: Int { 65536 }
    open class func loadMatches() async throws -> [GKTurnBasedMatch] { throw refusal() }
    open class func loadMatches(completionHandler f: (([GKTurnBasedMatch]?, (any Error)?) -> Void)? = nil) { refuse(f) }
    open class func load(withID i: String) async throws -> GKTurnBasedMatch { throw refusal() }
    open class func find(for r: GKMatchRequest) async throws -> GKTurnBasedMatch { throw refusal() }
    open class func find(for r: GKMatchRequest, withCompletionHandler f: @escaping (GKTurnBasedMatch?, (any Error)?) -> Void) { refuse(f) }
    open func loadMatchData() async throws -> Data { throw refusal() }
    open func remove() async throws { throw refusal() }
    open func endTurn(withNextParticipants n: [GKTurnBasedParticipant], turnTimeout t: TimeInterval, match d: Data) async throws { throw refusal() }
    open func endTurn(withNextParticipants n: [GKTurnBasedParticipant], turnTimeout t: TimeInterval, match d: Data, completionHandler f: (((any Error)?) -> Void)? = nil) { refuse(f) }
    open func participantQuitInTurn(with o: Outcome, nextParticipants n: [GKTurnBasedParticipant], turnTimeout t: TimeInterval, match d: Data) async throws { throw refusal() }
    open func participantQuitOutOfTurn(with o: Outcome) async throws { throw refusal() }
    open func endMatchInTurn(withMatch d: Data) async throws { throw refusal() }
    open func saveCurrentTurn(withMatch d: Data) async throws { throw refusal() }
}
public let GKTurnTimeoutDefault: TimeInterval = 604_800, GKTurnTimeoutNone: TimeInterval = 0

// MARK: What is shown

/// The sign in the corner. It says that it is seen once it is wanted, and has no place as long as nobody is signed in.
@MainActor open class GKAccessPoint: NSObject {
    @_foreign("GKAccessPointLocation") public enum Location: Int, Sendable { case topLeading, topTrailing, bottomLeading, bottomTrailing }
    private static let one = GKAccessPoint()
    override init() {}
    open class var shared: GKAccessPoint { one }
    open var isActive = false, showHighlights = false, location = Location.topLeading
    open weak var parentWindow: UIWindow?
    open var isVisible: Bool { isActive }
    open var isPresentingGameCenter: Bool { false }
    open var isFocused: Bool { get { false } set {} }
    open var frameInScreenCoordinates: CGRect { .zero }
    open func trigger(handler f: @escaping () -> Void) { _noted("GameKit: nobody is signed in to Game Center here") }
    open func trigger(state s: GKGameCenterViewControllerState, handler f: @escaping () -> Void) { _noted("GameKit: nobody is signed in to Game Center here") }
}
@_foreign public enum GKGameCenterViewControllerState: Int, Sendable { case `default` = -1, leaderboards, achievements, challenges, localPlayerProfile, dashboard, localPlayerFriendsList }
@MainActor @objc public protocol GKGameCenterControllerDelegate: NSObjectProtocol { func gameCenterViewControllerDidFinish(_ c: GKGameCenterViewController) }
@MainActor open class GKGameCenterViewController: UINavigationController {
    open weak var gameCenterDelegate: (any GKGameCenterControllerDelegate)?
    open var viewState = GKGameCenterViewControllerState.default, leaderboardIdentifier: String?, leaderboardTimeScope = GKLeaderboard.TimeScope.allTime
    private func begin() { super.setViewControllers([UIViewController()], animated: false) }
    public init() { super.init(nibName: nil, bundle: nil); begin() }
    public override init(nibName n: String?, bundle b: Bundle?) { super.init(nibName: n, bundle: b); begin() }
    public convenience init(state s: GKGameCenterViewControllerState) { self.init(); viewState = s }
    public convenience init(achievementID i: String) { self.init(state: .achievements) }
    public convenience init(leaderboardSetID i: String) { self.init(state: .leaderboards) }
    public convenience init(leaderboardID i: String, playerScope p: GKLeaderboard.PlayerScope, timeScope t: GKLeaderboard.TimeScope) { self.init(state: .leaderboards); (leaderboardIdentifier, leaderboardTimeScope) = (i, t) }
    public convenience init(leaderboard l: GKLeaderboard, playerScope p: GKLeaderboard.PlayerScope) { self.init(state: .leaderboards) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the pages of Game Center") }
}
@MainActor @objc public protocol GKMatchmakerViewControllerDelegate: NSObjectProtocol {
    func matchmakerViewControllerWasCancelled(_ c: GKMatchmakerViewController)
    func matchmakerViewController(_ c: GKMatchmakerViewController, didFailWithError e: any Error)
    @objc optional func matchmakerViewController(_ c: GKMatchmakerViewController, didFind m: GKMatch)
    @objc optional func matchmakerViewController(_ c: GKMatchmakerViewController, didFindHostedPlayers p: [GKPlayer])
}
@MainActor open class GKMatchmakerViewController: UINavigationController {
    open weak var matchmakerDelegate: (any GKMatchmakerViewControllerDelegate)?
    open var isHosted = false, canStartWithMinimumPlayers = false
    public let matchRequest: GKMatchRequest
    public init?(matchRequest r: GKMatchRequest) { matchRequest = r; super.init(nibName: nil, bundle: nil); super.setViewControllers([UIViewController()], animated: false) }
    public init?(invite i: GKInvite) { nil }
    public required init?(coder c: NSCoder) { nil }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the pages of Game Center") }
}
@MainActor @objc public protocol GKTurnBasedMatchmakerViewControllerDelegate: NSObjectProtocol {
    func turnBasedMatchmakerViewControllerWasCancelled(_ c: GKTurnBasedMatchmakerViewController)
    func turnBasedMatchmakerViewController(_ c: GKTurnBasedMatchmakerViewController, didFailWithError e: any Error)
}
@MainActor open class GKTurnBasedMatchmakerViewController: UINavigationController {
    open weak var turnBasedMatchmakerDelegate: (any GKTurnBasedMatchmakerViewControllerDelegate)?
    open var showExistingMatches = true
    public init(matchRequest r: GKMatchRequest) { super.init(nibName: nil, bundle: nil); super.setViewControllers([UIViewController()], animated: false) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the pages of Game Center") }
}
@MainActor open class GKNotificationBanner: NSObject {
    open class func show(withTitle t: String?, message m: String?, duration d: TimeInterval = 5, completionHandler f: (() -> Void)? = nil) { _noted("GameKit: a banner of Game Center isn't shown"); DispatchQueue.main.asyncAfter(deadline: .now() + d) { f?() } }
}
