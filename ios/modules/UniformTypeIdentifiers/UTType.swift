@_exported import Foundation

public struct UTTagClass: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let filenameExtension = Self(rawValue: "public.filename-extension"), mimeType = Self(rawValue: "public.mime-type")
}

/// A type of content: its name, what it is a kind of, and the endings and MIME types that say it. The first of each is the preferred one.
public struct UTType: Hashable, Codable, Sendable, CustomStringConvertible {
    public let identifier: String
    init(id: String) { identifier = id }
    public init(from d: any Decoder) throws { identifier = try d.singleValueContainer().decode(String.self) }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(identifier) }

    struct Known: Sendable { let id: String, kinds: [String], ends: [String], mimes: [String], name: String? }
    static let table: [Known] = {
        // identifier | kinds | endings | MIME types | name
        """
        public.item||||item
        public.content||||content
        public.data|public.item|||data
        public.directory|public.item|||folder
        public.folder|public.directory|||folder
        public.composite-content|public.content|||
        public.text|public.data public.content|||text
        public.plain-text|public.text|txt text|text/plain|text
        public.utf8-plain-text|public.plain-text||text/plain;charset=utf-8|text
        public.utf16-plain-text|public.plain-text||text/plain;charset=utf-16|text
        public.utf16-external-plain-text|public.plain-text|||text
        public.rtf|public.text|rtf|text/rtf|RTF
        com.apple.flat-rtfd|public.data public.composite-content|||RTFD document
        public.html|public.text|html htm shtml shtm|text/html|HTML text
        public.xml|public.text|xml|application/xml text/xml|XML text
        public.json|public.text|json|application/json|JSON
        public.yaml|public.text|yml yaml|application/x-yaml|YAML
        public.css|public.text|css|text/css|CSS
        net.daringfireball.markdown|public.utf8-plain-text|md markdown|text/markdown|Markdown document
        public.source-code|public.plain-text|||source code
        public.swift-source|public.source-code|swift||Swift source
        public.c-source|public.source-code|c||C source
        public.c-plus-plus-source|public.source-code|cp cpp c++ cc cxx||C++ source
        public.c-header|public.source-code|h||C header
        public.objective-c-source|public.source-code|m||Objective-C source
        public.script|public.source-code|||script
        public.shell-script|public.script|sh||shell script
        public.python-script|public.shell-script|py|text/x-python-script|Python script
        public.ruby-script|public.shell-script|rb rbw|text/x-ruby-script|Ruby script
        public.perl-script|public.shell-script|pl pm|text/x-perl-script|Perl script
        public.php-script|public.shell-script|php php3 php4 ph3 ph4 phtml|text/php text/x-php-script application/php|PHP script
        com.netscape.javascript-source|public.script public.executable|js jscript javascript mjs|text/javascript|JavaScript
        public.executable|public.data|||executable
        public.delimited-values-text|public.text|||delimited values
        public.comma-separated-values-text|public.delimited-values-text public.plain-text|csv|text/csv text/comma-separated-values|CSV text
        public.tab-separated-values-text|public.delimited-values-text public.plain-text|tsv|text/tab-separated-values|TSV text
        public.log|public.plain-text|log||log
        public.url|public.data|||URL
        public.file-url|public.url|||file URL
        public.image|public.data public.content|||image
        public.jpeg|public.image|jpeg jpg jpe|image/jpeg image/jpg|JPEG image
        public.png|public.image|png|image/png|PNG image
        public.tiff|public.image|tiff tif|image/tiff|TIFF image
        com.compuserve.gif|public.image|gif|image/gif|GIF image
        com.microsoft.bmp|public.image|bmp dib|image/bmp|Windows bitmap image
        com.microsoft.ico|public.image|ico|image/vnd.microsoft.icon|Windows icon image
        org.webmproject.webp|public.image|webp|image/webp|WebP Image
        public.heif-standard|public.image|||HEIF Image
        public.heic|public.heif-standard|heic|image/heic|HEIF Image
        public.avif|public.heif-standard|avif|image/avif|AVIF Image
        public.svg-image|public.image public.xml|svg svgz|image/svg+xml|SVG document
        public.camera-raw-image|public.image|||raw image
        com.adobe.pdf|public.data public.composite-content|pdf|application/pdf|PDF document
        public.audiovisual-content|public.data public.content|||audiovisual content
        public.movie|public.audiovisual-content|||movie
        public.video|public.movie|||video
        public.audio|public.audiovisual-content|||audio
        com.apple.quicktime-movie|public.movie|mov qt|video/quicktime|QuickTime movie
        public.mpeg-4|public.movie|mp4 mpg4|video/mp4 video/mp4v-es|MPEG-4 movie
        com.apple.m4v-video|public.mpeg-4|m4v|video/x-m4v|Apple MPEG-4 movie
        public.mpeg|public.movie|mpg mpeg mpe m75 m15|video/mpeg video/mpg video/x-mpeg video/x-mpg|MPEG movie
        public.avi|public.movie|avi vfw|video/avi video/msvideo video/x-msvideo|AVI movie
        org.webmproject.webm|public.movie|webm|video/webm audio/webm|WebM
        org.matroska.mkv|public.movie|mkv|video/x-matroska|Matroska Video File
        public.mp3|public.audio|mp3 mpga|audio/mpeg audio/mpeg3 audio/mpg audio/mp3 audio/x-mpeg audio/x-mpeg3 audio/x-mpg audio/x-mp3|MP3 audio
        public.mpeg-4-audio|public.audio|mp4 mpg4|audio/mp4 audio/mp4a-latm|MPEG-4 audio
        com.apple.m4a-audio|public.mpeg-4-audio|m4a|audio/x-m4a|Apple MPEG-4 audio
        com.microsoft.waveform-audio|public.audio|wav wave bwf|audio/vnd.wave audio/wav audio/wave audio/x-wav|Waveform audio
        public.aac-audio|public.audio|aac adts|audio/aac audio/x-aac|AAC audio
        public.aiff-audio|public.audio|aiff aif|audio/aiff audio/x-aiff|AIFF audio
        org.xiph.flac|public.audio|flac|audio/flac|FLAC audio
        org.xiph.ogg-audio|public.audio|ogg oga opus|audio/ogg|Ogg Audio
        public.archive|public.data|||archive
        public.zip-archive|public.archive|zip|application/zip application/x-zip-compressed|ZIP archive
        org.gnu.gnu-zip-archive|public.archive|gz gzip|application/x-gzip application/gzip|gzip compressed archive
        public.tar-archive|public.archive|tar|application/x-tar application/tar|tar archive
        public.font|public.data|||font
        public.truetype-ttf-font|public.font|ttf|font/ttf|TrueType font
        public.opentype-font|public.font|otf|font/otf|OpenType font
        com.apple.property-list|public.data|plist||property list
        public.database|public.data|||database
        public.contact|public.data|||contact
        public.vcard|public.text public.contact|vcf vcard|text/vcard text/directory text/x-vcard|vCard
        com.apple.web-internet-location|public.data public.url|webloc||web internet location
        org.openxmlformats.wordprocessingml.document|public.data public.composite-content|docx|application/vnd.openxmlformats-officedocument.wordprocessingml.document|Office Open XML word processing document
        org.openxmlformats.spreadsheetml.sheet|public.data public.content|xlsx|application/vnd.openxmlformats-officedocument.spreadsheetml.sheet|Office Open XML spreadsheet
        org.openxmlformats.presentationml.presentation|public.data public.composite-content|pptx|application/vnd.openxmlformats-officedocument.presentationml.presentation|Office Open XML presentation
        public.epub|public.data public.composite-content|epub|application/epub+zip|EPUB
        """.split(separator: "\n").map { line in
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.split(separator: " ").map(String.init) }
            return Known(id: f[0][0], kinds: f[1], ends: f[2], mimes: f[3], name: f[4].isEmpty ? nil : f[4].joined(separator: " "))
        }
    }()
    static let byID = Dictionary(uniqueKeysWithValues: table.map { ($0.id, $0) })
    static let hooked: Void = {
        NSItemProvider.typeOfFile = { UTType(filenameExtension: $0.pathExtension)?.identifier ?? "public.data" }
        NSItemProvider.conforms = { a, b in a == b || UTType(a).flatMap { a in UTType(b).map { a.conforms(to: $0) } } ?? false }
    }()
    var known: Known? { Self.byID[identifier] }

    /// A name for a tag that no known type says: it holds the tag and what it was asked to be a kind of.
    private static func made(_ tag: String, _ value: String, _ kind: UTType) -> UTType { UTType(id: "dyn.\(tag)=\(value)&\(kind.identifier)") }
    private var dynamic: (tag: String, value: String, kind: String)? {
        guard isDynamic, let equal = identifier.firstIndex(of: "="), let and = identifier.lastIndex(of: "&") else { return nil }
        return (String(identifier.dropFirst(4)[..<equal]), String(identifier[identifier.index(after: equal)..<and]), String(identifier[identifier.index(after: and)...]))
    }

    public init?(_ identifier: String) {
        guard Self.byID[identifier] != nil || identifier.hasPrefix("dyn.") && identifier.contains("=") else { return nil }
        self.identifier = identifier
    }
    public init?(filenameExtension: String, conformingTo kind: UTType = .data) {
        let ext = filenameExtension.lowercased()
        guard !ext.isEmpty else { return nil }
        self = Self.table.first { $0.ends.contains(ext) && UTType(id: $0.id).conforms(to: kind) }.map { UTType(id: $0.id) } ?? Self.made("ext", ext, kind)
    }
    public init?(mimeType: String, conformingTo kind: UTType = .data) {
        let mime = mimeType.lowercased()
        guard !mime.isEmpty else { return nil }
        self = Self.table.first { $0.mimes.contains(mime) && UTType(id: $0.id).conforms(to: kind) }.map { UTType(id: $0.id) } ?? Self.made("mime", mime, kind)
    }
    public init?(tag: String, tagClass: UTTagClass, conformingTo kind: UTType?) {
        if tagClass == .mimeType { self.init(mimeType: tag, conformingTo: kind ?? .data) } else { self.init(filenameExtension: tag, conformingTo: kind ?? .data) }
    }
    /// All that are known by it, or else the one that is made for it
    public static func types(tag: String, tagClass: UTTagClass, conformingTo kind: UTType?) -> [UTType] {
        let t = tag.lowercased(), all = table.filter { (tagClass == .mimeType ? $0.mimes : $0.ends).contains(t) }.map { UTType(id: $0.id) }.filter { kind.map($0.conforms) ?? true }
        return all.isEmpty ? UTType(tag: tag, tagClass: tagClass, conformingTo: kind).map { [$0] } ?? [] : all
    }
    public init(exportedAs id: String, conformingTo: UTType? = nil) { identifier = id }
    public init(importedAs id: String, conformingTo: UTType? = nil) { identifier = id }

    public var supertypes: Set<UTType> {
        let own = known?.kinds ?? dynamic.map { [$0.kind] } ?? []
        return own.reduce(into: []) { $0.insert(UTType(id: $1)); $0.formUnion(UTType(id: $1).supertypes) }
    }
    public func conforms(to other: UTType) -> Bool { self == other || supertypes.contains(other) }
    public func isSubtype(of other: UTType) -> Bool { self != other && conforms(to: other) }
    public func isSupertype(of other: UTType) -> Bool { other.isSubtype(of: self) }
    public var isDynamic: Bool { identifier.hasPrefix("dyn.") }
    public var isDeclared: Bool { known != nil }
    public var isPublic: Bool { identifier.hasPrefix("public.") }
    public var preferredFilenameExtension: String? { known?.ends.first ?? dynamic.flatMap { $0.tag == "ext" ? $0.value : nil } }
    public var preferredMIMEType: String? { known?.mimes.first ?? dynamic.flatMap { $0.tag == "mime" ? $0.value : nil } }
    public var tags: [UTTagClass: [String]] {
        var out: [UTTagClass: [String]] = [:]
        if let known { if !known.ends.isEmpty { out[.filenameExtension] = known.ends }; if !known.mimes.isEmpty { out[.mimeType] = known.mimes } }
        if let dynamic { out[dynamic.tag == "ext" ? .filenameExtension : .mimeType] = [dynamic.value] }
        return out
    }
    public var localizedDescription: String? { known?.name }
    public var description: String { identifier }

    public static let item = Self(id: "public.item"), content = Self(id: "public.content"), data = Self(id: "public.data"), directory = Self(id: "public.directory"), folder = Self(id: "public.folder")
    public static let text = Self(id: "public.text"), plainText = Self(id: "public.plain-text"), utf8PlainText = Self(id: "public.utf8-plain-text"), utf16PlainText = Self(id: "public.utf16-plain-text")
    public static let rtf = Self(id: "public.rtf"), flatRTFD = Self(id: "com.apple.flat-rtfd"), rtfd = Self(id: "com.apple.rtfd"), webArchive = Self(id: "com.apple.webarchive"), html = Self(id: "public.html"), xml = Self(id: "public.xml"), json = Self(id: "public.json"), yaml = Self(id: "public.yaml")
    public static let sourceCode = Self(id: "public.source-code"), swiftSource = Self(id: "public.swift-source"), javaScript = Self(id: "com.netscape.javascript-source"), shellScript = Self(id: "public.shell-script"), pythonScript = Self(id: "public.python-script")
    public static let delimitedText = Self(id: "public.delimited-values-text"), commaSeparatedText = Self(id: "public.comma-separated-values-text"), tabSeparatedText = Self(id: "public.tab-separated-values-text"), log = Self(id: "public.log")
    public static let url = Self(id: "public.url"), fileURL = Self(id: "public.file-url")
    public static let image = Self(id: "public.image"), jpeg = Self(id: "public.jpeg"), png = Self(id: "public.png"), tiff = Self(id: "public.tiff"), gif = Self(id: "com.compuserve.gif"), bmp = Self(id: "com.microsoft.bmp"), ico = Self(id: "com.microsoft.ico")
    public static let webP = Self(id: "org.webmproject.webp"), heic = Self(id: "public.heic"), heif = Self(id: "public.heif-standard"), svg = Self(id: "public.svg-image"), rawImage = Self(id: "public.camera-raw-image"), pdf = Self(id: "com.adobe.pdf")
    public static let audiovisualContent = Self(id: "public.audiovisual-content"), movie = Self(id: "public.movie"), video = Self(id: "public.video"), audio = Self(id: "public.audio"), quickTimeMovie = Self(id: "com.apple.quicktime-movie")
    public static let mpeg4Movie = Self(id: "public.mpeg-4"), mpeg = Self(id: "public.mpeg"), avi = Self(id: "public.avi"), mp3 = Self(id: "public.mp3"), mpeg4Audio = Self(id: "public.mpeg-4-audio"), wav = Self(id: "com.microsoft.waveform-audio"), aiff = Self(id: "public.aiff-audio")
    public static let archive = Self(id: "public.archive"), zip = Self(id: "public.zip-archive"), gzip = Self(id: "org.gnu.gnu-zip-archive"), font = Self(id: "public.font"), propertyList = Self(id: "com.apple.property-list"), executable = Self(id: "public.executable"), database = Self(id: "public.database"), vCard = Self(id: "public.vcard")
}

