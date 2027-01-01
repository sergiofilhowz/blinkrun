import CoreLocation
import Foundation

// What an app tells Siri and Shortcuts of itself. Nobody asks Siri anything here, so what is donated is taken and never heard of again, no
// shortcut has been added to her, and she isn't allowed anything. An app's own handler can still be called, as its tests do.

public let INIntentErrorDomain = "IntentsErrorDomain"
public struct INIntentError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("INIntentErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol {
        public typealias _ErrorType = INIntentError
        case interactionOperationNotSupported = 1900, donatingInteraction, deletingAllInteractions, deletingInteractionWithIdentifiers, deletingInteractionWithGroupIdentifier, intentSupportedByMultipleExtension, restrictedIntentsNotSupportedByExtension, noHandlerProvidedForIntent, invalidIntentName, noAppAvailable, requestTimedOut
        case missingInformation = 3002, invalidUserVocabularyFileLocation = 4000, extensionLaunchingTimeout = 5000, extensionBringUpFailed, imageGeneric = 6000, imageNoServiceAvailable, imageStorageFailed, imageLoadingFailed, imageRetrievalFailed, imageProxyLoop, imageProxyInvalid, imageProxyTimeout, imageServiceFailure, imageScalingFailed, permissionDenied = 6011, voiceShortcutCreationFailed = 7000, voiceShortcutGetFailed, voiceShortcutDeleteFailed, encodingGeneric = 8000, encodingFailed, decodingGeneric = 9000, unableToCreateAppIntentRepresentation = 10000, noAppIntent
    }
    public static var errorDomain: String { INIntentErrorDomain }
}
@_foreign("INSiriAuthorizationStatus") public enum INSiriAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
open class INPreferences: NSObject {
    open class func siriAuthorizationStatus() -> INSiriAuthorizationStatus { .denied }
    open class func requestSiriAuthorization(_ f: @escaping @Sendable (INSiriAuthorizationStatus) -> Void) {
        precondition(Bundle.main.object(forInfoDictionaryKey: "NSSiriUsageDescription") != nil, "This app has crashed because it attempted to access privacy-sensitive data without a usage description.  The app's Info.plist must contain an NSSiriUsageDescription key with a string value explaining to the user how the app uses this data.")
        _noted("there's no Siri here: an app that asks for it is told that it isn't allowed")
        DispatchQueue.global().async { f(.denied) }
    }
    open class func siriLanguageCode() -> String { Locale.preferredLanguages.first ?? "en-US" }
}
@_foreign("INShortcutAvailabilityOptions") public struct INShortcutAvailabilityOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let sleepMindfulness = Self(rawValue: 1), sleepJournaling = Self(rawValue: 2), sleepMusic = Self(rawValue: 4), sleepPodcasts = Self(rawValue: 8), sleepReading = Self(rawValue: 16), sleepWrapUpYourDay = Self(rawValue: 32), sleepYogaAndStretching = Self(rawValue: 64) }

open class INIntent: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public override init() { super.init() }
    public required init?(coder c: NSCoder) { super.init(); (suggestedInvocationPhrase, identifier) = (c.decodeObject(of: NSString.self, forKey: "suggestedInvocationPhrase") as String?, c.decodeObject(of: NSString.self, forKey: "identifier") as String?) }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(suggestedInvocationPhrase as NSString?, forKey: "suggestedInvocationPhrase"); c.encode(identifier as NSString?, forKey: "identifier") }
    open func copy(with: NSZone? = nil) -> Any { self }
    open private(set) var identifier: String?
    open var intentDescription: String? { nil }
    open var suggestedInvocationPhrase: String?, shortcutAvailability: INShortcutAvailabilityOptions = [], donationMetadata: INIntentDonationMetadata?
    private var images: [String: INImage] = [:]
    open func setImage(_ i: INImage?, forParameterNamed n: String) { images[n] = i }
    open func image(forParameterNamed n: String) -> INImage? { images[n] }
    open func keyImage() -> INImage? { images.values.first }
}
open class INIntentDonationMetadata: NSObject {}
open class INIntentResponse: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open var userActivity: NSUserActivity?
    public override init() { super.init() }
    public required init?(coder c: NSCoder) { super.init() }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) {}
    open func copy(with: NSZone? = nil) -> Any { self }
}
public protocol INIntentHandlerProviding: NSObjectProtocol { func handler(for intent: INIntent) -> Any? }
/// The chief of an extension that answers Siri. The system starts none here; a test may make one.
open class INExtension: NSObject, INIntentHandlerProviding { public override init() { super.init() }; open func handler(for intent: INIntent) -> Any? { self } }

