@_exported import Foundation
@_exported import UniformTypeIdentifiers

// What an app puts where the phone is searched: a thing that can be found, and all that is known of it.

public let CSSearchableItemActionType = "com.apple.corespotlightitem", CSSearchableItemActivityIdentifier = "kCSSearchableItemActivityIdentifier", CSQueryContinuationActionType = "com.apple.corespotlightquerycontinuation", CSSearchQueryString = "kCSSearchQueryString", CSActionIdentifier = "CoreSpotlightActionIdentifier"
public let CSMailboxInbox = "mailbox.inbox", CSMailboxDrafts = "mailbox.drafts", CSMailboxSent = "mailbox.sent", CSMailboxJunk = "mailbox.junk", CSMailboxTrash = "mailbox.trash", CSMailboxArchive = "mailbox.archive"

open class CSPerson: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let displayName: String?, handles: [String], handleIdentifier: String
    open var contactIdentifier: String?
    public init(displayName n: String?, handles h: [String], handleIdentifier i: String) { (displayName, handles, handleIdentifier) = (n, h, i) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(displayName, forKey: "displayName"); c.encode(handles as NSArray, forKey: "handles"); c.encode(handleIdentifier, forKey: "handleIdentifier"); c.encode(contactIdentifier, forKey: "contactIdentifier") }
    public required init?(coder c: NSCoder) {
        guard let i = c.decodeObject(of: NSString.self, forKey: "handleIdentifier") as String? else { return nil }
        (displayName, handles, handleIdentifier) = (c.decodeObject(of: NSString.self, forKey: "displayName") as String?, c.decodeObject(of: [NSArray.self, NSString.self], forKey: "handles") as? [String] ?? [], i)
        super.init()
        contactIdentifier = c.decodeObject(of: NSString.self, forKey: "contactIdentifier") as String?
    }
    public func copy(with: NSZone? = nil) -> Any { let p = CSPerson(displayName: displayName, handles: handles, handleIdentifier: handleIdentifier); p.contactIdentifier = contactIdentifier; return p }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CSPerson).map { $0.displayName == displayName && $0.handles == handles && $0.handleIdentifier == handleIdentifier && $0.contactIdentifier == contactIdentifier } ?? false }
    open override var hash: Int { handles.hashValue }
}
/// A text in the languages that somebody may have
open class CSLocalizedString: NSString, @unchecked Sendable {
    private let all: [AnyHashable: Any]
    public init(localizedStrings a: [AnyHashable: Any]) { all = a; super.init() }
    public required init(stringLiteral s: StaticString) { all = ["": s.description]; super.init() }
    public required init?(coder: NSCoder) { nil }
    private var now: NSString {
        let names = all.keys.compactMap { $0.base as? String }
        return ((Bundle.preferredLocalizations(from: names, forPreferences: Locale.preferredLanguages).first ?? names.sorted().first).flatMap { all[$0] as? String } ?? "") as NSString
    }
    open func localizedString() -> String { now as String }
    open override var length: Int { now.length }
    open override func character(at i: Int) -> unichar { now.character(at: i) }
}
public final class CSCustomAttributeKey: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let keyName: String, isSearchable: Bool, isSearchableByDefault: Bool, isUnique: Bool, isMultiValued: Bool
    public init?(keyName k: String, searchable: Bool = true, searchableByDefault: Bool = false, unique: Bool = false, multiValued: Bool = false) { guard !k.isEmpty else { return nil }; (keyName, isSearchable, isSearchableByDefault, isUnique, isMultiValued) = (k, searchable, searchableByDefault, unique, multiValued) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(keyName, forKey: "keyName"); c.encode(isSearchable, forKey: "searchable"); c.encode(isSearchableByDefault, forKey: "searchableByDefault"); c.encode(isUnique, forKey: "unique"); c.encode(isMultiValued, forKey: "multiValued") }
    public required convenience init?(coder c: NSCoder) { self.init(keyName: c.decodeObject(of: NSString.self, forKey: "keyName") as String? ?? "", searchable: c.decodeBool(forKey: "searchable"), searchableByDefault: c.decodeBool(forKey: "searchableByDefault"), unique: c.decodeBool(forKey: "unique"), multiValued: c.decodeBool(forKey: "multiValued")) }
    public func copy(with: NSZone? = nil) -> Any { self }
}