extension NSItemProvider {
    public func hasItemConforming(to type: UTType) -> Bool { _ = UTType.hooked; return hasItemConformingToTypeIdentifier(type.identifier) }
    public var registeredContentTypes: [UTType] { registeredContentTypes(conformingTo: nil) }
}
extension URLResourceValues {
    public var contentType: UTType? { isDirectory == true ? .folder : name.map { UTType(filenameExtension: ($0 as NSString).pathExtension) ?? .data } }
}
extension UTType {
    /// What the name of a file of this type still needs. A type without an ending of its own takes that of the one it conforms to, and a name that ends as that one does needs nothing.
    fileprivate func wanted(after ending: String) -> String? {
        var types = [self]
        while !types.isEmpty {
            if let t = types.first(where: { $0.preferredFilenameExtension != nil }) { return UTType(filenameExtension: ending).map { $0.conforms(to: self) || $0 == t } == true ? nil : t.preferredFilenameExtension }
            types = types.flatMap { ($0.known?.kinds ?? []).map { UTType(id: $0) } }
        }
        return nil
    }
}
extension URL {
    public func appendingPathExtension(for type: UTType) -> URL { type.wanted(after: pathExtension).map { appendingPathExtension($0) } ?? self }
    public func appendingPathComponent(_ name: String, conformingTo type: UTType) -> URL { appendingPathComponent((name as NSString).appendingPathExtension(for: type), isDirectory: type.conforms(to: .directory)) }
}
extension NSString {
    public func appendingPathExtension(for type: UTType) -> String { type.wanted(after: pathExtension).flatMap { appendingPathExtension($0) } ?? self as String }
    public func appendingPathComponent(_ name: String, conformingTo type: UTType) -> String { (appendingPathComponent(name) as NSString).appendingPathExtension(for: type) }
}
/// To be called once by whoever starts an app: the item providers learn the types.
public func startTypes() { _ = UTType.hooked }

extension NSItemProvider {
    public func registeredContentTypes(conformingTo t: UTType?) -> [UTType] { _ = UTType.hooked; return registeredTypeIdentifiers.compactMap { UTType($0) }.filter { t == nil || $0.conforms(to: t!) } }
    public func registerDataRepresentation(for t: UTType, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?) { registerDataRepresentation(forTypeIdentifier: t.identifier, visibility: visibility, loadHandler: loadHandler) }
    @discardableResult public func loadDataRepresentation(for t: UTType, completionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress { loadDataRepresentation(forTypeIdentifier: t.identifier, completionHandler: done) }
    /// The third word is whether the file is the original, opened in its place.
    @discardableResult public func loadFileRepresentation(for t: UTType, openInPlace: Bool = false, completionHandler done: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress {
        openInPlace ? loadInPlaceFileRepresentation(forTypeIdentifier: t.identifier, completionHandler: done) : loadFileRepresentation(forTypeIdentifier: t.identifier) { done($0, false, $1) }
    }
}