open class INImage: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    private let name: String?, data: Data?, url: URL?, size: CGSize?
    private init(name: String? = nil, data: Data? = nil, url: URL? = nil, size: CGSize? = nil) { (self.name, self.data, self.url, self.size) = (name, data, url, size) }
    public convenience init(named n: String) { self.init(name: n) }
    public class func systemImageNamed(_ n: String) -> INImage { INImage(name: n) }
    public convenience init(imageData: Data) { self.init(data: imageData) }
    public convenience init?(url: URL) { self.init(name: nil, data: nil, url: url) }
    public convenience init?(url: URL, width: Double, height: Double) { self.init(name: nil, data: nil, url: url, size: CGSize(width: width, height: height)) }
    public required init?(coder c: NSCoder) { (name, data, url, size) = (c.decodeObject(of: NSString.self, forKey: "name") as String?, c.decodeObject(of: NSData.self, forKey: "data") as Data?, c.decodeObject(of: NSURL.self, forKey: "url") as URL?, nil) }
    public class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(name as NSString?, forKey: "name"); c.encode(data as NSData?, forKey: "data"); c.encode(url as NSURL?, forKey: "url") }
    open func copy(with: NSZone? = nil) -> Any { self }
}

@_foreign("INPersonHandleType") public enum INPersonHandleType: Int, Sendable { case unknown, emailAddress, phoneNumber }
public struct INPersonHandleLabel: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ r: String) { rawValue = r }; public static let home = Self("_$!<Home>!$_"), work = Self("_$!<Work>!$_"), iPhone = Self("iPhone"), mobile = Self("_$!<Mobile>!$_"), main = Self("_$!<Main>!$_"), homeFax = Self("_$!<HomeFAX>!$_"), workFax = Self("_$!<WorkFAX>!$_"), pager = Self("_$!<Pager>!$_"), other = Self("_$!<Other>!$_"), school = Self("_$!<School>!$_") }
open class INPersonHandle: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public typealias HandleType = INPersonHandleType
    public let value: String?, type: INPersonHandleType, label: INPersonHandleLabel?
    public init(value: String?, type: INPersonHandleType, label: INPersonHandleLabel? = nil) { (self.value, self.type, self.label) = (value, type, label) }
    public required init?(coder c: NSCoder) { (value, type, label) = (c.decodeObject(of: NSString.self, forKey: "value") as String?, INPersonHandleType(rawValue: c.decodeInteger(forKey: "type")) ?? .unknown, (c.decodeObject(of: NSString.self, forKey: "label") as String?).map { INPersonHandleLabel($0) }) }
    public class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(value as NSString?, forKey: "value"); c.encode(type.rawValue, forKey: "type"); c.encode(label?.rawValue as NSString?, forKey: "label") }
    open func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? INPersonHandle).map { $0.value == value && $0.type == type && $0.label == label } ?? false }
    open override var hash: Int { value.hashValue }
}
@_foreign("INPersonSuggestionType") public enum INPersonSuggestionType: Int, Sendable { case none, socialProfile, instantMessageAddress }
public struct INPersonRelationship: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ r: String) { rawValue = r } }
@_foreign("INPersonContactType") public enum INPersonContactType: Int, Sendable { case unknown, person, organization, service, conversation }
open class INPerson: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let personHandle: INPersonHandle?, nameComponents: PersonNameComponents?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool, suggestionType: INPersonSuggestionType, isContactSuggestion = false
    private let said: String?
    open var displayName: String { said ?? nameComponents.map { $0.formatted() } ?? personHandle?.value ?? "" }
    open var aliases: [INPersonHandle]?, relationship: INPersonRelationship?
    public init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool = false, suggestionType: INPersonSuggestionType = .none) { (self.personHandle, self.nameComponents, said, self.image, self.contactIdentifier, self.customIdentifier, self.isMe, self.suggestionType) = (personHandle, nameComponents, displayName, image, contactIdentifier, customIdentifier, isMe, suggestionType) }
    public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, aliases: [INPersonHandle]?, suggestionType: INPersonSuggestionType) { self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier, isMe: false, suggestionType: suggestionType); self.aliases = aliases }
    public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isContactSuggestion: Bool, suggestionType: INPersonSuggestionType, contactType: INPersonContactType) { self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier, isMe: false, suggestionType: suggestionType) }
    public required init?(coder c: NSCoder) { (personHandle, nameComponents, said, image, contactIdentifier, customIdentifier, isMe, suggestionType) = (c.decodeObject(of: INPersonHandle.self, forKey: "handle"), nil, c.decodeObject(of: NSString.self, forKey: "name") as String?, c.decodeObject(of: INImage.self, forKey: "image"), c.decodeObject(of: NSString.self, forKey: "contact") as String?, c.decodeObject(of: NSString.self, forKey: "custom") as String?, c.decodeBool(forKey: "me"), .none) }
    public class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(personHandle, forKey: "handle"); c.encode(displayName as NSString, forKey: "name"); c.encode(image, forKey: "image"); c.encode(contactIdentifier as NSString?, forKey: "contact"); c.encode(customIdentifier as NSString?, forKey: "custom"); c.encode(isMe, forKey: "me") }
    open func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? INPerson).map { $0.personHandle == personHandle && $0.displayName == displayName && $0.customIdentifier == customIdentifier && $0.contactIdentifier == contactIdentifier } ?? false }
    open override var hash: Int { displayName.hashValue }
}
open class INSpeakableString: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let vocabularyIdentifier: String?, spokenPhrase: String, pronunciationHint: String?
    public init(vocabularyIdentifier: String, spokenPhrase: String, pronunciationHint: String?) { (self.vocabularyIdentifier, self.spokenPhrase, self.pronunciationHint) = (vocabularyIdentifier, spokenPhrase, pronunciationHint) }
    public init(spokenPhrase: String) { (vocabularyIdentifier, self.spokenPhrase, pronunciationHint) = (nil, spokenPhrase, nil) }
    public required init?(coder c: NSCoder) { (vocabularyIdentifier, spokenPhrase, pronunciationHint) = (c.decodeObject(of: NSString.self, forKey: "identifier") as String?, c.decodeObject(of: NSString.self, forKey: "phrase") as String? ?? "", c.decodeObject(of: NSString.self, forKey: "hint") as String?) }
    public class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(vocabularyIdentifier as NSString?, forKey: "identifier"); c.encode(spokenPhrase as NSString, forKey: "phrase"); c.encode(pronunciationHint as NSString?, forKey: "hint") }
    open func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? INSpeakableString).map { $0.spokenPhrase == spokenPhrase && $0.vocabularyIdentifier == vocabularyIdentifier } ?? false }
    open override var hash: Int { spokenPhrase.hashValue }
}

