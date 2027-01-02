@_exported import Foundation
@_spi(Modules) import Foundation

public struct UTTagClass: Hashable, RawRepresentable, Codable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public let rawValue: String
    public var description: String { rawValue }
    public var debugDescription: String { rawValue }
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let filenameExtension = Self(rawValue: "public.filename-extension"), mimeType = Self(rawValue: "public.mime-type")
}

/// A type of content: its name, what it is a kind of, and the endings and MIME types that say it. The first of each is the preferred one.
public struct UTType: Hashable, Codable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public let identifier: String
    init(id: String) { identifier = id }
    public init(from d: any Decoder) throws { identifier = try d.singleValueContainer().decode(String.self) }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(identifier) }

    struct Known: Sendable { let id: String, kinds: [String], ends: [String], mimes: [String], name: String? }
    /// What the app itself declares, in its Info.plist
    private static let declared: [Known] = ["UTExportedTypeDeclarations", "UTImportedTypeDeclarations"].flatMap { Bundle.main.infoDictionary?[$0] as? [[String: Any]] ?? [] }.compactMap { one in
        func all(_ x: Any?) -> [String] { x as? [String] ?? (x as? String).map { [$0] } ?? [] }
        let tags = one["UTTypeTagSpecification"] as? [String: Any]
        return (one["UTTypeIdentifier"] as? String).map { Known(id: $0, kinds: all(one["UTTypeConformsTo"]), ends: all(tags?["public.filename-extension"]).map { $0.lowercased() }, mimes: all(tags?["public.mime-type"]).map { $0.lowercased() }, name: one["UTTypeDescription"] as? String) }
    }
    static let table: [Known] = {
        // identifier | kinds | endings | MIME types | name: as `UTType` answers on a Mac, where the types that only Xcode and the Mac's
        // own apps declare are left out.
        """
        public.item||||item
        public.content||||content
        public.composite-content|public.content|||content
        public.disk-image|public.archive|||disk image
        public.data|public.item|||data
        public.directory|public.item|||directory
        com.apple.resolvable||||resolvable
        public.symlink|com.apple.resolvable public.item|||symbolic link
        public.executable||||executable
        com.apple.mount-point|com.apple.resolvable public.item|||mount point
        com.apple.alias-file|com.apple.resolvable public.data|||alias
        com.apple.bookmark|com.apple.resolvable public.data|||bookmark
        public.url|public.data|||URL
        public.file-url|public.url|||file URL
        public.text|public.content public.data|||text
        public.plain-text|public.text|txt text|text/plain|text
        public.utf8-plain-text|public.plain-text||text/plain;charset=utf-8 text/plain;charset="utf-8"|text
        public.utf16-external-plain-text|public.plain-text|||text
        public.utf16-plain-text|public.plain-text||text/plain;charset=utf-16 text/plain;charset="utf-16"|text
        public.delimited-values-text|public.text|||delimited text values
        public.comma-separated-values-text|public.delimited-values-text public.plain-text|csv|text/csv text/comma-separated-values|comma-separated values
        public.tab-separated-values-text|public.delimited-values-text public.plain-text|tsv|text/tab-separated-values|tab-separated values
        public.utf8-tab-separated-values-text|public.tab-separated-values-text public.utf8-plain-text|||tab-separated values
        public.rtf|public.text|rtf|text/rtf|rich text (RTF)
        public.html|public.text|html htm shtml shtm|text/html|HTML text
        public.xml|public.text|xml|application/xml text/xml|XML text
        public.yaml|public.text|yml yaml|application/x-yaml|YAML
        public.css|public.text|css|text/css|CSS
        public.source-code|public.plain-text|||source code
        public.assembly-source|public.source-code|s||assembly source code
        public.c-source|public.source-code|c||C source code
        public.objective-c-source|public.source-code|m||Objective-C source code
        public.swift-source|public.source-code|swift||Swift Source Code
        public.c-plus-plus-source|public.source-code|cp cpp c++ cc cxx||C++ source code
        public.objective-c-plus-plus-source|public.source-code|mm||Objective-C++ source code
        public.c-header|public.source-code|h||C header code
        public.c-plus-plus-header|public.source-code|hh hp hpp hxx h++ ipp||C++ header code
        public.script|public.source-code|||script
        com.apple.applescript.text|public.script|applescript||AppleScript text
        com.apple.applescript.script|public.script|scpt||AppleScript
        com.apple.applescript.script-bundle|com.apple.bundle com.apple.package|scptd||Script bundle
        com.netscape.javascript-source|public.executable public.script|js jscript javascript mjs|text/javascript|JavaScript
        public.shell-script|public.script|sh||shell script
        public.perl-script|public.shell-script|pl pm|text/x-perl-script|Perl script
        public.python-script|public.shell-script|py|text/x-python-script|Python script
        public.ruby-script|public.shell-script|rb rbw|text/x-ruby-script|Ruby script
        public.php-script|public.shell-script|php php3 php4 ph3 ph4 phtml|text/php text/x-php-script application/php|PHP script
        public.make-source|public.script|make mak gmk mk||Makefile
        public.json|public.text|json|application/json|JSON
        com.apple.property-list|public.data|plist||property list
        com.apple.xml-property-list|com.apple.property-list public.xml|plist||XML property list
        com.apple.binary-property-list|com.apple.property-list|plist||binary property list
        com.adobe.pdf|public.composite-content public.data|pdf|application/pdf|PDF document
        com.apple.rtfd|com.apple.package public.composite-content|rtfd||rich text with attachments (RTFD)
        com.apple.flat-rtfd|public.composite-content public.data|||rich text with attachments (RTFD) data
        com.apple.webarchive|public.composite-content public.data|webarchive|application/x-webarchive|web archive
        public.image|public.content public.data|||image
        public.jpeg|public.image|jpeg jpg jpe|image/jpeg image/jpg|JPEG image
        public.tiff|public.image|tiff tif|image/tiff|TIFF image
        com.compuserve.gif|public.image|gif|image/gif|GIF image
        public.png|public.image|png|image/png|PNG image
        com.apple.icns|public.image|icns||Apple icon image
        com.microsoft.bmp|public.image|bmp dib|image/bmp|Windows BMP image
        com.microsoft.ico|public.image|ico|image/vnd.microsoft.icon|Windows icon image
        public.camera-raw-image|public.image|||camera raw image
        public.svg-image|public.image public.xml|svg svgz|image/svg+xml|SVG image
        com.apple.live-photo||||Live Photo
        public.heif|public.heif-standard|heif hif|image/heif|HEIF Image
        public.heic|public.heif-standard|heic|image/heic|HEIF Image
        public.heics|public.heif-standard|heics|image/heic-sequence|HEIF Image Sequence
        org.webmproject.webp|public.image|webp|image/webp|WebP Image
        com.ilm.openexr-image|public.image|exr||OpenEXR image
        com.adobe.raw-image|public.camera-raw-image|dng|image/x-adobe-dng|Adobe raw image
        public.jpeg-xl|public.image|jxl|image/jxl|JPEG XL
        public.3d-content|public.content|||3D Content
        com.pixar.universal-scene-description|public.3d-content public.data|usd||Universal Scene Description
        com.pixar.universal-scene-description-mobile|com.pixar.universal-scene-description|usdz|model/vnd.usdz+zip|Universal Scene Description Package
        com.apple.reality|public.data|reality|model/vnd.reality|Reality File
        com.apple.scenekit.scene|public.3d-content public.data|scn scnz||SceneKit serialized format
        com.apple.arobject|public.data|arobject||AR Reference Object
        public.audiovisual-content|public.content public.data|||Audiovisual Content
        public.movie|public.audiovisual-content|||movie
        public.video|public.movie|||video
        public.audio|public.audiovisual-content|||Audio
        com.apple.quicktime-movie|public.movie|mov qt|video/quicktime|QuickTime movie
        public.mpeg|public.movie|mpg mpeg mpe m75 m15|video/mpeg video/mpg video/x-mpeg video/x-mpg|MPEG movie
        public.mpeg-2-video|public.video|m2v|video/mpeg2 video/mpeg2-video|MPEG-2 video
        public.mpeg-2-transport-stream|public.movie|ts||MPEG-2 Transport Stream
        public.mp3|public.audio|mp3 mpga|audio/mpeg audio/mpeg3 audio/mpg audio/mp3 audio/x-mpeg audio/x-mpeg3 audio/x-mpg audio/x-mp3|MP3 audio
        public.mpeg-4|public.movie|mp4 mpg4|video/mp4 video/mp4v-es|MPEG-4 movie
        public.mpeg-4-audio|public.audio|mp4 mpg4|audio/mp4 audio/mp4a-latm|MPEG-4 audio
        com.apple.protected-mpeg-4-audio|public.audio|m4p||protected MPEG-4 audio
        com.apple.protected-mpeg-4-video|com.apple.m4v-video|||protected MPEG-4 movie
        public.avi|public.movie|avi vfw|video/avi video/msvideo video/x-msvideo|AVI movie
        public.aiff-audio|public.aifc-audio|aiff aif|audio/aiff audio/x-aiff|AIFF audio
        com.microsoft.waveform-audio|public.audio|wav wave bwf|audio/vnd.wave audio/wav audio/wave audio/x-wav|Waveform audio
        public.midi-audio|public.audio|midi mid smf kar|audio/midi audio/x-midi|MIDI audio
        public.playlist||||playlist
        public.m3u-playlist|public.plain-text public.playlist|m3u m3u8|audio/mpegurl application/vnd.apple.mpegurl audio/x-mpegurl|M3U Playlist
        public.folder|public.directory|||folder
        public.volume|public.folder|||volume
        com.apple.package|public.directory|||Package
        com.apple.bundle|public.directory|||bundle
        com.apple.plugin|com.apple.bundle com.apple.package|plugin||plug-in
        com.apple.metadata-importer|com.apple.plugin|mdimporter||Spotlight importer
        com.apple.quicklook-generator|com.apple.plugin|qlgenerator||QuickLook preview generator
        com.apple.xpc-service|com.apple.bundle com.apple.package|xpc||XPC Service
        com.apple.framework|com.apple.bundle|framework||framework
        com.apple.application|public.executable|||application
        com.apple.application-file|com.apple.application public.data|app||application
        com.apple.application-bundle|com.apple.application com.apple.localizable-name-bundle com.apple.package|app||application
        com.apple.application-and-system-extension|com.apple.xpc-service|appex||Application and System Extension
        public.unix-executable|com.apple.application-icon public.data public.executable|||Unix executable
        com.microsoft.windows-executable|public.data public.executable|exe|application/x-msdownload|Microsoft Windows application
        com.apple.systempreference.prefpane|com.apple.bundle com.apple.package|prefpane||System Preference pane
        public.archive||||file archive
        org.gnu.gnu-zip-archive|public.archive public.data|gz gzip|application/x-gzip application/gzip|GZip archive
        public.bzip2-archive|public.archive public.data|bz2 bz|application/x-bzip2 application/x-bzip application/bzip2 application/bzip application/x-bz2|Bzip2 archive
        public.zip-archive|com.pkware.zip-archive|zip|application/zip application/x-zip-compressed|Zip archive
        com.apple.archive|public.archive public.data|aar yaa||Apple Archive
        public.tar-archive|org.gnu.gnu-tar-archive|tar|application/x-tar application/tar|tar archive
        public.spreadsheet||||Spreadsheet
        public.presentation||||presentation
        public.database||||database
        public.message||||message
        public.contact||||contact information
        public.vcard|public.contact public.text|vcf vcard|text/vcard text/directory text/x-vcard|electronic business card
        public.to-do-item||||to-do item
        public.calendar-event||||calendar event
        public.email-message|public.message|||email message
        com.apple.internet-location|public.data public.stored-url|||internet location
        com.microsoft.internet-shortcut|public.data public.stored-url|url||Windows Internet shortcut
        public.font|public.data|||font
        public.bookmark||||Bookmark
        com.rsa.pkcs-12|public.data|p12 pfx|application/x-pkcs12|personal information exchange (PKCS#12)
        public.x509-certificate|public.data|cer der crt pem|application/x-x509-ca-cert|certificate (X.509)
        org.idpf.epub-container|public.composite-content public.data|epub|application/epub+zip|EPUB publication
        public.log|public.item|||Log file
        com.apple.haptics.ahap|public.haptics-content public.json|ahap||Apple Haptics Audio Pattern
        public.geojson|public.json|geojson|application/geo+json|GeoJSON
        com.apple.linkpresentation.metadata|public.data|||Link Presentation URL Metadata
        public.truetype-ttf-font|public.truetype-font|ttf|font/ttf|TrueType® OpenType® font
        public.opentype-font|public.font|otf|font/otf|PostScript® OpenType® font
        com.apple.web-internet-location|com.apple.internet-location|webloc||web internet location
        org.openxmlformats.wordprocessingml.document|org.openxmlformats.openxml public.composite-content|docx|application/vnd.openxmlformats-officedocument.wordprocessingml.document|Office Open XML word processing document
        org.openxmlformats.spreadsheetml.sheet|org.openxmlformats.openxml public.composite-content public.spreadsheet|xlsx|application/vnd.openxmlformats-officedocument.spreadsheetml.sheet|Office Open XML spreadsheet
        org.openxmlformats.presentationml.presentation|org.openxmlformats.openxml public.composite-content public.presentation|pptx|application/vnd.openxmlformats-officedocument.presentationml.presentation|Office Open XML presentation
        net.daringfireball.markdown|public.utf8-plain-text|md markdown|text/markdown|Markdown
        public.patch-file|public.plain-text|patch diff||Patch File
        com.microsoft.word.doc|public.composite-content public.data|doc|application/msword|Microsoft Word 97-2004 document
        com.microsoft.excel.xls|public.composite-content public.data public.spreadsheet|xls|application/vnd.ms-excel application/msexcel|Microsoft Excel 97-2004 worksheet
        com.microsoft.powerpoint.ppt|public.composite-content public.data public.presentation|ppt|application/vnd.ms-powerpoint application/mspowerpoint|Microsoft PowerPoint 97-2004 presentation
        com.apple.iwork.pages.sffpages|public.composite-content public.data|pages|application/x-iwork-pages-sffpages|Pages Document
        com.apple.iwork.pages.pages|com.apple.package public.composite-content|pages||Pages Document
        com.apple.iwork.numbers.sffnumbers|public.composite-content public.data public.spreadsheet|numbers|application/x-iwork-numbers-sffnumbers|Numbers Spreadsheet
        com.apple.iwork.numbers.numbers|com.apple.package public.composite-content public.spreadsheet|numbers||Numbers Spreadsheet
        com.apple.iwork.keynote.sffkey|public.composite-content public.data public.presentation|key|application/x-iwork-keynote-sffkey|Keynote Presentation
        com.apple.iwork.keynote.key|com.apple.package public.composite-content public.presentation|key||Keynote Presentation
        public.3gpp|public.movie|3gp 3gpp sdv|video/3gpp audio/3gpp|3GPP movie
        public.3gpp2|public.movie|3g2 3gp2|video/3gpp2 audio/3gpp2|3GPP2 movie
        com.apple.m4a-audio|public.mpeg-4-audio|m4a|audio/x-m4a|Apple MPEG-4 audio
        com.apple.m4v-video|public.mpeg-4|m4v|video/x-m4v|Apple MPEG-4 movie
        com.apple.coreaudio-format|public.audio|caf||Apple CoreAudio format
        org.xiph.flac|public.audio|flac|audio/flac|FLAC audio
        public.aac-audio|public.audio|aac adts|audio/aac audio/x-aac|AAC audio
        com.adobe.photoshop-image|public.image|psd|image/vnd.adobe.photoshop image/photoshop image/x-photoshop image/psd application/photoshop|Adobe Photoshop document
        public.heif-standard|public.image|||HEIF Image
        public.avif|public.heif-standard|avif|image/avif|AV1 Image File Format
        com.adobe.postscript|public.composite-content public.data|ps|application/postscript|PostScript®
        public.opentype-collection-font|public.opentype-font|otc||PostScript® OpenType® collection font
        public.truetype-collection-font|public.truetype-font|ttc||TrueType® collection font
        org.webmproject.webm|public.movie|webm|video/webm audio/webm|WebM Media
        com.adobe.encapsulated-postscript|com.adobe.postscript|eps||Encapsulated PostScript®
        org.gnu.gnu-zip-tar-archive|org.gnu.gnu-zip-archive|tgz||gzip tar archive
        org.tukaani.xz-archive|public.archive public.data|xz|application/x-xz|xz compressed archive
        org.7-zip.7-zip-archive|public.archive public.data|7z|application/x-7z-compressed|7-Zip archive
        public.toml|public.text|cfg config toml||TOML/Configuration file
        public.ada-source|public.source-code|ada adb ads||Ada source code
        com.sun.java-source|public.source-code|java jav||Java source code
        public.aifc-audio|public.audio|aifc||AIFF-C audio
        public.ulaw-audio|public.audio|ul ulw ulaw||µLaw audio
        org.oasis-open.opendocument.text|org.oasis-open.opendocument public.composite-content|odt|application/vnd.oasis.opendocument.text|OpenDocument text
        org.oasis-open.opendocument.spreadsheet|org.oasis-open.opendocument public.composite-content public.spreadsheet|ods|application/vnd.oasis.opendocument.spreadsheet|OpenDocument spreadsheet
        com.apple.ical.ics|public.calendar-event public.text|ics|text/calendar|ICS File
        com.apple.xcode.strings-text|public.text|strings||Localizable Strings
        com.apple.rez-source|public.source-code|r||Rez source code
        com.apple.log|public.log public.plain-text|log||text
        org.xiph.ogg-audio|public.audio|ogg oga opus|audio/ogg|Ogg Audio
        com.adobe.flash.video|public.movie|flv f4v f4p f4a f4b|video/x-flv|Flash video
        com.adobe.illustrator.ai-image|public.image|ai||Adobe Illustrator document
        com.apple.application-icon||||Application Icon
        com.apple.disk-image-udif|com.apple.disk-image public.data public.disk-image|dmg udif img|application/x-apple-diskimage|Disk Image
        com.apple.ical.vcs|public.calendar-event public.text|vcs vcal|text/x-vcalendar|VCS File
        com.apple.installer-package-archive|public.archive public.data|pkg mpkg||Installer package archive
        com.apple.installer-package|com.apple.bundle com.apple.package|pkg||Installer package
        com.apple.localizable-name-bundle|com.apple.bundle|||bundle
        com.apple.mach-o-dylib|com.apple.mach-o-binary public.unix-executable|dylib||Mach-O dynamic library
        com.apple.mobileconfig|public.xml|mobileconfig mobile|application/x-apple-aspen-config|Mobile configuration
        com.apple.mobileprovision|public.data|mobileprovision|application/x-apple-aspen-mobileprovision|mobile provision
        com.apple.mpeg-4-ringtone|public.mpeg-4-audio|m4r|audio/x-m4r|Ringtone
        com.apple.pict|public.image|pict pct pic|image/pict image/x-pict image/x-macpict|QuickDraw picture
        com.autodesk.mac.fbx|public.3d-content public.data|fbx||FBX File
        com.canon.cr2-raw-image|public.camera-raw-image|cr2|image/x-canon-cr2|Canon CR2 raw image
        com.canon.cr3-raw-image|public.camera-raw-image|cr3|image/x-canon-cr3|Canon CR3 raw image
        com.fuji.raw-image|public.camera-raw-image|raf|image/x-fuji-raf|Fuji raw image
        com.microsoft.ini|public.text|ini||MS Windows initialization file
        com.microsoft.typescript|public.script|ts tsx||script
        com.microsoft.windows-dynamic-link-library|public.data public.executable|dll|application/x-msdownload|Microsoft dynamic link library
        com.microsoft.windows-media-wma|com.microsoft.advanced-systems-format public.audio|wma|video/x-ms-wma|Windows media audio
        com.microsoft.windows-media-wmv|com.microsoft.advanced-systems-format public.movie|wmv|video/x-ms-wmv|Windows media
        com.nikon.raw-image|public.camera-raw-image|nef|image/x-nikon-nef|Nikon raw image
        com.olympus.raw-image|public.camera-raw-image|orf ori|image/x-olympus-orf|Olympus raw image
        com.panasonic.rw2-raw-image|public.camera-raw-image|rw2|image/x-panasonic-rw2|Panasonic raw 2 image
        com.pentax.raw-image|public.camera-raw-image|pef|image/x-pentax-pef|Pentax raw image
        com.pixar.universal-scene-description-binary|com.pixar.universal-scene-description|usdc||Universal Scene Description
        com.pixar.universal-scene-description-utf8|com.pixar.universal-scene-description public.utf8-plain-text|usda||Universal Scene Description
        com.pkware.zip-archive|public.archive public.data|||PKZip archive
        com.real.realmedia|public.movie|rm|application/vnd.rn-realmedia|RealMedia
        com.sony.arw-raw-image|public.camera-raw-image|arw|image/x-sony-arw|Sony ARW raw image
        com.soundblaster.soundfont|public.audio|sf2||SoundFont audio
        com.sun.java-archive|public.executable public.zip-archive|jar|application/java-archive|Java archive
        com.sun.java-class|public.data public.executable|class||Java class
        com.sun.web-application-archive|com.sun.java-archive|war||web application archive
        com.topografix.gpx|public.xml|gpx||GPS Exchange
        com.truevision.tga-image|public.image|tga|image/targa image/tga application/tga|TGA image
        org.3gpp.adaptive-multi-rate-audio|public.audio|amr|audio/amr|Adaptive Multi-rate audio
        org.blenderfoundation.blender.file|public.data|blend||Blender File
        org.gnu.gnu-tar-archive|public.archive public.data|gtar|application/x-gtar|GNU tar archive
        org.ietf.mhtml|public.content public.data|mht mhtml|multipart/related application/x-mimearchive|MIME HTML document
        org.iso.sql|public.source-code|sql||SQL Source
        org.khronos.collada.digital-asset-exchange|public.3d-content public.audiovisual-content public.xml|dae||Digital Asset Exchange (DAE)
        org.khronos.glb|public.3d-content public.data|glb|model/gltf-binary|GL Transmission Format - Binary
        org.khronos.glsl.fragment-shader|org.khronos.glsl-source public.source-code|fs fsh frag fragsh fragment||OpenGL Fragment Shader Source
        org.khronos.gltf|public.3d-content public.json|gltf|model/gltf+json|GL Transmission Format - JSON
        org.oasis-open.opendocument|public.data|||OpenDocument
        org.oasis-open.opendocument.graphics|org.oasis-open.opendocument public.composite-content|odg|application/vnd.oasis.opendocument.graphics|OpenDocument graphics
        org.oasis-open.opendocument.presentation|org.oasis-open.opendocument public.composite-content public.presentation|odp|application/vnd.oasis.opendocument.presentation|OpenDocument presentation
        org.openxmlformats.openxml|public.data|||Office Open XML
        org.openxmlformats.presentationml.presentation.macroenabled|org.openxmlformats.openxml public.composite-content public.executable public.presentation|pptm|application/vnd.ms-powerpoint.presentation.macroenabled.12|Office Open XML presentation (macros enabled)
        org.openxmlformats.presentationml.template|org.openxmlformats.openxml public.composite-content public.presentation|potx|application/vnd.openxmlformats-officedocument.presentationml.template|Office Open XML presentation template
        org.openxmlformats.spreadsheetml.sheet.macroenabled|org.openxmlformats.openxml public.composite-content public.executable public.spreadsheet|xlsm|application/vnd.ms-excel.sheet.macroenabled.12|Office Open XML spreadsheet (macros enabled)
        org.openxmlformats.spreadsheetml.template|org.openxmlformats.openxml public.composite-content public.spreadsheet|xltx|application/vnd.openxmlformats-officedocument.spreadsheetml.template|Office Open XML spreadsheet template
        org.openxmlformats.wordprocessingml.document.macroenabled|org.openxmlformats.openxml public.composite-content public.executable|docm|application/vnd.ms-word.document.macroenabled.12|Office Open XML word processing document (macros enabled)
        org.openxmlformats.wordprocessingml.template|org.openxmlformats.openxml public.composite-content|dotx|application/vnd.openxmlformats-officedocument.wordprocessingml.template|Office Open XML word processing template
        org.w3.webvtt|public.text|vtt|text/vtt|WebVTT Format
        public.android-app-package|public.zip-archive|apk||Android Application Package
        public.au-audio|public.audio|au snd|audio/basic|AU audio
        public.avchd-mpeg-2-transport-stream|public.mpeg-2-transport-stream|mts m2ts||AVCHD MPEG-2 Transport Stream
        public.cpio-archive|public.archive public.data|cpio pax||CPIO archive
        public.csh-script|public.shell-script|csh||C Shell script
        public.fortran-90-source|public.fortran-source|f90||Fortran source code
        public.fortran-95-source|public.fortran-source|f95||Fortran source code
        public.fortran-source|public.source-code|f for||Fortran source code
        public.geometry-definition-format|public.3d-content public.text|obj|model/obj|Geometry Definition File Format
        public.haptics-content||||Haptics content
        public.iso-image|com.apple.disk-image public.data public.disk-image|iso||ISO Disk Image
        public.jpeg-2000|public.image|jp2 jpf jpx j2k j2c|image/jp2|JPEG 2000 image
        public.ksh-script|public.shell-script|ksh||Korn Shell script
        public.module-map|public.source-code|modulemap||Module Map
        public.nasm-assembly-source|public.source-code|nasm||NASM Assembly Source
        public.ndjson|public.text|ndjson|application/x-ndjson|NDJSON
        public.object-code|public.data public.executable|o||object code
        public.pascal-source|public.source-code|pas||Pascal source code
        public.pls-playlist|public.playlist public.text|pls|audio/x-scpls|PLS Playlist
        public.polygon-file-format|public.3d-content public.data|ply||Polygon File Format
        public.python-bytecode|public.data public.executable|pyc||Python Bytecode
        public.radiance|public.image|pic hdr||Radiance
        public.standard-tesselated-geometry-format|public.3d-content public.data|stl||Standard Tesselated Geometry File Format
        public.stored-url||||
        public.swift-interface|public.swift-source|swiftinterface||Swift Interface
        public.truetype-font|public.font|||TrueType® font
        public.xhtml|public.xml|xhtml xhtm xht|application/xhtml+xml|XHTML
        public.z-archive|public.archive public.data|z|application/x-compress|Z archive
        public.zsh-script|public.shell-script|zsh||Z Shell script
        """.split(separator: "\n").map { (line: Substring) -> Known in
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.split(separator: " ").map(String.init) }
            return Known(id: f[0][0], kinds: f[1], ends: f[2], mimes: f[3], name: f[4].isEmpty ? nil : f[4].joined(separator: " "))
        } + declared
    }()
    static let byID = Dictionary(table.map { ($0.id, $0) }) { one, _ in one }
    static let hooked: Void = {
        NSItemProvider.typeOfFile = { UTType(filenameExtension: $0.pathExtension)?.identifier ?? "public.data" }
        NSItemProvider.conforms = { a, b in a == b || UTType(a).flatMap { a in UTType(b).map { a.conforms(to: $0) } } ?? false }
        URL.kind = { file, key in
            let t = UTType.of(file)
            switch key {
            case .typeIdentifierKey: return t.identifier
            case .localizedTypeDescriptionKey: return ["public.data": "Document", "public.folder": "Folder", "public.symlink": "Alias"][t.identifier] ?? t.localizedDescription ?? "Document"
            default: return t
            }
        }
        NSItemProvider.nameOfType = { let t = UTType($0), name = t?.localizedDescription ?? "file"; return t?.preferredFilenameExtension.map { name + "." + $0 } ?? name }
    }()
    var known: Known? { Self.byID[identifier] }

    /// A name for a tag that no known type says: it holds the tag and what it was asked to be a kind of, `?0=6:1=ending`, in letters
    /// of five bits each.
    private static let letters = Array("abcdefghkmnpqrstuvwxyz0123456789".utf8)
    /// The kinds and the classes of tags that have a number, which are the same ones
    private static let numbered = ["UTTypeConformsTo", "public.filename-extension", "com.apple.ostype", "public.mime-type", "com.apple.nspboard-type", "public.url-scheme", "public.data", "public.text", "public.plain-text", "public.utf16-plain-text", "com.apple.traditional-mac-plain-text", "public.image", "public.video", "public.audio", "public.directory", "public.folder", "com.apple.package", "public.url", "public.utf16-external-plain-text", "public.content"]
    private static func number(_ name: String) -> String { numbered.firstIndex(of: name).map { String($0, radix: 16, uppercase: true) } ?? name }
    private static func made(_ tag: String, _ value: String, _ kind: UTType?) -> UTType {
        let all = (kind.map { "?0=\(number($0.identifier)):" } ?? "") + "\(number(tag))=" + value.reduce(into: "") { if "=:,\\".contains($1) { $0.append("\\") }; $0.append($1) }
        var out: [UInt8] = [], bits = 0, have = 0
        for byte in all.utf8 {
            (bits, have) = (bits << 8 | Int(byte), have + 8)
            while have >= 5 { have -= 5; out.append(letters[bits >> have & 31]) }
        }
        if have > 0 { out.append(letters[bits << (5 - have) & 31]) }
        return UTType(id: "dyn.a" + String(decoding: out, as: UTF8.self))
    }
    private var dynamic: (tag: String, value: String, kind: String?)? {
        guard identifier.hasPrefix("dyn.a") else { return nil }
        var all: [UInt8] = [], bits = 0, have = 0
        for c in identifier.utf8.dropFirst(5) {
            guard let n = Self.letters.firstIndex(of: c) else { return nil }
            (bits, have) = (bits << 5 | n, have + 5)
            if have >= 8 { have -= 8; all.append(UInt8(truncatingIfNeeded: bits >> have)) }
        }
        // The parts end at a `:` that has no `\` before it, and a part at its first `,`.
        var parts = [[""]], quoted = false
        for c in String(decoding: all, as: UTF8.self) {
            if !quoted, c == "\\" { quoted = true; continue }
            if !quoted, c == ":" { parts.append([""]) } else if !quoted, c == "=" || c == "," { parts[parts.count - 1].append("") } else { parts[parts.count - 1][parts[parts.count - 1].count - 1].append(c) }
            quoted = false
        }
        func name(_ s: String) -> String { Int(s, radix: 16).flatMap { Self.numbered.indices.contains($0) ? Self.numbered[$0] : nil } ?? s }
        var tag: (String, String)?, kind: String?
        for p in parts where p.count > 1 { if p[0] == "?0" { kind = name(p[1]) } else if tag == nil { tag = (name(p[0]), p[1]) } }
        return tag.map { ($0.0, $0.1, kind) }
    }

    public init?(_ identifier: String) {
        guard Self.byID[identifier] != nil || identifier.hasPrefix("dyn.") && identifier.count > 4 else { return nil }
        self.identifier = identifier
    }
    private static func all(_ tag: String, _ c: UTTagClass, _ kind: UTType?) -> [UTType] {
        table.filter { (c == .filenameExtension ? $0.ends : c == .mimeType ? $0.mimes : []).contains(tag) }.map { UTType(id: $0.id) }.filter { kind == nil || $0.conforms(to: kind!) }
    }
    /// One that nobody declares is taken too, if whoever asks for it wants that.
    public init?(identifier: String, allowUndeclared: Bool) { if allowUndeclared, !identifier.isEmpty { self.init(id: identifier) } else { self.init(identifier) } }
    public init?(tag: String, tagClass: UTTagClass, conformingTo kind: UTType?) {
        let tag = tag.lowercased()
        guard !tag.isEmpty, tagClass != .filenameExtension || !tag.contains(" ") else { return nil }
        self = Self.all(tag, tagClass, kind).first ?? (tagClass == .mimeType && tag == "application/octet-stream" && (kind == nil || Self.data.conforms(to: kind!)) ? .data : nil) ?? Self.made(tagClass.rawValue, tag, kind)
    }
    public static func types(tag: String, tagClass: UTTagClass, conformingTo kind: UTType?) -> [UTType] {
        let known = all(tag.lowercased(), tagClass, kind)
        return known.isEmpty ? UTType(tag: tag, tagClass: tagClass, conformingTo: kind).map { [$0] } ?? [] : known
    }
    public init?(filenameExtension: String, conformingTo kind: UTType = .data) { self.init(tag: filenameExtension, tagClass: .filenameExtension, conformingTo: kind) }
    public init?(mimeType: String, conformingTo kind: UTType = .data) { self.init(tag: mimeType, tagClass: .mimeType, conformingTo: kind) }
    public init(exportedAs id: String, conformingTo: UTType? = nil) { identifier = id }
    public init(importedAs id: String, conformingTo: UTType? = nil) { identifier = id }

    public var supertypes: Set<UTType> {
        let own = known?.kinds ?? dynamic?.kind.map { [$0] } ?? []
        return own.reduce(into: []) { $0.insert(UTType(id: $1)); $0.formUnion(UTType(id: $1).supertypes) }
    }
    public func conforms(to other: UTType) -> Bool { self == other || supertypes.contains(other) }
    public func isSubtype(of other: UTType) -> Bool { self != other && conforms(to: other) }
    public func isSupertype(of other: UTType) -> Bool { other.isSubtype(of: self) }
    public var isDynamic: Bool { identifier.hasPrefix("dyn.") }
    public var isDeclared: Bool { !isDynamic }
    public var isPublic: Bool { identifier.hasPrefix("public.") }
    public var preferredFilenameExtension: String? { known?.ends.first ?? dynamic.flatMap { $0.tag == UTTagClass.filenameExtension.rawValue ? $0.value : nil } }
    public var preferredMIMEType: String? { known?.mimes.first ?? dynamic.flatMap { $0.tag == UTTagClass.mimeType.rawValue ? $0.value : nil } }
    public var tags: [UTTagClass: [String]] {
        var out: [UTTagClass: [String]] = [:]
        if let known { if !known.ends.isEmpty { out[.filenameExtension] = known.ends }; if !known.mimes.isEmpty { out[.mimeType] = known.mimes } }
        if let dynamic { out[UTTagClass(rawValue: dynamic.tag)] = [dynamic.value] }
        return out
    }
    public var localizedDescription: String? { known?.name }
    /// What only an app's own declaration tells
    private func said(_ key: String) -> Any? { ["UTExportedTypeDeclarations", "UTImportedTypeDeclarations"].lazy.flatMap { Bundle.main.infoDictionary?[$0] as? [[String: Any]] ?? [] }.first { $0["UTTypeIdentifier"] as? String == identifier }?[key] }
    public var version: Int? { said("UTTypeVersion") as? Int }
    public var referenceURL: URL? { (said("UTTypeReferenceURL") as? String).flatMap { URL(string: $0) } }
    public var description: String { identifier }
    public var debugDescription: String { "<\(known != nil ? "_UTCoreType" : "UTType") 0x\(String(UInt(bitPattern: identifier.hashValue) & 0xFFFFFFFF0, radix: 16))> \(identifier) (\(isDynamic ? "" : "not ")dynamic, \(isDeclared ? "" : "not ")declared)" }

    public static let item = Self(id: "public.item"), content = Self(id: "public.content"), compositeContent = Self(id: "public.composite-content"), diskImage = Self(id: "public.disk-image")
    public static let data = Self(id: "public.data"), directory = Self(id: "public.directory"), resolvable = Self(id: "com.apple.resolvable"), symbolicLink = Self(id: "public.symlink")
    public static let executable = Self(id: "public.executable"), mountPoint = Self(id: "com.apple.mount-point"), aliasFile = Self(id: "com.apple.alias-file")
    public static let urlBookmarkData = Self(id: "com.apple.bookmark"), url = Self(id: "public.url"), fileURL = Self(id: "public.file-url"), text = Self(id: "public.text")
    public static let markdown = Self(id: "net.daringfireball.markdown")
    public static let plainText = Self(id: "public.plain-text"), utf8PlainText = Self(id: "public.utf8-plain-text"), utf16ExternalPlainText = Self(id: "public.utf16-external-plain-text")
    public static let utf16PlainText = Self(id: "public.utf16-plain-text"), delimitedText = Self(id: "public.delimited-values-text")
    public static let commaSeparatedText = Self(id: "public.comma-separated-values-text"), tabSeparatedText = Self(id: "public.tab-separated-values-text")
    public static let utf8TabSeparatedText = Self(id: "public.utf8-tab-separated-values-text"), rtf = Self(id: "public.rtf"), html = Self(id: "public.html"), xml = Self(id: "public.xml")
    public static let yaml = Self(id: "public.yaml"), css = Self(id: "public.css"), sourceCode = Self(id: "public.source-code"), assemblyLanguageSource = Self(id: "public.assembly-source")
    public static let cSource = Self(id: "public.c-source"), objectiveCSource = Self(id: "public.objective-c-source"), swiftSource = Self(id: "public.swift-source")
    public static let cPlusPlusSource = Self(id: "public.c-plus-plus-source"), objectiveCPlusPlusSource = Self(id: "public.objective-c-plus-plus-source")
    public static let cHeader = Self(id: "public.c-header"), cPlusPlusHeader = Self(id: "public.c-plus-plus-header"), script = Self(id: "public.script")
    public static let appleScript = Self(id: "com.apple.applescript.text"), osaScript = Self(id: "com.apple.applescript.script")
    public static let osaScriptBundle = Self(id: "com.apple.applescript.script-bundle"), javaScript = Self(id: "com.netscape.javascript-source")
    public static let shellScript = Self(id: "public.shell-script"), perlScript = Self(id: "public.perl-script"), pythonScript = Self(id: "public.python-script")
    public static let rubyScript = Self(id: "public.ruby-script"), phpScript = Self(id: "public.php-script"), makefile = Self(id: "public.make-source"), json = Self(id: "public.json")
    public static let propertyList = Self(id: "com.apple.property-list"), xmlPropertyList = Self(id: "com.apple.xml-property-list")
    public static let binaryPropertyList = Self(id: "com.apple.binary-property-list"), pdf = Self(id: "com.adobe.pdf"), rtfd = Self(id: "com.apple.rtfd")
    public static let flatRTFD = Self(id: "com.apple.flat-rtfd"), webArchive = Self(id: "com.apple.webarchive"), image = Self(id: "public.image"), jpeg = Self(id: "public.jpeg")
    public static let tiff = Self(id: "public.tiff"), gif = Self(id: "com.compuserve.gif"), png = Self(id: "public.png"), icns = Self(id: "com.apple.icns")
    public static let bmp = Self(id: "com.microsoft.bmp"), ico = Self(id: "com.microsoft.ico"), rawImage = Self(id: "public.camera-raw-image"), svg = Self(id: "public.svg-image")
    public static let livePhoto = Self(id: "com.apple.live-photo"), heif = Self(id: "public.heif"), heic = Self(id: "public.heic"), heics = Self(id: "public.heics")
    public static let webP = Self(id: "org.webmproject.webp"), exr = Self(id: "com.ilm.openexr-image"), dng = Self(id: "com.adobe.raw-image"), jpegxl = Self(id: "public.jpeg-xl")
    public static let threeDContent = Self(id: "public.3d-content"), usd = Self(id: "com.pixar.universal-scene-description"), usdz = Self(id: "com.pixar.universal-scene-description-mobile")
    public static let realityFile = Self(id: "com.apple.reality"), sceneKitScene = Self(id: "com.apple.scenekit.scene"), arReferenceObject = Self(id: "com.apple.arobject")
    public static let audiovisualContent = Self(id: "public.audiovisual-content"), movie = Self(id: "public.movie"), video = Self(id: "public.video"), audio = Self(id: "public.audio")
    public static let quickTimeMovie = Self(id: "com.apple.quicktime-movie"), mpeg = Self(id: "public.mpeg"), mpeg2Video = Self(id: "public.mpeg-2-video")
    public static let mpeg2TransportStream = Self(id: "public.mpeg-2-transport-stream"), mp3 = Self(id: "public.mp3"), mpeg4Movie = Self(id: "public.mpeg-4")
    public static let mpeg4Audio = Self(id: "public.mpeg-4-audio"), appleProtectedMPEG4Audio = Self(id: "com.apple.protected-mpeg-4-audio")
    public static let appleProtectedMPEG4Video = Self(id: "com.apple.protected-mpeg-4-video"), avi = Self(id: "public.avi"), aiff = Self(id: "public.aiff-audio")
    public static let wav = Self(id: "com.microsoft.waveform-audio"), midi = Self(id: "public.midi-audio"), playlist = Self(id: "public.playlist")
    public static let m3uPlaylist = Self(id: "public.m3u-playlist"), folder = Self(id: "public.folder"), volume = Self(id: "public.volume"), package = Self(id: "com.apple.package")
    public static let bundle = Self(id: "com.apple.bundle"), pluginBundle = Self(id: "com.apple.plugin"), spotlightImporter = Self(id: "com.apple.metadata-importer")
    public static let quickLookGenerator = Self(id: "com.apple.quicklook-generator"), xpcService = Self(id: "com.apple.xpc-service"), framework = Self(id: "com.apple.framework")
    public static let application = Self(id: "com.apple.application"), applicationBundle = Self(id: "com.apple.application-bundle")
    public static let applicationExtension = Self(id: "com.apple.application-and-system-extension"), unixExecutable = Self(id: "public.unix-executable")
    public static let exe = Self(id: "com.microsoft.windows-executable"), systemPreferencesPane = Self(id: "com.apple.systempreference.prefpane"), archive = Self(id: "public.archive")
    public static let gzip = Self(id: "org.gnu.gnu-zip-archive"), bz2 = Self(id: "public.bzip2-archive"), zip = Self(id: "public.zip-archive"), appleArchive = Self(id: "com.apple.archive")
    public static let tarArchive = Self(id: "public.tar-archive"), spreadsheet = Self(id: "public.spreadsheet"), presentation = Self(id: "public.presentation")
    public static let database = Self(id: "public.database"), message = Self(id: "public.message"), contact = Self(id: "public.contact"), vCard = Self(id: "public.vcard")
    public static let toDoItem = Self(id: "public.to-do-item"), calendarEvent = Self(id: "public.calendar-event"), emailMessage = Self(id: "public.email-message")
    public static let internetLocation = Self(id: "com.apple.internet-location"), internetShortcut = Self(id: "com.microsoft.internet-shortcut"), font = Self(id: "public.font")
    public static let bookmark = Self(id: "public.bookmark"), pkcs12 = Self(id: "com.rsa.pkcs-12"), x509Certificate = Self(id: "public.x509-certificate")
    public static let epub = Self(id: "org.idpf.epub-container"), log = Self(id: "public.log"), ahap = Self(id: "com.apple.haptics.ahap"), geoJSON = Self(id: "public.geojson")
    public static let linkPresentationMetadata = Self(id: "com.apple.linkpresentation.metadata")
}

