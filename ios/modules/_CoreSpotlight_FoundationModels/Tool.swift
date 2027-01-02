// The search of the phone as a tool of the model that answers questions. There is no such model here, as on an iPhone that can't run it: what an
// app says of its tool is kept, and nobody ever asks it.

import CoreSpotlight
import FoundationModels

public struct SearchableItemAttribute: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    private init(_ n: String) { rawValue = n }
    var name: String { rawValue }
    public static let alternateNames = Self("alternateNames"), contentType = Self("contentType"), contentTypeTree = Self("contentTypeTree"), contentURL = Self("contentURL"), darkThumbnailURL = Self("darkThumbnailURL"), displayName = Self("displayName"), keywords = Self("keywords"), metadataModificationDate = Self("metadataModificationDate"), path = Self("path"), rankingHint = Self("rankingHint")
    public static let relatedUniqueIdentifier = Self("relatedUniqueIdentifier"), thumbnailData = Self("thumbnailData"), thumbnailURL = Self("thumbnailURL"), title = Self("title"), domainIdentifier = Self("domainIdentifier"), weakRelatedUniqueIdentifier = Self("weakRelatedUniqueIdentifier"), audiences = Self("audiences"), contentDescription = Self("contentDescription"), creator = Self("creator"), encodingApplications = Self("encodingApplications")
    public static let fileSize = Self("fileSize"), fontNames = Self("fontNames"), identifier = Self("identifier"), kind = Self("kind"), pageCount = Self("pageCount"), pageHeight = Self("pageHeight"), pageWidth = Self("pageWidth"), securityMethod = Self("securityMethod"), subject = Self("subject"), theme = Self("theme")
    public static let userCreated = Self("userCreated"), userCurated = Self("userCurated"), userOwned = Self("userOwned"), allDay = Self("allDay"), completionDate = Self("completionDate"), dueDate = Self("dueDate"), endDate = Self("endDate"), importantDates = Self("importantDates"), startDate = Self("startDate"), altitude = Self("altitude")
    public static let city = Self("city"), country = Self("country"), gpsAreaInformation = Self("gpsAreaInformation"), gpsDateStamp = Self("gpsDateStamp"), gpsDestinationBearing = Self("gpsDestinationBearing"), gpsDestinationDistance = Self("gpsDestinationDistance"), gpsDestinationLatitude = Self("gpsDestinationLatitude"), gpsDestinationLongitude = Self("gpsDestinationLongitude"), gpsDifferential = Self("gpsDifferential"), gpsDilutionOfPrecision = Self("gpsDilutionOfPrecision")
    public static let gpsMapDatum = Self("gpsMapDatum"), gpsMeasureMode = Self("gpsMeasureMode"), gpsProcessingMethod = Self("gpsProcessingMethod"), gpsStatus = Self("gpsStatus"), gpsTrack = Self("gpsTrack"), headline = Self("headline"), imageDirection = Self("imageDirection"), instructions = Self("instructions"), latitude = Self("latitude"), longitude = Self("longitude")
    public static let namedLocation = Self("namedLocation"), speed = Self("speed"), stateOrProvince = Self("stateOrProvince"), timestamp = Self("timestamp"), fullyFormattedAddress = Self("fullyFormattedAddress"), postalCode = Self("postalCode"), subThoroughfare = Self("subThoroughfare"), thoroughfare = Self("thoroughfare"), comment = Self("comment"), contentCreationDate = Self("contentCreationDate")
    public static let contentModificationDate = Self("contentModificationDate"), contentSources = Self("contentSources"), copyright = Self("copyright"), downloadedDate = Self("downloadedDate"), editors = Self("editors"), lastUsedDate = Self("lastUsedDate"), participants = Self("participants"), projects = Self("projects"), addedDate = Self("addedDate"), codecs = Self("codecs")
    public static let contactKeywords = Self("contactKeywords"), deliveryType = Self("deliveryType"), duration = Self("duration"), mediaTypes = Self("mediaTypes"), organizations = Self("organizations"), streamable = Self("streamable"), totalBitRate = Self("totalBitRate"), audioBitRate = Self("audioBitRate"), version = Self("version"), videoBitRate = Self("videoBitRate")
    public static let contributors = Self("contributors"), languages = Self("languages"), publishers = Self("publishers"), rights = Self("rights"), role = Self("role"), contentRating = Self("contentRating"), coverage = Self("coverage"), director = Self("director"), genre = Self("genre"), information = Self("information")
    public static let local = Self("local"), originalFormat = Self("originalFormat"), originalSource = Self("originalSource"), performers = Self("performers"), playCount = Self("playCount"), producer = Self("producer"), rating = Self("rating"), ratingDescription = Self("ratingDescription"), url = Self("url"), album = Self("album")
    public static let artist = Self("artist"), audioChannelCount = Self("audioChannelCount"), audioEncodingApplication = Self("audioEncodingApplication"), audioSampleRate = Self("audioSampleRate"), audioTrackNumber = Self("audioTrackNumber"), composer = Self("composer"), keySignature = Self("keySignature"), lyricist = Self("lyricist"), musicalGenre = Self("musicalGenre"), recordingDate = Self("recordingDate")
    public static let tempo = Self("tempo"), timeSignature = Self("timeSignature"), generalMIDISequence = Self("generalMIDISequence"), musicalInstrumentCategory = Self("musicalInstrumentCategory"), musicalInstrumentName = Self("musicalInstrumentName"), isoSpeed = Self("isoSpeed"), acquisitionMake = Self("acquisitionMake"), acquisitionModel = Self("acquisitionModel"), aperture = Self("aperture"), bitsPerSample = Self("bitsPerSample")
    public static let cameraOwner = Self("cameraOwner"), colorSpace = Self("colorSpace"), flashOn = Self("flashOn"), focalLength = Self("focalLength"), focalLength35mmEquivalent = Self("focalLength35mmEquivalent"), layerNames = Self("layerNames"), lensModel = Self("lensModel"), orientation = Self("orientation"), pixelCount = Self("pixelCount"), pixelHeight = Self("pixelHeight")
    public static let pixelWidth = Self("pixelWidth"), whiteBalance = Self("whiteBalance"), exifGPSVersion = Self("exifGPSVersion"), exifVersion = Self("exifVersion"), exposureMode = Self("exposureMode"), exposureProgram = Self("exposureProgram"), exposureTime = Self("exposureTime"), exposureTimeString = Self("exposureTimeString"), fNumber = Self("fNumber"), hasAlphaChannel = Self("hasAlphaChannel")
    public static let maximumAperture = Self("maximumAperture"), meteringMode = Self("meteringMode"), profileName = Self("profileName"), redEyeOn = Self("redEyeOn"), resolutionHeightDPI = Self("resolutionHeightDPI"), resolutionWidthDPI = Self("resolutionWidthDPI"), accountHandles = Self("accountHandles"), accountIdentifier = Self("accountIdentifier"), authorAddresses = Self("authorAddresses"), authorEmailAddresses = Self("authorEmailAddresses")
    public static let authorNames = Self("authorNames"), emailAddresses = Self("emailAddresses"), instantMessageAddresses = Self("instantMessageAddresses"), likelyJunk = Self("likelyJunk"), mailboxIdentifiers = Self("mailboxIdentifiers"), phoneNumbers = Self("phoneNumbers"), recipientAddresses = Self("recipientAddresses"), recipientEmailAddresses = Self("recipientEmailAddresses"), recipientNames = Self("recipientNames"), textContent = Self("textContent")
    public static let containerDisplayName = Self("containerDisplayName"), containerIdentifier = Self("containerIdentifier"), containerOrder = Self("containerOrder"), containerTitle = Self("containerTitle"), supportsNavigation = Self("supportsNavigation"), supportsPhoneCall = Self("supportsPhoneCall")
}
public struct SearchableItem: Sendable { public let item: CSSearchableItem }
public struct ScoredSearchableItem: Sendable { public var item: SearchableItem, score: Double; public init(item: SearchableItem, score: Double) { (self.item, self.score) = (item, score) } }
public struct SearchCount: Sendable { public var value: Int, header: String?; public init(value: Int, header: String? = nil) { (self.value, self.header) = (value, header) } }
public struct SearchStatistic: Sendable { public var name: String, value: Double, header: String?; public init(name: String, value: Double, header: String? = nil) { (self.name, self.value, self.header) = (name, value, header) } }
public struct SearchTextResult: Sendable { public var body: String, header: String?; public init(body: String, header: String? = nil) { (self.body, self.header) = (body, header) } }
public struct SearchResultsTable: Sendable {
    public var header: String?, columns: [Column], rows: [Row]
    public init(header: String? = nil, columns: [Column], rows: [Row]) { (self.header, self.columns, self.rows) = (header, columns, rows) }
    public struct Column: Sendable { public var name: String, type: ValueType; public init(name: String, type: ValueType) { (self.name, self.type) = (name, type) } }
    public struct Row: Sendable { public var values: [Value]; public init(values: [Value]) { self.values = values } }
    public enum Value: Sendable { case boolean(Bool), date(Date), double(Double), integer(Int), none, string(String) }
    public enum ValueType: Hashable, Sendable { case boolean, date, double, integer, string }
}