@_foreign("INInteractionDirection") public enum INInteractionDirection: Int, Sendable { case unspecified, outgoing, incoming }
@_foreign("INIntentHandlingStatus") public enum INIntentHandlingStatus: Int, Sendable { case unspecified, ready, inProgress, success, failure, deferredToApplication, userConfirmationRequired }
/// What somebody did in the app: told to the system, which learns from it. Here it's taken and forgotten.
open class INInteraction: NSObject, NSCopying, @unchecked Sendable {
    public let intent: INIntent, intentResponse: INIntentResponse?
    open private(set) var intentHandlingStatus = INIntentHandlingStatus.unspecified
    open var direction = INInteractionDirection.unspecified, dateInterval: DateInterval?, identifier = UUID().uuidString, groupIdentifier: String?
    public init(intent: INIntent, response: INIntentResponse?) { (self.intent, intentResponse) = (intent, response) }
    open func copy(with: NSZone? = nil) -> Any { self }
    private static func done(_ f: (@Sendable ((any Error)?) -> Void)?) { if let f { DispatchQueue.global().async { f(nil) } } }
    open func donate(completion f: (@Sendable ((any Error)?) -> Void)? = nil) { Self.done(f) }
    open func donate() async throws {}
    open class func deleteAll(completion f: (@Sendable ((any Error)?) -> Void)? = nil) { done(f) }
    open class func deleteAll() async throws {}
    open class func delete(with identifiers: [String], completion f: (@Sendable ((any Error)?) -> Void)? = nil) { done(f) }
    open class func delete(with identifiers: [String]) async throws {}
    open class func delete(with group: String, completion f: (@Sendable ((any Error)?) -> Void)? = nil) { done(f) }
    open class func delete(with group: String) async throws {}
}