extension NSItemProvider {
    public func hasItemConforming(to type: UTType) -> Bool { _ = UTType.hooked; return hasItemConformingToTypeIdentifier(type.identifier) }
    public var registeredContentTypes: [UTType] { registeredContentTypes(conformingTo: nil) }
    /// Those whose file may be opened where it is, which nobody here offers
    public var registeredContentTypesForOpenInPlace: [UTType] { [] }
}
extension URLResourceValues {
    public var contentType: UTType? { _ = UTType.hooked; return kind(.contentTypeKey) as? UTType }
}
extension UTType {
    /// What a file is by its name, or a folder, which is one unless files of its name are
    fileprivate static func of(_ file: URL) -> UTType {
        let v = try? file.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        if v?.isSymbolicLink == true { return .symbolicLink }
        let t = file.pathExtension.isEmpty ? nil : UTType(filenameExtension: file.pathExtension, conformingTo: v?.isDirectory == true ? .directory : .data)
        return v?.isDirectory == true ? t.flatMap { $0.isDeclared ? $0 : nil } ?? .folder : t ?? .data
    }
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
    public mutating func appendPathExtension(for type: UTType) { self = appendingPathExtension(for: type) }
    public mutating func appendPathComponent(_ name: String, conformingTo type: UTType) { self = appendingPathComponent(name, conformingTo: type) }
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

/// What a type is for Objective-C.
public final class UTTypeReference: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: UTType
    init(_ t: UTType) { held = t; super.init() }
    public convenience init?(_ identifier: String) { guard let t = UTType(identifier) else { return nil }; self.init(t) }
    public convenience init?(identifier: String) { self.init(identifier) }
    public convenience init?(identifier: String, allowUndeclared: Bool) { guard let t = UTType(identifier: identifier, allowUndeclared: allowUndeclared) else { return nil }; self.init(t) }
    public convenience init?(tag: String, tagClass: String, conformingTo t: UTType?) { guard let t = UTType(tag: tag, tagClass: UTTagClass(rawValue: tagClass), conformingTo: t) else { return nil }; self.init(t) }
    public convenience init?(tag: String, tagClass: String, conformingToType t: UTType?) { self.init(tag: tag, tagClass: tagClass, conformingTo: t) }
    public convenience init?(filenameExtension e: String, conformingTo t: UTType = .data) { guard let t = UTType(filenameExtension: e, conformingTo: t) else { return nil }; self.init(t) }
    public convenience init?(filenameExtension e: String, conformingToType t: UTType) { self.init(filenameExtension: e, conformingTo: t) }
    public convenience init?(mimeType m: String, conformingTo t: UTType = .data) { guard let t = UTType(mimeType: m, conformingTo: t) else { return nil }; self.init(t) }
    public convenience init?(MIMEType m: String) { self.init(mimeType: m) }
    public convenience init?(MIMEType m: String, conformingToType t: UTType) { self.init(mimeType: m, conformingTo: t) }
    public convenience init(exportedAs id: String, conformingTo t: UTType? = nil) { self.init(UTType(exportedAs: id, conformingTo: t)) }
    public convenience init(importedAs id: String, conformingTo t: UTType? = nil) { self.init(UTType(importedAs: id, conformingTo: t)) }
    public class func types(tag: String, tagClass: String, conformingTo t: UTType?) -> [UTType] { UTType.types(tag: tag, tagClass: UTTagClass(rawValue: tagClass), conformingTo: t) }
    public var identifier: String { held.identifier }
    public var preferredFilenameExtension: String? { held.preferredFilenameExtension }
    public var preferredMIMEType: String? { held.preferredMIMEType }
    public var localizedDescription: String? { held.localizedDescription }
    public var version: Int? { held.version }
    public var referenceURL: URL? { held.referenceURL }
    public var tags: [String: [String]] { Dictionary(uniqueKeysWithValues: held.tags.map { ($0.key.rawValue, $0.value) }) }
    public var supertypes: Set<UTType> { held.supertypes }
    public var isDynamic: Bool { held.isDynamic }
    public var isDeclared: Bool { held.isDeclared }
    public var isPublic: Bool { held.isPublic }
    public func conforms(to t: UTType) -> Bool { held.conforms(to: t) }
    public func isSubtype(of t: UTType) -> Bool { held.isSubtype(of: t) }
    public func isSupertype(of t: UTType) -> Bool { held.isSupertype(of: t) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? UTTypeReference)?.held == held }
    public override var hash: Int { held.hashValue }
    public override var description: String { held.description }
    public override var debugDescription: String { held.debugDescription }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(held.identifier, forKey: "identifier") }
    public convenience init?(coder c: NSCoder) { guard let id = c.decodeObject(of: NSString.self, forKey: "identifier") else { return nil }; self.init(UTType(exportedAs: id as String)) }
}
extension UTType: ReferenceConvertible, ObjectBridged {
    public typealias ReferenceType = UTTypeReference
    public func _bridgeToObjectiveC() -> UTTypeReference { UTTypeReference(self) }
    public static func from(_ o: UTTypeReference) -> UTType? { o.held }
}