// MARK: Where it looks, and who helps

public struct CoreSpotlightSource: Sendable {
    public var fetchAttributes: [SearchableItemAttribute], maximumResultCount: Int?, searchableIndexDelegate: (any CSSearchableIndexDelegate)?
    public init(fetchAttributes: [SearchableItemAttribute] = []) { self.fetchAttributes = fetchAttributes }
    public init(searchableIndexDelegate: (any CSSearchableIndexDelegate)?, fetchAttributes: [SearchableItemAttribute] = []) { (self.searchableIndexDelegate, self.fetchAttributes) = (searchableIndexDelegate, fetchAttributes) }
}
public struct FileSource: Sendable { public var fetchAttributes: [SearchableItemAttribute], maximumResultCount: Int?, scopes: [URL] = []; public init(fetchAttributes: [SearchableItemAttribute] = []) { self.fetchAttributes = fetchAttributes } }
public struct SearchSource: Sendable {
    enum Way: Sendable { case index(CoreSpotlightSource), files(FileSource) }
    let way: Way
    public static var coreSpotlight: Self { coreSpotlight(CoreSpotlightSource()) }
    public static func coreSpotlight(_ s: CoreSpotlightSource) -> Self { Self(way: .index(s)) }
    public static var files: Self { files(FileSource()) }
    public static func files(_ s: FileSource) -> Self { Self(way: .files(s)) }
}
public struct ResolvedContact: Sendable {
    public var displayName: String, nameComponents: [PersonNameComponents] = [], names: [String] = [], emailAddresses: [String] = [], phoneNumbers: [String] = []
    public init(displayName: String) { self.displayName = displayName }
}
public protocol ContactResolver: Sendable { func userIdentity() -> ResolvedContact }
public enum SearchPipelineDataType: String, CaseIterable, Codable, Sendable { case items, scoredItems, groupedItems, text, count, statistic, table }
public struct SearchPipelineData: Sendable {
    public enum Payload: Sendable { case items([SearchableItem]), scoredItems([ScoredSearchableItem]), groupedItems([SearchableItemAttribute: [SearchableItem]]), text(String), count(Int), statistic(name: String, value: Double), table(SearchResultsTable) }
    public var payload: Payload
    public init(payload: Payload) { self.payload = payload }
    public static func items(_ all: [SearchableItem]) -> Self { Self(payload: .items(all)) }
    public static func scoredItems(_ all: [ScoredSearchableItem]) -> Self { Self(payload: .scoredItems(all)) }
    public static func groupedItems(_ all: [SearchableItemAttribute: [SearchableItem]]) -> Self { Self(payload: .groupedItems(all)) }
    public static func text(_ s: String) -> Self { Self(payload: .text(s)) }
    public static func count(_ n: Int) -> Self { Self(payload: .count(n)) }
    public static func statistic(name: String, value: Double) -> Self { Self(payload: .statistic(name: name, value: value)) }
    public static func table(_ t: SearchResultsTable) -> Self { Self(payload: .table(t)) }
}
/// A step of an app's own. What it says it takes it has to do itself.
public protocol CustomStage: Generable, Codable, Sendable {
    static var name: String { get }
    static var description: String { get }
    static var inputTypes: [SearchPipelineDataType] { get }
    static var outputType: SearchPipelineDataType { get }
    nonisolated(nonsending) func execute(items: [SearchableItem]) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(scoredItems: [ScoredSearchableItem]) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(text: String) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(count: Int) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(groupedItems: [SearchableItemAttribute: [SearchableItem]]) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(table: SearchResultsTable) async throws -> SearchPipelineData
    nonisolated(nonsending) func execute(statistic: String, value: Double) async throws -> SearchPipelineData
}
extension CustomStage {
    private func isMissing(_ what: String) -> Never { fatalError("\(Self.self) says that it takes \(what), and has no execute for them") }
    public nonisolated(nonsending) func execute(items: [SearchableItem]) async throws -> SearchPipelineData { isMissing("items") }
    public nonisolated(nonsending) func execute(scoredItems: [ScoredSearchableItem]) async throws -> SearchPipelineData { isMissing("scored items") }
    public nonisolated(nonsending) func execute(text: String) async throws -> SearchPipelineData { isMissing("texts") }
    public nonisolated(nonsending) func execute(count: Int) async throws -> SearchPipelineData { isMissing("counts") }
    public nonisolated(nonsending) func execute(groupedItems: [SearchableItemAttribute: [SearchableItem]]) async throws -> SearchPipelineData { isMissing("grouped items") }
    public nonisolated(nonsending) func execute(table: SearchResultsTable) async throws -> SearchPipelineData { isMissing("tables") }
    public nonisolated(nonsending) func execute(statistic: String, value: Double) async throws -> SearchPipelineData { isMissing("statistics") }
}