extension NSUserActivity {
    private static let phrases = NSMapTable<NSUserActivity, NSString>.weakToStrongObjects(), availability = NSMapTable<NSUserActivity, NSNumber>.weakToStrongObjects()
    public var suggestedInvocationPhrase: String? { get { Self.phrases.object(forKey: self) as String? } set { Self.phrases.setObject(newValue as NSString?, forKey: self) } }
    public var shortcutAvailability: INShortcutAvailabilityOptions { get { INShortcutAvailabilityOptions(rawValue: Self.availability.object(forKey: self)?.uintValue ?? 0) } set { Self.availability.setObject(NSNumber(value: newValue.rawValue), forKey: self) } }
    /// Only of one that the system made out of an intent
    public var interaction: INInteraction? { nil }
}
public enum INShortcut: Hashable, @unchecked Sendable {
    case intent(INIntent), userActivity(NSUserActivity)
    public init(userActivity: NSUserActivity) { self = .userActivity(userActivity) }
    /// None for an intent that has no title to be said by: one of the app's own that lacks a parameter it needs
    public init?(intent: INIntent) { self = .intent(intent) }
    public var intent: INIntent? { if case .intent(let i) = self { i } else { nil } }
    public var userActivity: NSUserActivity? { if case .userActivity(let a) = self { a } else { nil } }
}
open class INVoiceShortcut: NSObject, @unchecked Sendable {
    public let identifier: UUID, invocationPhrase: String, shortcut: INShortcut
    init(identifier: UUID, phrase: String, _ s: INShortcut) { (self.identifier, invocationPhrase, shortcut) = (identifier, phrase, s) }
}
open class INVoiceShortcutCenter: NSObject, @unchecked Sendable {
    public static let shared = INVoiceShortcutCenter()
    private override init() {}
    open func getAllVoiceShortcuts(completion f: @escaping @Sendable ([INVoiceShortcut]?, (any Error)?) -> Void) { DispatchQueue.global().async { f([], nil) } }
    open func allVoiceShortcuts() async throws -> [INVoiceShortcut] { [] }
    open func getVoiceShortcut(with i: UUID, completion f: @escaping @Sendable (INVoiceShortcut?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, INIntentError(.voiceShortcutGetFailed)) } }
    open func voiceShortcut(with i: UUID) async throws -> INVoiceShortcut { throw INIntentError(.voiceShortcutGetFailed) }
    open func setShortcutSuggestions(_ s: [INShortcut]) {}
}
@_foreign("INRelevantShortcutRole") public enum INRelevantShortcutRole: Int, Sendable { case action, information }
open class INRelevanceProvider: NSObject, @unchecked Sendable {}
open class INDateRelevanceProvider: INRelevanceProvider, @unchecked Sendable { public let startDate: Date, endDate: Date?; public init(start: Date, end: Date?) { (startDate, endDate) = (start, end) } }
open class INLocationRelevanceProvider: INRelevanceProvider, @unchecked Sendable { public let region: CLRegion; public init(region: CLRegion) { self.region = region } }
open class INRelevantShortcut: NSObject, @unchecked Sendable { public let shortcut: INShortcut; open var relevanceProviders: [INRelevanceProvider] = [], shortcutRole = INRelevantShortcutRole.action, widgetKind: String?; public init(shortcut: INShortcut) { self.shortcut = shortcut } }
open class INRelevantShortcutStore: NSObject, @unchecked Sendable { public static let `default` = INRelevantShortcutStore(); private override init() {}; open func setRelevantShortcuts(_ s: [INRelevantShortcut], completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { if let f { DispatchQueue.global().async { f(nil) } } }; open func setRelevantShortcuts(_ s: [INRelevantShortcut]) async throws {} }

@_foreign("INVocabularyStringType") public enum INVocabularyStringType: Int, Sendable { case contactName = 1, contactGroupName, photoTag = 100, photoAlbumName, workoutActivityName = 200, carProfileName = 300, carName, paymentsOrganizationName = 400, paymentsAccountNickname, notebookItemTitle = 500, notebookItemGroupName, mediaPlaylistTitle = 700, mediaMusicArtistName, mediaAudiobookTitle, mediaAudiobookAuthorName, mediaShowTitle }
open class INVocabulary: NSObject { public class func shared() -> Self { Self() }; public override required init() { super.init() }; open func setVocabularyStrings(_ s: NSOrderedSet, of t: INVocabularyStringType) {}; open func setVocabulary(_ s: NSOrderedSet, of t: INVocabularyStringType) {}; open func removeAllVocabularyStrings() {} }

// MARK: What a handler says to each thing that it's asked

/// Whether what was said is enough: a word for it, and what it was made of
open class INIntentResolutionResult: NSObject, @unchecked Sendable {
    enum Word { case success, needsValue, notRequired, unsupported, confirm, choose }
    let word: Word, values: [Any], reason: Int?
    required init(_ w: Word, _ v: [Any] = [], reason: Int? = nil) { (word, values, self.reason) = (w, v, reason) }
    open class func needsValue() -> Self { Self(.needsValue) }
    open class func notRequired() -> Self { Self(.notRequired) }
    open class func unsupported() -> Self { Self(.unsupported) }
    open class func unsupported(withReason r: Int) -> Self { Self(.unsupported, reason: r) }
    open class func confirmationRequired(withItemToConfirm i: Any, forReason r: Int) -> Self { Self(.confirm, [i], reason: r) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? INIntentResolutionResult).map { type(of: $0) == type(of: self) && $0.word == word && $0.reason == reason && $0.values.count == values.count && zip($0.values, values).allSatisfy { ($0 as? AnyHashable) == ($1 as? AnyHashable) } } ?? false }
    open override var hash: Int { values.count }
}
open class INStringResolutionResult: INIntentResolutionResult, @unchecked Sendable {
    open class func success(with s: String) -> Self { Self(.success, [s]) }
    open class func disambiguation(with s: [String]) -> Self { Self(.choose, s) }
    open class func confirmationRequired(with s: String?) -> Self { Self(.confirm, s.map { [$0] } ?? []) }
}
open class INBooleanResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with b: Bool) -> Self { Self(.success, [b]) }; open class func confirmationRequired(with b: NSNumber?) -> Self { Self(.confirm, b.map { [$0] } ?? []) } }
open class INIntegerResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with i: Int) -> Self { Self(.success, [i]) }; open class func confirmationRequired(with i: NSNumber?) -> Self { Self(.confirm, i.map { [$0] } ?? []) } }
open class INDoubleResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with d: Double) -> Self { Self(.success, [d]) }; open class func confirmationRequired(with d: NSNumber?) -> Self { Self(.confirm, d.map { [$0] } ?? []) } }
open class INDateComponentsResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with d: DateComponents) -> Self { Self(.success, [d]) }; open class func disambiguation(with d: [DateComponents]) -> Self { Self(.choose, d) }; open class func confirmationRequired(with d: DateComponents?) -> Self { Self(.confirm, d.map { [$0] } ?? []) } }
open class INDateComponentsRange: NSObject, @unchecked Sendable { public let startDateComponents: DateComponents?, endDateComponents: DateComponents?; public init(start: DateComponents?, end: DateComponents?) { (startDateComponents, endDateComponents) = (start, end) } }
open class INPlacemarkResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with p: CLPlacemark) -> Self { Self(.success, [p]) }; open class func disambiguation(with p: [CLPlacemark]) -> Self { Self(.choose, p) }; open class func confirmationRequired(with p: CLPlacemark?) -> Self { Self(.confirm, p.map { [$0] } ?? []) } }
open class INSpeakableStringResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with s: INSpeakableString) -> Self { Self(.success, [s]) }; open class func disambiguation(with s: [INSpeakableString]) -> Self { Self(.choose, s) }; open class func confirmationRequired(with s: INSpeakableString?) -> Self { Self(.confirm, s.map { [$0] } ?? []) } }
open class INPersonResolutionResult: INIntentResolutionResult, @unchecked Sendable { open class func success(with p: INPerson) -> Self { Self(.success, [p]) }; open class func disambiguation(with p: [INPerson]) -> Self { Self(.choose, p) }; open class func confirmationRequired(with p: INPerson?) -> Self { Self(.confirm, p.map { [$0] } ?? []) } }

