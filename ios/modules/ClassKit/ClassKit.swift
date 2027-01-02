@_exported import CoreGraphics
@_exported import Foundation

// What a teacher hands out and how far a pupil came. There is no class: what an app says is kept while it runs, and nobody hands out anything.

public let CLSErrorCodeDomain = "CLSErrorCodeDomain"
@_foreign public enum CLSContextType: Int, Sendable { case none, app, chapter, section, level, page, task, challenge, quiz, exercise, lesson, book, game, document, audio, video, course, custom }
@_foreign public enum CLSBinaryValueType: Int, Sendable { case trueFalse, passFail, yesNo, correctIncorrect }
public struct CLSContextTopic: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let math = Self(rawValue: "math"), science = Self(rawValue: "science"), literacyAndWriting = Self(rawValue: "literacyAndWriting"), worldLanguage = Self(rawValue: "worldLanguage"), socialScience = Self(rawValue: "socialScience"), computerScienceAndEngineering = Self(rawValue: "computerScienceAndEngineering"), artsAndMusic = Self(rawValue: "artsAndMusic"), healthAndFitness = Self(rawValue: "healthAndFitness") }
open class CLSObject: NSObject, @unchecked Sendable { public let dateCreated = Date(); open private(set) var dateLastModified = Date(); override init() {} }
open class CLSActivityItem: CLSObject, @unchecked Sendable { public let identifier: String; open var title: String; init(_ i: String, _ t: String) { (identifier, title) = (i, t); super.init() } }
open class CLSBinaryItem: CLSActivityItem, @unchecked Sendable { open var value = false; public let valueType: CLSBinaryValueType; public init(identifier i: String, title t: String, type: CLSBinaryValueType) { valueType = type; super.init(i, t) } }
open class CLSScoreItem: CLSActivityItem, @unchecked Sendable { open var score: Double, maxScore: Double; open var normalizedScore: Double { score / maxScore }; public init(identifier i: String, title t: String, score s: Double, maxScore m: Double) { (score, maxScore) = (s, m); super.init(i, t) } }
open class CLSQuantityItem: CLSActivityItem, @unchecked Sendable { open var quantity = 0.0; public init(identifier i: String, title t: String) { super.init(i, t) } }
open class CLSActivity: CLSObject, @unchecked Sendable {
    open var progress = 0.0, primaryActivityItem: CLSActivityItem?
    open private(set) var additionalActivityItems: [CLSActivityItem] = [], isStarted = false
    private var from: Date?, before: TimeInterval = 0
    open var duration: TimeInterval { before + (from.map { -$0.timeIntervalSinceNow } ?? 0) }
    open func addProgressRange(fromStart a: Double, toEnd b: Double) { progress = max(progress, b) }
    open func addAdditionalActivityItem(_ i: CLSActivityItem) { additionalActivityItems.append(i) }
    open func start() { if from == nil { from = Date() }; isStarted = true }
    open func stop() { before = duration; from = nil; isStarted = false }
}
open class CLSContext: CLSObject, @unchecked Sendable {
    public let identifier: String, type: CLSContextType
    open var title: String, universalLinkURL: URL?, displayOrder = 0, topic: CLSContextTopic?, summary: String?, thumbnail: CGImage?, isAssignable = true, suggestedAge = NSRange(location: 0, length: 0), suggestedCompletionTime = NSRange(location: 0, length: 0), customTypeName: String?
    open private(set) weak var parent: CLSContext?
    open private(set) var currentActivity: CLSActivity?, children: [CLSContext] = []
    open var identifierPath: [String] { (parent?.identifierPath ?? []) + [identifier] }
    open var isActive = false
    public init(type t: CLSContextType, identifier i: String, title s: String) { (type, identifier, title) = (t, i, s); super.init() }
    open func becomeActive() { isActive = true }
    open func resignActive() { isActive = false }
    open func addChildContext(_ c: CLSContext) { c.parent = self; children.append(c) }
    open func removeFromParent() { parent?.children.removeAll { $0 === self }; parent = nil }
    open func createNewActivity() -> CLSActivity { let a = CLSActivity(); currentActivity = a; return a }
    open func descendant(matchingIdentifierPath p: [String], completion f: @escaping (CLSContext?, (any Error)?) -> Void) { var c: CLSContext? = self; for i in p { let from = c; c = from?.children.first { $0.identifier == i } ?? from.flatMap { o in CLSDataStore.shared.make(i, o, p) } }; f(c, nil) }
    open func descendant(matchingIdentifierPath p: [String]) async throws -> CLSContext { try await withCheckedThrowingContinuation { k in descendant(matchingIdentifierPath: p) { c, _ in if let c { k.resume(returning: c) } else { k.resume(throwing: NSError(domain: CLSErrorCodeDomain, code: 1)) } } } }
}
public protocol CLSDataStoreDelegate: NSObjectProtocol { func createContext(forIdentifier: String, parentContext: CLSContext, parentIdentifierPath: [String]) -> CLSContext? }
open class CLSDataStore: NSObject, @unchecked Sendable {
    public static let shared = CLSDataStore()
    private override init() {}
    open weak var delegate: (any CLSDataStoreDelegate)?
    public let mainAppContext = CLSContext(type: .app, identifier: Bundle.main.bundleIdentifier ?? "", title: "")
    open var activeContext: CLSContext? { nil }
    open var runningActivity: CLSActivity? { nil }
    func make(_ i: String, _ p: CLSContext, _ path: [String]) -> CLSContext? { guard let c = delegate?.createContext(forIdentifier: i, parentContext: p, parentIdentifierPath: p.identifierPath) else { return nil }; p.addChildContext(c); return c }
    open func save(completion f: (((any Error)?) -> Void)? = nil) { f?(nil) }
    open func save() async throws {}
    open func contexts(matching p: NSPredicate, completion f: @escaping ([CLSContext], (any Error)?) -> Void) { f([], nil) }
    open func contexts(matchingIdentifierPath p: [String], completion f: @escaping ([CLSContext], (any Error)?) -> Void) { f([], nil) }
    open func remove(_ c: CLSContext) { c.removeFromParent() }
    open func completeAllAssignedActivities(matching p: [String]) {}
}