open class CSSearchableItemAttributeSet: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// What was said, by the name of its property: a query asks by that too.
    var all: [String: Any] = [:]
    /// What an app has set to nil, which an update takes away
    private(set) var cleared: Set<String> = []
    /// Of keys that an app made, those that are looked through when no attribute is named
    private(set) var open: Set<String> = []
    private final func at<T>(_ k: String = #function) -> T? { all[k] as? T }
    private final func put(_ v: Any?, _ k: String = #function) { if let v { all[k] = v; cleared.remove(k) } else { all[k] = nil; cleared.insert(k) } }
    public init(itemContentType t: String) { super.init(); contentType = t }
    public convenience init(contentType t: UTType) { self.init(itemContentType: t.identifier) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(all as NSDictionary, forKey: "attributes"); c.encode(Array(open) as NSArray, forKey: "open") }
    public required init?(coder c: NSCoder) {
        super.init()
        all = c.decodeObject(of: [NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSDate.self, NSData.self, NSURL.self, CSPerson.self], forKey: "attributes") as? [String: Any] ?? [:]
        open = Set(c.decodeObject(of: [NSArray.self, NSString.self], forKey: "open") as? [String] ?? [])
    }
    open func copy(with: NSZone? = nil) -> Any { let s = CSSearchableItemAttributeSet(itemContentType: ""); (s.all, s.cleared, s.open) = (all, cleared, open); return s }
    open func setValue(_ v: (any NSSecureCoding)?, forCustomKey k: CSCustomAttributeKey) { put(v, k.keyName); if k.isSearchable && k.isSearchableByDefault { open.insert(k.keyName) } }
    open func value(forCustomKey k: CSCustomAttributeKey) -> (any NSSecureCoding)? { all[k.keyName] as? any NSSecureCoding }
    /// What another module keeps with it
    @_spi(Modules) public final subscript(own k: String) -> Any? { get { all[k] } set { put(newValue, k) } }
    /// Takes over what an update says.
    func update(_ s: CSSearchableItemAttributeSet) { all.merge(s.all) { $1 }; for k in s.cleared { all[k] = nil }; open.formUnion(s.open) }
    /// Only some of it, as who asks wants it
    func only(_ names: [String]) -> CSSearchableItemAttributeSet { let s = CSSearchableItemAttributeSet(itemContentType: ""); s.all = all.filter { names.contains($0.key) }; return s }
    static let spoken = ["title", "displayName", "alternateNames", "keywords", "headline", "subject", "contentDescription", "textContent", "transcribedTextContent", "authorNames", "recipientNames", "authors", "primaryRecipients", "artist", "album", "composer", "genre", "namedLocation", "city", "country", "comment", "information", "containerTitle", "containerDisplayName", "organizations", "projects"]
    /// What somebody who writes a few words may mean, the most telling first
    var words: [String] { (Self.spoken + open.sorted()).flatMap { all[$0].map(Self.texts) ?? [] } }
    static func texts(_ v: Any) -> [String] { switch v { case let s as String: [s]; case let p as CSPerson: [p.displayName].compactMap { $0 } + p.handles; case let u as URL: [u.absoluteString]; case let a as [Any]: a.flatMap(texts); default: [] } }
    /// Apple's own models write one, which a simulator doesn't have.
    open var textContentSummary: String? { nil }
    open var isPriority: NSNumber? { nil }

    open var contentType: String? { get { at() } set { put(newValue) } }
    open var title: String? { get { at() } set { put(newValue) } }
    open var displayName: String? { get { at() } set { put(newValue) } }
    open var contentDescription: String? { get { at() } set { put(newValue) } }
    open var identifier: String? { get { at() } set { put(newValue) } }
    open var relatedUniqueIdentifier: String? { get { at() } set { put(newValue) } }
    open var domainIdentifier: String? { get { at() } set { put(newValue) } }
    open var weakRelatedUniqueIdentifier: String? { get { at() } set { put(newValue) } }
    open var path: String? { get { at() } set { put(newValue) } }
    open var textContent: String? { get { at() } set { put(newValue) } }
    open var creator: String? { get { at() } set { put(newValue) } }
    open var kind: String? { get { at() } set { put(newValue) } }
    open var theme: String? { get { at() } set { put(newValue) } }
    open var headline: String? { get { at() } set { put(newValue) } }
    open var instructions: String? { get { at() } set { put(newValue) } }
    open var artist: String? { get { at() } set { put(newValue) } }
    open var album: String? { get { at() } set { put(newValue) } }
    open var genre: String? { get { at() } set { put(newValue) } }
    open var city: String? { get { at() } set { put(newValue) } }
    open var country: String? { get { at() } set { put(newValue) } }
    open var stateOrProvince: String? { get { at() } set { put(newValue) } }
    open var namedLocation: String? { get { at() } set { put(newValue) } }
    open var fullyFormattedAddress: String? { get { at() } set { put(newValue) } }
    open var account: String? { get { at() } set { put(newValue) } }
    open var comment: String? { get { at() } set { put(newValue) } }
    open var subject: String? { get { at() } set { put(newValue) } }
    open var containerTitle: String? { get { at() } set { put(newValue) } }
    open var containerDisplayName: String? { get { at() } set { put(newValue) } }
    open var containerIdentifier: String? { get { at() } set { put(newValue) } }
    open var transcribedTextContent: String? { get { at() } set { put(newValue) } }
    open var securityMethod: String? { get { at() } set { put(newValue) } }
    open var gpsAreaInformation: String? { get { at() } set { put(newValue) } }
    open var gpsMapDatum: String? { get { at() } set { put(newValue) } }
    open var gpsMeasureMode: String? { get { at() } set { put(newValue) } }
    open var gpsProcessingMethod: String? { get { at() } set { put(newValue) } }
    open var gpsStatus: String? { get { at() } set { put(newValue) } }
    open var postalCode: String? { get { at() } set { put(newValue) } }
    open var subThoroughfare: String? { get { at() } set { put(newValue) } }
    open var thoroughfare: String? { get { at() } set { put(newValue) } }
    open var copyright: String? { get { at() } set { put(newValue) } }
    open var version: String? { get { at() } set { put(newValue) } }
    open var rights: String? { get { at() } set { put(newValue) } }
    open var role: String? { get { at() } set { put(newValue) } }
    open var director: String? { get { at() } set { put(newValue) } }
    open var information: String? { get { at() } set { put(newValue) } }
    open var originalFormat: String? { get { at() } set { put(newValue) } }
    open var originalSource: String? { get { at() } set { put(newValue) } }
    open var producer: String? { get { at() } set { put(newValue) } }
    open var ratingDescription: String? { get { at() } set { put(newValue) } }
    open var audioEncodingApplication: String? { get { at() } set { put(newValue) } }
    open var keySignature: String? { get { at() } set { put(newValue) } }
    open var lyricist: String? { get { at() } set { put(newValue) } }
    open var musicalGenre: String? { get { at() } set { put(newValue) } }
    open var timeSignature: String? { get { at() } set { put(newValue) } }
    open var musicalInstrumentCategory: String? { get { at() } set { put(newValue) } }
    open var musicalInstrumentName: String? { get { at() } set { put(newValue) } }
    open var acquisitionMake: String? { get { at() } set { put(newValue) } }
    open var acquisitionModel: String? { get { at() } set { put(newValue) } }
    open var cameraOwner: String? { get { at() } set { put(newValue) } }
    open var colorSpace: String? { get { at() } set { put(newValue) } }
    open var lensModel: String? { get { at() } set { put(newValue) } }
    open var exifgpsVersion: String? { get { at() } set { put(newValue) } }
    open var exifVersion: String? { get { at() } set { put(newValue) } }
    open var exposureProgram: String? { get { at() } set { put(newValue) } }
    open var exposureTimeString: String? { get { at() } set { put(newValue) } }
    open var meteringMode: String? { get { at() } set { put(newValue) } }
    open var profileName: String? { get { at() } set { put(newValue) } }
    open var accountIdentifier: String? { get { at() } set { put(newValue) } }
    open var keywords: [String]? { get { at() } set { put(newValue) } }
    open var alternateNames: [String]? { get { at() } set { put(newValue) } }
    open var authorNames: [String]? { get { at() } set { put(newValue) } }
    open var performers: [String]? { get { at() } set { put(newValue) } }
    open var projects: [String]? { get { at() } set { put(newValue) } }
    open var languages: [String]? { get { at() } set { put(newValue) } }
    open var phoneNumbers: [String]? { get { at() } set { put(newValue) } }
    open var emailAddresses: [String]? { get { at() } set { put(newValue) } }
    open var organizations: [String]? { get { at() } set { put(newValue) } }
    open var editors: [String]? { get { at() } set { put(newValue) } }
    open var providerDataTypeIdentifiers: [String]? { get { at() } set { put(newValue) } }
    open var providerFileTypeIdentifiers: [String]? { get { at() } set { put(newValue) } }
    open var providerInPlaceFileTypeIdentifiers: [String]? { get { at() } set { put(newValue) } }
    open var contentTypeTree: [String]? { get { at() } set { put(newValue) } }
    open var audiences: [String]? { get { at() } set { put(newValue) } }
    open var encodingApplications: [String]? { get { at() } set { put(newValue) } }
    open var fontNames: [String]? { get { at() } set { put(newValue) } }
    open var contentSources: [String]? { get { at() } set { put(newValue) } }
    open var participants: [String]? { get { at() } set { put(newValue) } }
    open var contactKeywords: [String]? { get { at() } set { put(newValue) } }
    open var mediaTypes: [String]? { get { at() } set { put(newValue) } }
    open var codecs: [String]? { get { at() } set { put(newValue) } }
    open var contributors: [String]? { get { at() } set { put(newValue) } }
    open var publishers: [String]? { get { at() } set { put(newValue) } }
    open var coverage: [String]? { get { at() } set { put(newValue) } }
    open var layerNames: [String]? { get { at() } set { put(newValue) } }
    open var accountHandles: [String]? { get { at() } set { put(newValue) } }
    open var authorAddresses: [String]? { get { at() } set { put(newValue) } }
    open var authorEmailAddresses: [String]? { get { at() } set { put(newValue) } }
    open var instantMessageAddresses: [String]? { get { at() } set { put(newValue) } }
    open var mailboxIdentifiers: [String]? { get { at() } set { put(newValue) } }
    open var recipientAddresses: [String]? { get { at() } set { put(newValue) } }
    open var recipientEmailAddresses: [String]? { get { at() } set { put(newValue) } }
    open var recipientNames: [String]? { get { at() } set { put(newValue) } }
    open var rating: NSNumber? { get { at() } set { put(newValue) } }
    open var rankingHint: NSNumber? { get { at() } set { put(newValue) } }
    open var duration: NSNumber? { get { at() } set { put(newValue) } }
    open var latitude: NSNumber? { get { at() } set { put(newValue) } }
    open var longitude: NSNumber? { get { at() } set { put(newValue) } }
    open var supportsPhoneCall: NSNumber? { get { at() } set { put(newValue) } }
    open var supportsNavigation: NSNumber? { get { at() } set { put(newValue) } }
    open var userCreated: NSNumber? { get { at() } set { put(newValue) } }
    open var userOwned: NSNumber? { get { at() } set { put(newValue) } }
    open var userCurated: NSNumber? { get { at() } set { put(newValue) } }
    open var pageCount: NSNumber? { get { at() } set { put(newValue) } }
    open var fileSize: NSNumber? { get { at() } set { put(newValue) } }
    open var pageHeight: NSNumber? { get { at() } set { put(newValue) } }
    open var pageWidth: NSNumber? { get { at() } set { put(newValue) } }
    open var allDay: NSNumber? { get { at() } set { put(newValue) } }
    open var altitude: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsdop: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsDestBearing: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsDestDistance: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsDestLatitude: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsDestLongitude: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsDifferental: NSNumber? { get { at() } set { put(newValue) } }
    open var gpsTrack: NSNumber? { get { at() } set { put(newValue) } }
    open var imageDirection: NSNumber? { get { at() } set { put(newValue) } }
    open var speed: NSNumber? { get { at() } set { put(newValue) } }
    open var deliveryType: NSNumber? { get { at() } set { put(newValue) } }
    open var streamable: NSNumber? { get { at() } set { put(newValue) } }
    open var totalBitRate: NSNumber? { get { at() } set { put(newValue) } }
    open var audioBitRate: NSNumber? { get { at() } set { put(newValue) } }
    open var videoBitRate: NSNumber? { get { at() } set { put(newValue) } }
    open var contentRating: NSNumber? { get { at() } set { put(newValue) } }
    open var local: NSNumber? { get { at() } set { put(newValue) } }
    open var playCount: NSNumber? { get { at() } set { put(newValue) } }
    open var audioChannelCount: NSNumber? { get { at() } set { put(newValue) } }
    open var audioSampleRate: NSNumber? { get { at() } set { put(newValue) } }
    open var audioTrackNumber: NSNumber? { get { at() } set { put(newValue) } }
    open var tempo: NSNumber? { get { at() } set { put(newValue) } }
    open var generalMIDISequence: NSNumber? { get { at() } set { put(newValue) } }
    open var isoSpeed: NSNumber? { get { at() } set { put(newValue) } }
    open var aperture: NSNumber? { get { at() } set { put(newValue) } }
    open var bitsPerSample: NSNumber? { get { at() } set { put(newValue) } }
    open var flashOn: NSNumber? { get { at() } set { put(newValue) } }
    open var focalLength: NSNumber? { get { at() } set { put(newValue) } }
    open var focalLength35mm: NSNumber? { get { at() } set { put(newValue) } }
    open var orientation: NSNumber? { get { at() } set { put(newValue) } }
    open var pixelCount: NSNumber? { get { at() } set { put(newValue) } }
    open var pixelHeight: NSNumber? { get { at() } set { put(newValue) } }
    open var pixelWidth: NSNumber? { get { at() } set { put(newValue) } }
    open var whiteBalance: NSNumber? { get { at() } set { put(newValue) } }
    open var exposureMode: NSNumber? { get { at() } set { put(newValue) } }
    open var exposureTime: NSNumber? { get { at() } set { put(newValue) } }
    open var fNumber: NSNumber? { get { at() } set { put(newValue) } }
    open var hasAlphaChannel: NSNumber? { get { at() } set { put(newValue) } }
    open var maxAperture: NSNumber? { get { at() } set { put(newValue) } }
    open var redEyeOn: NSNumber? { get { at() } set { put(newValue) } }
    open var resolutionHeightDPI: NSNumber? { get { at() } set { put(newValue) } }
    open var resolutionWidthDPI: NSNumber? { get { at() } set { put(newValue) } }
    open var containerOrder: NSNumber? { get { at() } set { put(newValue) } }
    open var contentCreationDate: Date? { get { at() } set { put(newValue) } }
    open var contentModificationDate: Date? { get { at() } set { put(newValue) } }
    open var addedDate: Date? { get { at() } set { put(newValue) } }
    open var lastUsedDate: Date? { get { at() } set { put(newValue) } }
    open var metadataModificationDate: Date? { get { at() } set { put(newValue) } }
    open var dueDate: Date? { get { at() } set { put(newValue) } }
    open var completionDate: Date? { get { at() } set { put(newValue) } }
    open var startDate: Date? { get { at() } set { put(newValue) } }
    open var endDate: Date? { get { at() } set { put(newValue) } }
    open var downloadedDate: Date? { get { at() } set { put(newValue) } }
    open var recordingDate: Date? { get { at() } set { put(newValue) } }
    open var gpsDateStamp: Date? { get { at() } set { put(newValue) } }
    open var timestamp: Date? { get { at() } set { put(newValue) } }
    open var importantDates: [Date]? { get { at() } set { put(newValue) } }
    open var thumbnailData: Data? { get { at() } set { put(newValue) } }
    open var htmlContentData: Data? { get { at() } set { put(newValue) } }
    open var thumbnailURL: URL? { get { at() } set { put(newValue) } }
    open var darkThumbnailURL: URL? { get { at() } set { put(newValue) } }
    open var contentURL: URL? { get { at() } set { put(newValue) } }
    open var url: URL? { get { at() } set { put(newValue) } }
    open var authors: [CSPerson]? { get { at() } set { put(newValue) } }
    open var additionalRecipients: [CSPerson]? { get { at() } set { put(newValue) } }
    open var hiddenAdditionalRecipients: [CSPerson]? { get { at() } set { put(newValue) } }
    open var primaryRecipients: [CSPerson]? { get { at() } set { put(newValue) } }
    open var emailHeaders: [String: [Any]]? { get { at() } set { put(newValue) } }
    open var sharedItemContentType: UTType? { get { at() } set { put(newValue) } }
    open var actionIdentifiers: [String] { get { at() ?? [] } set { put(newValue) } }
    open var likelyJunk: NSNumber { get { at() ?? 0 } set { put(newValue) } }
}

open class CSSearchableItem: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public struct UpdateListenerOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let summarization = Self(rawValue: 2), priority = Self(rawValue: 4) }
    public init(uniqueIdentifier i: String?, domainIdentifier d: String?, attributeSet: CSSearchableItemAttributeSet) { (uniqueIdentifier, domainIdentifier, self.attributeSet) = (i ?? UUID().uuidString, d, attributeSet) }
    open var uniqueIdentifier: String, domainIdentifier: String?, expirationDate: Date! = Date(timeIntervalSinceNow: 30 * 86400), attributeSet: CSSearchableItemAttributeSet, isUpdate = false, updateListenerOptions: UpdateListenerOptions = []
    /// How well it fits what was looked for, once a query has found it
    var rank = 0.0
    open func compare(byRank o: CSSearchableItem) -> ComparisonResult { rank == o.rank ? .orderedSame : rank < o.rank ? .orderedAscending : .orderedDescending }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(uniqueIdentifier, forKey: "uniqueIdentifier"); c.encode(domainIdentifier, forKey: "domainIdentifier"); c.encode(expirationDate, forKey: "expirationDate"); c.encode(attributeSet, forKey: "attributeSet"); c.encode(isUpdate, forKey: "isUpdate") }
    public required init?(coder c: NSCoder) {
        guard let i = c.decodeObject(of: NSString.self, forKey: "uniqueIdentifier") as String?, let a = c.decodeObject(of: CSSearchableItemAttributeSet.self, forKey: "attributeSet") else { return nil }
        (uniqueIdentifier, domainIdentifier, attributeSet) = (i, c.decodeObject(of: NSString.self, forKey: "domainIdentifier") as String?, a)
        super.init()
        (expirationDate, isUpdate) = (c.decodeObject(of: NSDate.self, forKey: "expirationDate") as Date?, c.decodeBool(forKey: "isUpdate"))
    }
    func copied(_ s: CSSearchableItemAttributeSet? = nil) -> CSSearchableItem { let i = CSSearchableItem(uniqueIdentifier: uniqueIdentifier, domainIdentifier: domainIdentifier, attributeSet: s ?? attributeSet.copy() as! CSSearchableItemAttributeSet); (i.expirationDate, i.isUpdate, i.updateListenerOptions, i.rank) = (expirationDate, isUpdate, updateListenerOptions, rank); return i }
    public func copy(with: NSZone? = nil) -> Any { copied() }
}

private nonisolated(unsafe) let told = UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1)
extension NSUserActivity {
    /// What a search shows of it: a copy, so what is changed afterwards of the one that was given isn't told. Nobody opens the system's search here.
    @objc open var contentAttributeSet: CSSearchableItemAttributeSet? {
        get { objc_getAssociatedObject(self, told) as? CSSearchableItemAttributeSet }
        set { objc_setAssociatedObject(self, told, newValue?.copy(), .OBJC_ASSOCIATION_RETAIN) }
    }
}