// MARK: Messages and calls, which apps that talk donate

@_foreign("INOutgoingMessageType") public enum INOutgoingMessageType: Int, Sendable { case unknown, outgoingMessageText, outgoingMessageAudio }
open class INSendMessageAttachment: NSObject, @unchecked Sendable {}
open class INSendMessageIntentDonationMetadata: INIntentDonationMetadata { open var mentionsCurrentUser = false, isReplyToCurrentUser = false, notifyRecipientAnyway = false, recipientCount = 0 }
open class INSendMessageIntent: INIntent, @unchecked Sendable {
    public let recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?, attachments: [INSendMessageAttachment]?
    public init(recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?, attachments: [INSendMessageAttachment]?) {
        (self.recipients, self.outgoingMessageType, self.content, self.speakableGroupName, self.conversationIdentifier, self.serviceName, self.sender, self.attachments) = (recipients, outgoingMessageType, content, speakableGroupName, conversationIdentifier, serviceName, sender, attachments)
        super.init()
    }
    public convenience init(recipients: [INPerson]?, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?) { self.init(recipients: recipients, outgoingMessageType: .unknown, content: content, speakableGroupName: speakableGroupName, conversationIdentifier: conversationIdentifier, serviceName: serviceName, sender: sender, attachments: nil) }
    public required init?(coder c: NSCoder) { unready("reading an INSendMessageIntent from an archive") }
}
@_foreign("INSendMessageIntentResponseCode") public enum INSendMessageIntentResponseCode: Int, Sendable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureMessageServiceNotAvailable, failureRequiringInAppAuthentication }
open class INSendMessageIntentResponse: INIntentResponse, @unchecked Sendable {
    public let code: INSendMessageIntentResponseCode
    public init(code: INSendMessageIntentResponseCode, userActivity: NSUserActivity?) { self.code = code; super.init(); self.userActivity = userActivity }
    public required init?(coder c: NSCoder) { code = .unspecified; super.init(coder: c) }
    open var sentMessage: INMessage?, sentMessages: [INMessage]?
}
@_foreign("INSendMessageRecipientUnsupportedReason") public enum INSendMessageRecipientUnsupportedReason: Int, Sendable { case noAccount = 1, offline, messagingServiceNotEnabledForRecipient, noValidHandle, requestedHandleInvalid, noHandleForLabel, requiringInAppAuthentication }
open class INSendMessageRecipientResolutionResult: INPersonResolutionResult, @unchecked Sendable {
    public convenience init(personResolutionResult r: INPersonResolutionResult) { self.init(r.word, r.values, reason: r.reason) }
    required init(_ w: Word, _ v: [Any] = [], reason: Int? = nil) { super.init(w, v, reason: reason) }
    open class func unsupported(forReason r: INSendMessageRecipientUnsupportedReason) -> Self { Self(.unsupported, reason: r.rawValue) }
}
public protocol INSendMessageIntentHandling: NSObjectProtocol {
    func handle(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void)
    func handle(intent: INSendMessageIntent) async -> INSendMessageIntentResponse
    func confirm(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void)
    func resolveRecipients(for intent: INSendMessageIntent, with completion: @escaping ([INSendMessageRecipientResolutionResult]) -> Void)
    func resolveContent(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void)
}
extension INSendMessageIntentHandling {
    public func handle(intent: INSendMessageIntent, completion f: @escaping (INSendMessageIntentResponse) -> Void) { Task { f(await handle(intent: intent)) } }
    public func handle(intent: INSendMessageIntent) async -> INSendMessageIntentResponse { await withCheckedContinuation { c in handle(intent: intent) { c.resume(returning: $0) } } }
    public func confirm(intent: INSendMessageIntent, completion f: @escaping (INSendMessageIntentResponse) -> Void) { f(INSendMessageIntentResponse(code: .ready, userActivity: nil)) }
    public func resolveRecipients(for intent: INSendMessageIntent, with f: @escaping ([INSendMessageRecipientResolutionResult]) -> Void) { f([.notRequired()]) }
    public func resolveContent(for intent: INSendMessageIntent, with f: @escaping (INStringResolutionResult) -> Void) { f(.notRequired()) }
}
@_foreign("INMessageType") public enum INMessageType: Int, Sendable { case unspecified, text, audio, digitalTouch, handwriting, sticker, tapbackLiked, tapbackDisliked, tapbackEmphasized, tapbackLoved, tapbackQuestioned, tapbackLaughed, mediaCalendar, mediaLocation, mediaAddressCard, mediaImage, mediaVideo, mediaPass, mediaAudio, paymentSent, paymentRequest, paymentNote, animoji, activitySnippet, file, link, reaction }
open class INMessage: NSObject, @unchecked Sendable {
    public let identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, serviceName: String?, messageType: INMessageType
    public init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, messageType: INMessageType, serviceName: String? = nil) { (self.identifier, self.conversationIdentifier, self.content, self.dateSent, self.sender, self.recipients, self.groupName, self.messageType, self.serviceName) = (identifier, conversationIdentifier, content, dateSent, sender, recipients, groupName, messageType, serviceName) }
    public convenience init(identifier: String, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?) { self.init(identifier: identifier, conversationIdentifier: nil, content: content, dateSent: dateSent, sender: sender, recipients: recipients, groupName: nil, messageType: .text) }
}
@_foreign("INCallCapability") public enum INCallCapability: Int, Sendable { case unknown, audioCall, videoCall }
@_foreign("INCallDestinationType") public enum INCallDestinationType: Int, Sendable { case unknown, normal, emergency, voicemail, redial, callBack }
@_foreign("INCallAudioRoute") public enum INCallAudioRoute: Int, Sendable { case unknown, speakerphoneAudioRoute, bluetoothAudioRoute }
open class INStartCallIntent: INIntent, @unchecked Sendable {
    public let audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, callCapability: INCallCapability
    public init(callRecordFilter: INCallRecordFilter?, callRecordToCallBack: INCallRecord?, audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, callCapability: INCallCapability) { (self.audioRoute, self.destinationType, self.contacts, self.callCapability) = (audioRoute, destinationType, contacts, callCapability); super.init() }
    public required init?(coder c: NSCoder) { unready("reading an INStartCallIntent from an archive") }
}
open class INCallRecord: NSObject, @unchecked Sendable {}
open class INCallRecordFilter: NSObject, @unchecked Sendable {}
@_foreign("INFocusStatusAuthorizationStatus") public enum INFocusStatusAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
open class INFocusStatus: NSObject, @unchecked Sendable { public let isFocused: Bool?; init(_ b: Bool?) { isFocused = b } }
open class INFocusStatusCenter: NSObject, @unchecked Sendable {
    public static let `default` = INFocusStatusCenter()
    private override init() {}
    open var focusStatus: INFocusStatus { INFocusStatus(nil) }
    open var authorizationStatus: INFocusStatusAuthorizationStatus { .denied }
    open func requestAuthorization(completionHandler f: (@Sendable (INFocusStatusAuthorizationStatus) -> Void)? = nil) { if let f { DispatchQueue.global().async { f(.denied) } } }
    open func requestAuthorization() async -> INFocusStatusAuthorizationStatus { .denied }
}