// MARK: The tool

public struct SpotlightSearchTool: Tool {
    public typealias Arguments = GeneratedContent
    public let configuration: Configuration
    public var name = "SpotlightSearchTool"
    public var description: String { "Searches what the app has in the index of the phone." }
    public var parameters: GenerationSchema { unready("SpotlightSearchTool.parameters") }
    public init(configuration: Configuration = Configuration(sources: [.coreSpotlight])) { self.configuration = configuration }
    public func call(arguments: GeneratedContent) async throws -> Prompt { unready("SpotlightSearchTool.call(arguments:)") }
    /// What was found for the model. It never looks for anything, so that whoever waits here goes on waiting.
    public var searchResults: some AsyncSequence<SearchReply, Never> { AsyncStream<SearchReply> { _ in } }

    public struct Configuration: Sendable {
        public var sources: [SearchSource], guide: Guide?, contactResolver: (any ContactResolver)?, customStages: [any CustomStage], maximumResponseSize: Int?
        public init(sources: [SearchSource] = [], guide: Guide? = nil, contactResolver: (any ContactResolver)? = nil, customStages: [any CustomStage] = [], maximumResponseSize: Int? = nil) { (self.sources, self.guide, self.contactResolver, self.customStages, self.maximumResponseSize) = (sources, guide, contactResolver, customStages, maximumResponseSize) }
    }
    public enum FormatLevel: Hashable, Sendable { case compact, structured }
    public enum GuidanceLevel: Sendable { case complete, dynamic(GuidanceProfile), focused(ContentDomain = .items) }
    public struct Guide: Sendable {
        public var level: GuidanceLevel, format: FormatLevel
        public init(level: GuidanceLevel = .complete, format: FormatLevel = .structured) { (self.level, self.format) = (level, format) }
        public static var complete: Self { Self() }
        public static func dynamic(_ p: GuidanceProfile) -> Self { Self(level: .dynamic(p)) }
        public static func focused(_ d: ContentDomain = .items) -> Self { Self(level: .focused(d)) }
    }
    public struct GuidanceProfile: Sendable {
        public var textMatch: Bool?, similarityMatch: Bool?, numericMatch: Bool?, dates: Bool?, people: Bool?, contentType: Bool?, attributes: [SearchableItemAttribute]?
        public init(textMatch: Bool? = nil, similarityMatch: Bool? = nil, numericMatch: Bool? = nil, dates: Bool? = nil, people: Bool? = nil, contentType: Bool? = nil, attributes: [SearchableItemAttribute]? = nil) { (self.textMatch, self.similarityMatch, self.numericMatch, self.dates, self.people, self.contentType, self.attributes) = (textMatch, similarityMatch, numericMatch, dates, people, contentType, attributes) }
    }
    /// What kind of things an app has, and where in them stands what one asks for
    public struct ContentDomain: Sendable {
        enum Kind: Sendable { case audio(Audio), calendar(Calendar), communications(Communications), documents(Documents), items(Items), visualMedia(VisualMedia) }
        let kind: Kind
        public struct Audio: Sendable { public var artist: [SearchableItemAttribute]?, album: [SearchableItemAttribute]?, transcription: [SearchableItemAttribute]?, date: [SearchableItemAttribute]?; public init(artist: [SearchableItemAttribute]? = nil, album: [SearchableItemAttribute]? = nil, transcription: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { (self.artist, self.album, self.transcription, self.date) = (artist, album, transcription, date) } }
        public struct Calendar: Sendable { public var organizer: [SearchableItemAttribute]?, attendees: [SearchableItemAttribute]?, location: [SearchableItemAttribute]?, date: [SearchableItemAttribute]?; public init(organizer: [SearchableItemAttribute]? = nil, attendees: [SearchableItemAttribute]? = nil, location: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { (self.organizer, self.attendees, self.location, self.date) = (organizer, attendees, location, date) } }
        public struct Communications: Sendable { public var authors: [SearchableItemAttribute]?, recipients: [SearchableItemAttribute]?, sent: [SearchableItemAttribute]?, received: [SearchableItemAttribute]?, topic: [SearchableItemAttribute]?; public init(authors: [SearchableItemAttribute]? = nil, recipients: [SearchableItemAttribute]? = nil, sent: [SearchableItemAttribute]? = nil, received: [SearchableItemAttribute]? = nil, topic: [SearchableItemAttribute]? = nil) { (self.authors, self.recipients, self.sent, self.received, self.topic) = (authors, recipients, sent, received, topic) } }
        public struct Documents: Sendable { public var authors: [SearchableItemAttribute]?, keywords: [SearchableItemAttribute]?, created: [SearchableItemAttribute]?, modified: [SearchableItemAttribute]?; public init(authors: [SearchableItemAttribute]? = nil, keywords: [SearchableItemAttribute]? = nil, created: [SearchableItemAttribute]? = nil, modified: [SearchableItemAttribute]? = nil) { (self.authors, self.keywords, self.created, self.modified) = (authors, keywords, created, modified) } }
        public struct Items: Sendable { public var title: [SearchableItemAttribute]?, text: [SearchableItemAttribute]?, created: [SearchableItemAttribute]?, modified: [SearchableItemAttribute]?; public init(title: [SearchableItemAttribute]? = nil, text: [SearchableItemAttribute]? = nil, created: [SearchableItemAttribute]? = nil, modified: [SearchableItemAttribute]? = nil) { (self.title, self.text, self.created, self.modified) = (title, text, created, modified) } }
        public struct VisualMedia: Sendable { public var people: [SearchableItemAttribute]?, description: [SearchableItemAttribute]?, location: [SearchableItemAttribute]?, date: [SearchableItemAttribute]?; public init(people: [SearchableItemAttribute]? = nil, description: [SearchableItemAttribute]? = nil, location: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { (self.people, self.description, self.location, self.date) = (people, description, location, date) } }
        public static var audio: Self { audio(Audio()) }
        public static func audio(_ c: Audio) -> Self { Self(kind: .audio(c)) }
        public static var calendar: Self { calendar(Calendar()) }
        public static func calendar(_ c: Calendar) -> Self { Self(kind: .calendar(c)) }
        public static var communications: Self { communications(Communications()) }
        public static func communications(_ c: Communications) -> Self { Self(kind: .communications(c)) }
        public static var documents: Self { documents(Documents()) }
        public static func documents(_ c: Documents) -> Self { Self(kind: .documents(c)) }
        public static var items: Self { items(Items()) }
        public static func items(_ c: Items) -> Self { Self(kind: .items(c)) }
        public static var visualMedia: Self { visualMedia(VisualMedia()) }
        public static func visualMedia(_ c: VisualMedia) -> Self { Self(kind: .visualMedia(c)) }
    }
    public struct SearchReply: Sendable {
        public enum Content: Sendable { case items([SearchableItem]), scoredItems([ScoredSearchableItem]), groupedItems([SearchableItemAttribute: [SearchableItem]]), text(SearchTextResult), count(SearchCount), statistic(SearchStatistic), table(SearchResultsTable) }
        public enum Status: Hashable, Sendable { case partial, complete }
        public struct QueryToken: Hashable, Sendable { let id: UUID }
        public struct StageToken: Hashable, Sendable { let id: UUID }
        public let content: Content, label: String?, status: Status, queryToken: QueryToken, stageToken: StageToken
    }
}
